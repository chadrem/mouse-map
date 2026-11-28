#!/bin/sh
# Stop MouseMap and remove it from login.
set -eu

label=local.mousemap
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$label.plist"
echo "Uninstalled. You can also remove MouseMap from System Settings > Privacy & Security > Accessibility."
