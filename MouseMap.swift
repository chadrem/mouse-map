// MouseMap: remap extra mouse buttons on macOS. No dependencies.
// Copyright (C) 2026 Chad Remesch
// SPDX-License-Identifier: AGPL-3.0-or-later
//
// Build:  swiftc -O MouseMap.swift -o MouseMap
// Run:    ./MouseMap          (remap buttons)
//         ./MouseMap --log    (also print every button/key event seen, to
//                              discover what a given button sends)
//
// Requires Accessibility permission for whatever launches it
// (System Settings > Privacy & Security > Accessibility).

import Cocoa

// ---- Configuration -------------------------------------------------------
// Button numbers as macOS reports them: 2 = middle click, 3 = side button
// "back", 4 = side button "forward". Set a value to -1 to leave it alone.
let backButton: Int64 = 3
let forwardButton: Int64 = 4
let spacesButton: Int64 = 5 // thumb gesture button on the MX Master 3S
// ---------------------------------------------------------------------------

let logMode = CommandLine.arguments.contains("--log")
var tapPort: CFMachPort?

let keyLeftBracket: CGKeyCode = 33
let keyRightBracket: CGKeyCode = 30

func pressCommand(_ key: CGKeyCode) {
    let source = CGEventSource(stateID: .hidSystemState)
    for down in [true, false] {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down) else { continue }
        event.flags = .maskCommand
        event.post(tap: .cgSessionEventTap)
    }
}

func openMissionControl() {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
    task.arguments = ["-a", "Mission Control"]
    try? task.run()
}

let systemDefinedType = CGEventType(rawValue: 14)!

let callback: CGEventTapCallBack = { _, type, event, _ in
    // macOS disables a tap that is slow or after secure input; turn it back on.
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tapPort { CGEvent.tapEnable(tap: tapPort, enable: true) }
        return Unmanaged.passUnretained(event)
    }

    if logMode {
        switch type {
        case .otherMouseDown, .otherMouseUp:
            let n = event.getIntegerValueField(.mouseEventButtonNumber)
            print("mouse button \(n) \(type == .otherMouseDown ? "down" : "up")")
        case .keyDown:
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            print("key down: keycode \(code) flags 0x\(String(event.flags.rawValue, radix: 16))")
        case systemDefinedType:
            if let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 {
                print("system key: data1 0x\(String(ns.data1, radix: 16))")
            }
        default:
            break
        }
    }

    guard type == .otherMouseDown || type == .otherMouseUp else {
        return Unmanaged.passUnretained(event)
    }

    let button = event.getIntegerValueField(.mouseEventButtonNumber)
    guard button >= 0, [backButton, forwardButton, spacesButton].contains(button) else {
        return Unmanaged.passUnretained(event)
    }

    if type == .otherMouseDown {
        if button == backButton { pressCommand(keyLeftBracket) }
        else if button == forwardButton { pressCommand(keyRightBracket) }
        else if button == spacesButton { openMissionControl() }
    }
    return nil // swallow the original click, both down and up
}

var mask: CGEventMask = (1 << CGEventType.otherMouseDown.rawValue) | (1 << CGEventType.otherMouseUp.rawValue)
if logMode {
    mask |= (1 << CGEventType.keyDown.rawValue) | (1 << 14)
}

guard let tap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: mask,
    callback: callback,
    userInfo: nil
) else {
    FileHandle.standardError.write("""
        Could not create the event tap. Grant Accessibility permission to the app
        that launched this (System Settings > Privacy & Security > Accessibility),
        then run it again.\n
        """.data(using: .utf8)!)
    exit(1)
}

tapPort = tap
let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
setvbuf(stdout, nil, _IOLBF, 0)
print("MouseMap running\(logMode ? " (log mode)" : ""). Ctrl+C to quit.")
CFRunLoopRun()
