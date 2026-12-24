#!/usr/bin/env bash
set -euo pipefail

# Build HakimiPet.app natively from Swift sources (macOS 14.0+, Apple Silicon & Intel).
# Usage:
#   ./scripts/build.sh
#   HAKIMI_BUNDLE_ID=com.example.hakimi-pet ./scripts/build.sh
#   HAKIMI_UNIVERSAL=1 ./scripts/build.sh   # Build universal arm64 + x86_64 binary

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC_DIR="${ROOT_DIR}/pet/src"
APP_DIR="${ROOT_DIR}/pet/HakimiPet.app"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
BIN_PATH="${MACOS_DIR}/HakimiPet"
PLIST_PATH="${CONTENTS_DIR}/Info.plist"

BUNDLE_ID="${HAKIMI_BUNDLE_ID:-io.github.hakimi-cyber-night.pet}"
APP_VERSION="1.0.1"
BUILD_NUMBER="101"
MIN_MACOS="14.0"
MODULE_CACHE="${TMPDIR:-/tmp}/hakimi-swift-modcache"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: HakimiPet is a native macOS app (macOS ${MIN_MACOS}+ required)." >&2
  exit 1
fi

HOST_MACOS="$(sw_vers -productVersion 2>/dev/null || echo "0.0")"
HOST_MAJOR="${HOST_MACOS%%.*}"
if [[ -z "${HOST_MAJOR}" || "${HOST_MAJOR}" -lt 14 ]]; then
  echo "Error: macOS ${MIN_MACOS} (Sonoma) or newer is required (detected macOS ${HOST_MACOS})." >&2
  exit 1
fi

if ! command -v swiftc >/dev/null 2>&1; then
  echo "Error: swiftc not found. Install Xcode Command Line Tools with:" >&2
  echo "  xcode-select --install" >&2
  exit 1
fi

if [[ ! -d "${SRC_DIR}" ]]; then
  echo "Error: Swift source directory not found: ${SRC_DIR}" >&2
  exit 1
fi

mkdir -p "${MACOS_DIR}" "${MODULE_CACHE}"

echo "==> Generating Info.plist (Bundle ID: ${BUNDLE_ID}, Version: ${APP_VERSION}, Min macOS: ${MIN_MACOS})"
cat > "${PLIST_PATH}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>HakimiPet</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>HakimiPet</string>
    <key>CFBundleDisplayName</key>
    <string>Hakimi Cyber Night Pet</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${APP_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSMinimumSystemVersion</key>
    <string>${MIN_MACOS}</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSMicrophoneUsageDescription</key>
    <string>Hakimi uses the microphone only when you click the mic button for voice chat.</string>
    <key>NSSpeechRecognitionUsageDescription</key>
    <string>Hakimi uses macOS Speech Recognition to transcribe your voice chat messages.</string>
</dict>
</plist>
EOF

FRAMEWORKS=(
  -framework AppKit
  -framework Carbon
  -framework SwiftUI
  -framework AVFoundation
  -framework Speech
  -framework QuartzCore
  -framework CoreGraphics
  -framework CoreImage
)

HOST_ARCH="$(uname -m)"
if [[ "${HAKIMI_UNIVERSAL:-0}" == "1" ]]; then
  echo "==> Building universal (arm64 + x86_64) binary from ${SRC_DIR}..."
  TMP_ARM="${MODULE_CACHE}/HakimiPet-arm64"
  TMP_X64="${MODULE_CACHE}/HakimiPet-x86_64"
  swiftc -O -target "arm64-apple-macos${MIN_MACOS}" -module-cache-path "${MODULE_CACHE}" "${FRAMEWORKS[@]}" -o "${TMP_ARM}" "${SRC_DIR}"/*.swift
  swiftc -O -target "x86_64-apple-macos${MIN_MACOS}" -module-cache-path "${MODULE_CACHE}" "${FRAMEWORKS[@]}" -o "${TMP_X64}" "${SRC_DIR}"/*.swift
  lipo -create "${TMP_ARM}" "${TMP_X64}" -output "${BIN_PATH}"
  rm -f "${TMP_ARM}" "${TMP_X64}"
else
  echo "==> Compiling native (${HOST_ARCH}) Swift binary from ${SRC_DIR}..."
  swiftc -O \
    -target "${HOST_ARCH}-apple-macos${MIN_MACOS}" \
    -module-cache-path "${MODULE_CACHE}" \
    "${FRAMEWORKS[@]}" \
    -o "${BIN_PATH}" \
    "${SRC_DIR}"/*.swift
fi

chmod +x "${BIN_PATH}"

if command -v codesign >/dev/null 2>&1; then
  echo "==> Ad-hoc code signing ${APP_DIR}..."
  codesign --force --deep --sign - "${APP_DIR}"
fi

echo "==> Build succeeded: ${APP_DIR} ($(file -b "${BIN_PATH}"))"
echo "    Verify self-tests: \"${BIN_PATH}\" --verify-v8"
