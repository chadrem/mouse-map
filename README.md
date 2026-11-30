<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="art/logo-on-dark.svg">
    <img alt="MouseMap" src="art/logo.svg" height="64">
  </picture>
</h1>

A tiny macOS program that remaps the extra buttons on a mouse, written as a
replacement for Logitech's Logi Options+ on an MX Master 3S.

It is one Swift file of about 220 lines with no dependencies, so you can read
all of it before trusting it with your input events.

## What it does

| Button (MX Master 3S)               | macOS button number | Action                               |
| ----------------------------------- | ------------------- | ------------------------------------ |
| Rear side button                    | 3                   | Back (`Cmd+[`)                       |
| Front side button                   | 4                   | Forward (`Cmd+]`)                    |
| Thumb gesture button                | 5                   | Mission Control/Spaces               |
| Thumb button held + drag left/right | 5                   | Switch Spaces, like a trackpad swipe |

Mission Control opens when you release the thumb button without dragging.
Dragging left moves to the Space on the right and dragging right to the Space
on the left, as a trackpad swipe does. Each 120 points of movement switches one
Space, so a longer drag moves several. It works by sending
`Ctrl+Left`/`Ctrl+Right`, so the "Move left a space" and "Move right a space"
shortcuts must be enabled with their default keys in **System Settings >
Keyboard > Keyboard Shortcuts > Mission Control**.

Everything else on the mouse is left alone. Other mice that report extra
buttons as standard mouse buttons should work too, possibly with different
button numbers.

## Install

1. Download `MouseMap-1.0.1.pkg` from the
   [latest release](https://github.com/chadrem/mouse-map/releases/latest) and
   open it. The installer asks for an administrator's password.
2. macOS then says that MouseMap would like to control this computer. Click
   **Open System Settings** and turn on **MouseMap** under **Privacy &
   Security > Accessibility**. MouseMap needs this to see and change button
   presses.

The buttons start working a few seconds later. MouseMap runs in the
background, with no window or menu bar icon, and starts by itself at login.

The installer and the app are signed and notarized, so macOS keeps the
Accessibility permission when you install a newer version.

Requirements: macOS 13 or later, Apple silicon or Intel. Quit Logi Options+ if
you use it, so the two don't fight over the buttons. Tested on macOS 27 with an
MX Master 3S connected over Bluetooth.

What the installer puts on your Mac:

- `/Applications/MouseMap.app`
- `/Library/LaunchAgents/com.remesch.mousemap.plist`, which starts it at login
  for every account and restarts it if it crashes

If you used the old `install.sh` from before 1.0, the installer removes that
copy's launch agent for you. Its entry under Accessibility is no longer used
and can be removed.

## Uninstall

Download `Uninstall-MouseMap.pkg` from the same release page and open it. It
removes the app, the launch agent and the Accessibility entry.

## Changing the mapping

The mapping is a few constants at the top of `MouseMap.swift`. Edit them, then
build and install your own copy:

```sh
./build.sh
open build/MouseMap-1.0.1.pkg
```

This needs the Xcode command line tools (`xcode-select --install`). Set a
button constant to `-1` to leave that button alone. `dragPointsPerSpace` sets
how far you drag per Space, and `invertDragDirection` flips which way a drag
goes.

Without Developer ID certificates of your own, `build.sh` signs the app ad hoc
and leaves the installer unsigned. That works on the Mac that built it, but
macOS then treats every rebuild as a new program: before installing a rebuild,
remove MouseMap from the Accessibility list with **−**. It asks for the
permission again after the install.

To find out what number a button sends, stop the installed copy and run log
mode in a terminal that has Accessibility permission:

```sh
launchctl bootout gui/$(id -u)/com.remesch.mousemap
/Applications/MouseMap.app/Contents/MacOS/MouseMap --log
```

Log mode prints every extra-button press. It also prints the key code of every
key you type, so don't type passwords while it is running. Normal mode does not
look at keyboard events at all. When you are done, press `Ctrl+C` and start the
installed copy again:

```sh
launchctl bootstrap gui/$(id -u) /Library/LaunchAgents/com.remesch.mousemap.plist
```

## Limitations

- Buttons the mouse handles internally send nothing to the Mac and can't be
  remapped this way. On the MX Master 3S that is the wheel-mode button behind
  the scroll wheel.
- Back and forward are sent as `Cmd+[` and `Cmd+]`, which most browsers and
  Finder understand, but not every app.
- There is no per-app configuration, scroll tuning or gestures beyond the
  thumb-button drag.

## Troubleshooting

MouseMap writes to `~/Library/Logs/MouseMap.log`. "Waiting for Accessibility
permission" as the last line means MouseMap is not turned on under **System
Settings > Privacy & Security > Accessibility**. If it is listed and on but the
buttons still do nothing, remove it from the list with **−** and restart
MouseMap, which makes it ask again:

```sh
launchctl kickstart -k gui/$(id -u)/com.remesch.mousemap
```

`launchctl print gui/$(id -u)/com.remesch.mousemap` shows whether it is
running.

## Releasing

For the maintainer. The version is `CFBundleShortVersionString` and
`CFBundleVersion` in `Info.plist`.

```sh
NOTARY_PROFILE=<notarytool keychain profile> ./build.sh --notarize
git tag v1.0.1 && git push origin v1.0.1
gh release create v1.0.1 build/MouseMap-1.0.1.pkg build/Uninstall-MouseMap.pkg
```

## License

Copyright (C) 2026 Chad Remesch

MouseMap is free software, licensed under the GNU Affero General Public
License, version 3 or later. See [LICENSE](LICENSE).
