#!/bin/bash
# Archives the app in Release and uploads it to App Store Connect.
#
# Usage:
#   scripts/release.sh                 # archive + upload, using the build number in the project
#   BUILD_NUMBER=2 scripts/release.sh  # override the build number (e.g. to re-upload the same version)
#   UPLOAD=0 scripts/release.sh        # archive + export an .ipa locally, without uploading
#
# Signing: see RELEASE_SIGNING_DIR below (no Xcode account needed on the API-key path).

set -euo pipefail
cd "$(dirname "$0")/.."

BUILD_DIR="build/release"
ARCHIVE_PATH="$BUILD_DIR/QuoteDroplet.xcarchive"
EXPORT_OPTIONS="scripts/ExportOptions.plist"

BUILD_SETTINGS=()
if [[ -n "${BUILD_NUMBER:-}" ]]; then
    BUILD_SETTINGS+=("CURRENT_PROJECT_VERSION=$BUILD_NUMBER")
fi

if [[ "${UPLOAD:-1}" == "0" ]]; then
    # Same options, but write the .ipa to disk instead of uploading it
    EXPORT_OPTIONS="$BUILD_DIR/ExportOptions-local.plist"
    mkdir -p "$BUILD_DIR"
    cp scripts/ExportOptions.plist "$EXPORT_OPTIONS"
    /usr/libexec/PlistBuddy -c "Set :destination export" "$EXPORT_OPTIONS"
fi

rm -rf "$ARCHIVE_PATH" "$BUILD_DIR/export"

# Signing without an Xcode Apple ID session: if RELEASE_SIGNING_DIR (default ~/.claude/skills/ios-release-signing)
# has ensure_signing.sh, archive with the App Store Connect API key, export with the local Apple Distribution
# certificate + API-managed App Store profiles (export_ipa.sh) and upload with the API key (upload_ipa.sh).
# Otherwise fall back to the Apple account signed in to Xcode (cloud-managed distribution signing).
SIGNING_DIR="${RELEASE_SIGNING_DIR:-$HOME/.claude/skills/ios-release-signing}"
AUTH_FLAGS=(-allowProvisioningUpdates)
if [[ -x "$SIGNING_DIR/ensure_signing.sh" ]]; then
  read -r -a AUTH_FLAGS <<< "$("$SIGNING_DIR/ensure_signing.sh" | tail -1)"
  USE_API_SIGNING=1
else
  USE_API_SIGNING=0
fi

echo "==> Archiving"
xcodebuild archive \
    -workspace "Quote Droplet.xcworkspace" \
    -scheme "Quote Droplet" \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -archivePath "$ARCHIVE_PATH" \
    "${AUTH_FLAGS[@]}" \
    ${BUILD_SETTINGS[@]+"${BUILD_SETTINGS[@]}"}

VERSION=$(/usr/libexec/PlistBuddy -c "Print :ApplicationProperties:CFBundleShortVersionString" "$ARCHIVE_PATH/Info.plist")
BUILD=$(/usr/libexec/PlistBuddy -c "Print :ApplicationProperties:CFBundleVersion" "$ARCHIVE_PATH/Info.plist")
echo "==> Archived version $VERSION ($BUILD)"

echo "==> Exporting"
if [[ "$USE_API_SIGNING" == "1" ]]; then
    IPA=$("$SIGNING_DIR/export_ipa.sh" "$ARCHIVE_PATH" "$BUILD_DIR/export" | tail -1)
    if [[ "${UPLOAD:-1}" != "0" ]]; then
        echo "==> Uploading"
        "$SIGNING_DIR/upload_ipa.sh" "$IPA"
    fi
else
    xcodebuild -exportArchive \
        -archivePath "$ARCHIVE_PATH" \
        -exportOptionsPlist "$EXPORT_OPTIONS" \
        -exportPath "$BUILD_DIR/export" \
        -allowProvisioningUpdates
fi

if [[ "${UPLOAD:-1}" == "0" ]]; then
    echo "==> Done: $BUILD_DIR/export"
else
    echo "==> Uploaded $VERSION ($BUILD) to App Store Connect. It appears under the version's Build section once processing finishes."
fi
