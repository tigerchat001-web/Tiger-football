#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "\${BASH_SOURCE[0]}")/../.." && pwd)"
ADDON_DIR="$ROOT_DIR/addons/webrtc_native"
VERSION="1.2.2-stable"
URL="https://github.com/godotengine/webrtc-native/releases/download/\${VERSION}/godot-extension-webrtc_native.zip"
SHA256="98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5"
MARKER="$ADDON_DIR/.tiger-webrtc-version"

if [[ -f "$ADDON_DIR/webrtc_native.gdextension" && -f "$MARKER" ]] && [[ "$(cat "$MARKER")" == "$VERSION" ]]; then
  echo "Godot WebRTC native extension $VERSION is already installed."
  exit 0
fi

TMP_ZIP="$(mktemp)"
trap 'rm -f "$TMP_ZIP"' EXIT
mkdir -p "$ROOT_DIR/addons"
curl --fail --location --retry 3 --retry-delay 2 -H "Authorization: Bearer ${GITHUB_TOKEN:?GITHUB_TOKEN is required to download the pinned release asset}" -H "Accept: application/octet-stream" -H "X-GitHub-Api-Version: 2022-11-28" "$URL" --output "$TMP_ZIP"
echo "$SHA256  $TMP_ZIP" | sha256sum --check --status

rm -rf "$ADDON_DIR"
unzip -q "$TMP_ZIP" -d "$ROOT_DIR"
test -f "$ADDON_DIR/webrtc_native.gdextension"
test -f "$ADDON_DIR/lib/libwebrtc_native.android.template_release.arm64.so"
printf '%s\n' "$VERSION" > "$MARKER"
echo "Installed and checksum-verified Godot WebRTC native extension $VERSION."
echo "Android ARM64 release library is present."
