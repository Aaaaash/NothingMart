#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="${ASC_CONFIG_FILE:-$HOME/.appstoreconnect/config.env}"

if [[ -f "$CONFIG_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$CONFIG_FILE"
fi

ASC_KEY_ID="${ASC_KEY_ID:-}"
ASC_ISSUER_ID="${ASC_ISSUER_ID:-}"
ASC_KEY_PATH="${ASC_KEY_PATH:-$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8}"
TEAM_ID="${TEAM_ID:-B98N3JG28R}"
BUILD_NUMBER=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --build)
      BUILD_NUMBER="${2:-}"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--build <build-number>]"
      echo "Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH from env or ~/.appstoreconnect/config.env"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "$ASC_KEY_ID" || -z "$ASC_ISSUER_ID" ]]; then
  echo "Error: ASC_KEY_ID and ASC_ISSUER_ID must be set (via env or $CONFIG_FILE)." >&2
  exit 1
fi

if [[ ! -f "$ASC_KEY_PATH" ]]; then
  echo "Error: API key file not found at $ASC_KEY_PATH" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/nothingmart-tf.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

ARCHIVE_PATH="$WORK_DIR/NothingMart.xcarchive"
EXPORT_PATH="$WORK_DIR/export"
EXPORT_PLIST="$WORK_DIR/ExportOptions.plist"

cat > "$EXPORT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>upload</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>${TEAM_ID}</string>
	<key>uploadSymbols</key>
	<true/>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
</dict>
</plist>
EOF

ARCHIVE_ARGS=(
  -project "$ROOT_DIR/NothingMart.xcodeproj"
  -scheme NothingMart
  -configuration Release
  -destination "generic/platform=iOS"
  -archivePath "$ARCHIVE_PATH"
  -allowProvisioningUpdates
  -authenticationKeyPath "$ASC_KEY_PATH"
  -authenticationKeyID "$ASC_KEY_ID"
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
)

if [[ -n "$BUILD_NUMBER" ]]; then
  ARCHIVE_ARGS+=("CURRENT_PROJECT_VERSION=$BUILD_NUMBER")
fi

echo "==> Archiving NothingMart..."
xcodebuild archive "${ARCHIVE_ARGS[@]}"

echo "==> Cloud-signing and uploading to TestFlight..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -exportPath "$EXPORT_PATH" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$ASC_KEY_PATH" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"

echo "==> Done! Uploaded NothingMart to TestFlight."
