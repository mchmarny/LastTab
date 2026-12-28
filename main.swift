// LastTab: in Safari, Cmd-W on a window's last tab sends it to the Start Page
// instead of closing the window. No network, config file, or user input.
import AppKit
import Carbon.HIToolbox

let safariID = "com.apple.Safari"
let appleEventsDeniedError = -1743

// The only script this app runs. It is a constant; nothing is ever inserted into it.
let closeTabSource = """
with timeout of 5 seconds
  tell application "Safari"
    if (count of windows) is 0 then return
    set w to front window
    set n to 0
    try
      set n to count of tabs of w
    end try
    if n is 0 then
      close w
    else if n is 1 then
      set URL of current tab of w to "favorites://" -- Safari's Start Page
    else
      close current tab of w
    end if
  end tell
end timeout
"""

let closeTabScript: NSAppleScript = {
    guard let script = NSAppleScript(source: closeTabSource) else {
        fatalError("LastTab: invalid AppleScript")
    }
    var error: NSDictionary?
    guard script.compileAndReturnError(&error) else {
        fatalError("LastTab: AppleScript does not compile: \(String(describing: error))")
    }
    return script
}()

var hotKey: EventHotKeyRef?

// Cmd-W is claimed only while Safari is frontmost; other apps never lose it.
@MainActor func setHotKey(active: Bool) {
    if active, hotKey == nil {
        let id = EventHotKeyID(signature: OSType(0x4C54_4142), id: 1) // "LTAB"
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_W), UInt32(cmdKey), id,
                                         GetApplicationEventTarget(), 0, &hotKey)
        if status != noErr { NSLog("LastTab: could not register Cmd-W (%d)", status) }
    } else if !active, let key = hotKey {
        UnregisterEventHotKey(key)
        hotKey = nil
    }
}

@MainActor func isSafari(_ app: NSRunningApplication?) -> Bool {
    app?.bundleIdentifier == safariID
}

@MainActor func closeTab() {
    var error: NSDictionary?
    closeTabScript.executeAndReturnError(&error)
    guard let error else { return }
    NSLog("LastTab: %@", error)

    guard error[NSAppleScript.errorNumber] as? Int == appleEventsDeniedError else {
        NSSound.beep()
        return
    }

    // Permission to control Safari was refused. Give Cmd-W back and quit.
    setHotKey(active: false)
    let alert = NSAlert()
    alert.messageText = "LastTab can't control Safari"
    alert.informativeText = "Allow it in System Settings > Privacy & Security > Automation, then open LastTab again."
    NSApp.activate(ignoringOtherApps: true)
    alert.runModal()
    NSApp.terminate(nil)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // no Dock icon

var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                            eventKind: UInt32(kEventHotKeyPressed))
let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
    DispatchQueue.main.async { closeTab() }
    return noErr
}, 1, &pressed, nil, nil)
guard installed == noErr else { fatalError("LastTab: no event handler (\(installed))") }

NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
) { note in
    let front = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
    MainActor.assumeIsolated { setHotKey(active: isSafari(front)) }
}

setHotKey(active: isSafari(NSWorkspace.shared.frontmostApplication))
app.run()
