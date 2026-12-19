@tool
extends EditorPlugin

const ASSET_ROOT := "res://assets/models"
const REPORT_PATH := "user://tiger_asset_audit.json"
const SUPPORTED_EXTENSIONS := ["glb", "gltf", "tscn", "scn"]

var dock: VBoxContainer
var output: RichTextLabel
var scan_button: Button

func _enter_tree() -> void:
	dock = VBoxContainer.new()
	dock.name = "TIGER Asset Audit"
	dock.custom_minimum_size = Vector2(340, 260)

	var heading := Label.new()
	heading.text = "TIGER FOOTBALL — 3D ASSET AUDIT"
	heading.add_theme_font_size_override("font_size", 15)
	dock.add_child(heading)

	var info := Label.new()
	info.text = "Checks imported scenes; it does not create or fake models."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock.add_child(info)

	scan_button = Button.new()
	scan_button.text = "Validate res://assets/models"
	scan_button.pressed.connect(_run_audit)
	dock.add_child(scan_button)

	output = RichTextLabel.new()
	output.bbcode_enabled = true
	output.fit_content = true
	output.scroll_active = true
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_child(output)

	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)
	output.text = "[i]Ready. Add authored model scenes, then run the audit.[/i]"

func _exit_tree() -> void:
	# EditorPlugin docks are owned by the editor until explicitly detached.
	# Free synchronously after detaching: a queued free can outlive the plugin
	# during headless editor shutdown and leave the editor tearing down a dock
	# whose deferred deletion is still pending.
	if is_instance_valid(dock):
		remove_control_from_docks(dock)
		dock.free()
	dock = null
	output = null
	scan_button = null

func _run_audit() -> void:
	scan_button.disabled = true
	output.text = "Scanning model assets…"
	var records: Array[Dictionary] = []
	_scan_directory(ASSET_ROOT, records)

	var passed := 0
	var failed := 0
	for record in records:
		if bool(record.get("passed", false)):
			passed += 1
		else:
			failed += 1

	var report := {
		"project": "TIGER FOOTBALL",
		"engine_target": "Godot 4.8",
		"asset_root": ASSET_ROOT,
		"scanned_count": records.size(),
		"passed_count": passed,
		"failed_count": failed,
		"assets": records
	}
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
		file.close()

	var lines := PackedStringArray()
	lines.append("[b]Audit summary[/b]")
	lines.append("Scanned: %d | Passed: %d | Needs work: %d" % [records.size(), passed, failed])
	lines.append("Report: %s" % REPORT_PATH)
	if records.is_empty():
		lines.append("[color=yellow]No model scenes found. No production models are being claimed.[/color]")
	for record in records:
		var status := "[color=green]PASS[/color]" if record.passed else "[color=red]CHECK[/color]"
		lines.append("%s %s — meshes:%d surfaces:%d materials:%d skeletons:%d animations:%d" % [
			status,
			record.path,
			record.mesh_instances,
			record.surface_count,
			record.material_count,
			record.skeleton_count,
			record.animation_count
		])
		if not record.passed:
			lines.append("  [color=orange]%s[/color]" % "; ".join(PackedStringArray(record.issues)))
	output.text = "\n".join(lines)
	scan_button.disabled = false

func _scan_directory(path: String, records: Array[Dictionary]) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = directory.get_next()
			continue
		var child_path := path.path_join(entry)
		if directory.current_is_dir():
			_scan_directory(child_path, records)
		else:
			var extension := entry.get_extension().to_lower()
			if extension in SUPPORTED_EXTENSIONS:
				records.append(_inspect_scene(child_path))
		entry = directory.get_next()
	directory.list_dir_end()

func _inspect_scene(path: String) -> Dictionary:
	var result := {
		"path": path,
		"mesh_instances": 0,
		"surface_count": 0,
		"material_count": 0,
		"skeleton_count": 0,
		"animation_player_count": 0,
		"animation_count": 0,
		"issues": [],
		"passed": false
	}
	var resource := ResourceLoader.load(path)
	if not resource is PackedScene:
		result.issues.append("File did not load as a PackedScene")
		return result

	var instance := (resource as PackedScene).instantiate()
	if instance == null:
		result.issues.append("PackedScene could not be instantiated")
		return result

	_inspect_node_tree(instance, result)
	instance.free()

	if result.mesh_instances == 0:
		result.issues.append("No MeshInstance3D geometry found")
	if result.surface_count == 0:
		result.issues.append("No renderable mesh surfaces found")
	if path.get_file().begins_with("PLY-") and result.skeleton_count == 0:
		result.issues.append("Player asset has no Skeleton3D")
	if path.get_file().begins_with("PLY-") and result.animation_count == 0:
		result.issues.append("Player asset has no AnimationPlayer clips")
	if result.material_count == 0:
		result.issues.append("No surface materials assigned")
	result.passed = result.issues.is_empty()
	return result

func _inspect_node_tree(node: Node, result: Dictionary) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		result.mesh_instances += 1
		if mesh_instance.mesh != null:
			for surface_index in mesh_instance.mesh.get_surface_count():
				result.surface_count += 1
				var material: Material = mesh_instance.get_active_material(surface_index)
				if material != null:
					result.material_count += 1
	if node is Skeleton3D:
		result.skeleton_count += 1
	if node is AnimationPlayer:
		var player := node as AnimationPlayer
		result.animation_player_count += 1
		result.animation_count += player.get_animation_list().size()
	for child in node.get_children():
		_inspect_node_tree(child, result)
