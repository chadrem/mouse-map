# MouseMap

A tiny macOS program that remaps the extra buttons on a mouse, written as a
replacement for Logitech's Logi Options+ on an MX Master 3S.

It is one Swift file of about 120 lines with no dependencies, so you can read
all of it before trusting it with your input events.

## What it does

| Button (MX Master 3S)        | macOS button number | Action                 |
| ---------------------------- | ------------------- | ---------------------- |
| Rear side button             | 3                   | Back (`Cmd+[`)         |
| Front side button            | 4                   | Forward (`Cmd+]`)      |
| Thumb gesture button         | 5                   | Mission Control/Spaces |

Everything else on the mouse is left alone. Other mice that report extra
buttons as standard mouse buttons should work too, possibly with different
button numbers.

## Requirements

- macOS with the Xcode command line tools (`xcode-select --install`) for `swiftc`
- Logi Options+ not running, so the two don't fight over the buttons

Tested on macOS 27 with an MX Master 3S connected over Bluetooth.

## Install

```sh
./install.sh
```

This builds `MouseMap` in this folder and registers a launch agent
(`~/Library/LaunchAgents/local.mousemap.plist`) so it starts at login.

Then grant it permission to see and post input events:

1. Open **System Settings > Privacy & Security > Accessibility**. This is not
   the top-level Accessibility section in the sidebar.
2. Click **+**, press `Cmd+Shift+G`, and enter the full path to the `MouseMap`
   binary that `install.sh` printed.
3. Make sure its toggle is on.

It starts working within 30 seconds. Because the binary is not signed with a
developer identity, macOS treats every rebuild as a new program: after
rebuilding, remove the old entry from that list and add it again.

The launch agent points at the binary in this folder, so don't move or delete
the folder while it is installed.

## Uninstall

```sh
./uninstall.sh
```

## Changing the mapping

Edit the three constants at the top of `MouseMap.swift`, then run
`./install.sh` again and re-grant the permission. Set a constant to `-1` to
leave that button alone.

To find out what number a button sends, stop the installed copy and run log
mode in a terminal that has Accessibility permission:

```sh
./uninstall.sh
swiftc -O MouseMap.swift -o MouseMap
./MouseMap --log
```

Log mode prints every extra-button press. It also prints the key code of every
key you type, so don't type passwords while it is running. Normal mode does not
look at keyboard events at all.

## Limitations

- Buttons the mouse handles internally send nothing to the Mac and can't be
  remapped this way. On the MX Master 3S that is the wheel-mode button behind
  the scroll wheel.
- Back and forward are sent as `Cmd+[` and `Cmd+]`, which most browsers and
  Finder understand, but not every app.
- There is no per-app configuration, gesture support or scroll tuning.

## Troubleshooting

Errors are written to `~/Library/Logs/MouseMap.log`. "Could not create the
event tap" means the Accessibility permission is missing or belongs to an
older build.

## License

Copyright (C) 2026 Chad Remesch

MouseMap is free software, licensed under the GNU Affero General Public
License, version 3 or later. See [LICENSE](LICENSE).
