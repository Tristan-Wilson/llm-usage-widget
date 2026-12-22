#!/bin/bash
# Builds LLMUsageWidget.app (Apple Silicon and Intel) into ./build.
# With "install", also updates the installed copy, or copies it to /Applications (or ~/Applications),
# and restarts it there.
set -euo pipefail
cd "$(dirname "$0")"

ARCHS=(--arch arm64 --arch x86_64)
swift build -c release "${ARCHS[@]}"

APP=build/LLMUsageWidget.app
mkdir -p "$APP/Contents/MacOS"
cp "$(swift build -c release "${ARCHS[@]}" --show-bin-path)/LLMUsageWidget" "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
codesign --force --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "install" ]]; then
    # Update the copy that is already installed, so that there are never two. Its owner can replace
    # it without write access to /Applications itself.
    DEST=/Applications
    if [[ ! -d "$DEST/LLMUsageWidget.app" ]]; then
        [[ -w "$DEST" && ! -d "$HOME/Applications/LLMUsageWidget.app" ]] || DEST="$HOME/Applications"
    elif [[ ! -w "$DEST/LLMUsageWidget.app" ]]; then
        echo "Cannot write to $DEST/LLMUsageWidget.app. Run this as the user who installed it." >&2
        exit 1
    fi
    mkdir -p "$DEST"
    pkill -x LLMUsageWidget || true
    while pgrep -x LLMUsageWidget >/dev/null; do sleep 0.1; done
    ditto "$APP" "$DEST/LLMUsageWidget.app"
    open "$DEST/LLMUsageWidget.app"
    echo "Installed $DEST/LLMUsageWidget.app"
fi
