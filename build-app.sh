#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

CONFIGURATION="${1:-release}"
APP_NAME="VolumeControl"
APP_DIR="dist/${APP_NAME}.app"

echo "Building ${APP_NAME} (${CONFIGURATION})…"
swift build -c "${CONFIGURATION}"

BIN_DIR="$(swift build -c "${CONFIGURATION}" --show-bin-path)"
BINARY="${BIN_DIR}/${APP_NAME}"

if [[ ! -f "${BINARY}" ]]; then
    echo "Build output not found: ${BINARY}" >&2
    exit 1
fi

rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

cp -X "${BINARY}" "${APP_DIR}/Contents/MacOS/${APP_NAME}"
cp -X Support/Info.plist "${APP_DIR}/Contents/Info.plist"
cp -X Support/AppIcon.icns "${APP_DIR}/Contents/Resources/AppIcon.icns"
chmod +x "${APP_DIR}/Contents/MacOS/${APP_NAME}"

xattr -cr "${APP_DIR}"
codesign --force --deep --sign - "${APP_DIR}"
xattr -c "${APP_DIR}"
codesign --verify --deep --strict "${APP_DIR}"

echo "Created ${APP_DIR}"
echo "Launch it with: open \"${APP_DIR}\""
