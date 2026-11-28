#!/bin/sh
# Build MouseMap and register it to start at login.
set -eu

cd "$(dirname "$0")"
dir=$(pwd)
label=local.mousemap
plist="$HOME/Library/LaunchAgents/$label.plist"

swiftc -O MouseMap.swift -o MouseMap

launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true

mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$label</string>
    <key>ProgramArguments</key>
    <array>
        <string>$dir/MouseMap</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>ThrottleInterval</key>
    <integer>30</integer>
    <key>StandardOutPath</key>
    <string>$HOME/Library/Logs/MouseMap.log</string>
    <key>StandardErrorPath</key>
    <string>$HOME/Library/Logs/MouseMap.log</string>
</dict>
</plist>
EOF

launchctl bootstrap "gui/$(id -u)" "$plist"

cat <<EOF
Installed. Now grant Accessibility permission to:
  $dir/MouseMap
in System Settings > Privacy & Security > Accessibility (remove any older
MouseMap entry first). It starts working within 30 seconds of being granted.
EOF
