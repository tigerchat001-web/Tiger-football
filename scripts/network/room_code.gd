extends RefCounted
class_name TigerRoomCode

## Canonical room-code validation for the internet lobby.
## Codes are issued/reserved by the signaling room service; this class does
## not pretend that a locally generated code creates a reachable internet room.

const PREFIX := "TGR"
const CODE_LENGTH := 6
const ALPHABET := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

static func normalize(raw_code: String) -> String:
	var value := raw_code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if value.begins_with(PREFIX):
		value = value.substr(PREFIX.length())
	if value.length() != CODE_LENGTH:
		return ""
	for index in range(value.length()):
		if not ALPHABET.contains(value.substr(index, 1)):
			return ""
	return "%s-%s" % [PREFIX, value]

static func is_valid(raw_code: String) -> bool:
	return not normalize(raw_code).is_empty()

static func compact(raw_code: String) -> String:
	var canonical := normalize(raw_code)
	return canonical.replace("-", "") if not canonical.is_empty() else ""
