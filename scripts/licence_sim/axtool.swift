// axtool.swift — a tiny Accessibility (AX) helper for the CI drive harness.
//
// The AppleScript-based harness (drive_app.sh) was slow and fragile: every
// System Events round trip costs 0.5-8 s, `every button of entire contents`
// fails on macOS 26 (-1700), and labels are matched on title only. This tool
// talks to the AX API directly (milliseconds per tree walk) and gives the
// harness deterministic primitives:
//
//   axtool trusted                       → "1"/"0" (AXIsProcessTrusted)
//   axtool pid <bundle-id | bundle-path> → pid of the running app
//   axtool frontmost <pid>               → activate the app
//   axtool windows <pid>                 → one line per window: idx|title|role|x,y,w,h
//   axtool dump <pid> [maxdepth]         → full AX tree of every window (role | title | desc | value | x,y,w,h | enabled)
//   axtool texts <pid>                   → every static text / button label, one per line (for state polling)
//   axtool buttons <pid>                 → buttons in depth-first order: idx|labels|x,y,w,h|enabled
//   axtool click <pid> <label>           → press the first element whose title/description/value == label ("~text" = prefix)
//   axtool clickn <pid> <n>              → press the n-th button (depth-first, 1-based)
//   axtool settext <pid> <text>          → focus + set the value of the first text field
//   axtool press <pid> <keycode>         → post a key down/up to the app (36 = Return, 53 = Escape)
//   axtool clickat <pid> <x> <y>         → click at a screen point
//
// Build (on the runner): swiftc -O -swift-version 5 axtool.swift -o /tmp/axtool
// macOS 26 SDK: kAXSecureTextFieldRole / kAXSearchFieldRole / kAXLinkRole are no
// longer exported (run 52442175948's full build log) — secure and search fields
// report kAXTextFieldRole with a subrole, so the TextField checks cover them;
// the link role is spelled out as the literal it is.
// Exit codes: 0 ok · 2 not found · 3 AX not trusted · 1 usage/other error.
import AppKit
import ApplicationServices
import Foundation

func fail(_ msg: String, _ code: Int32) -> Never {
    FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
    exit(code)
}

func attr(_ el: AXUIElement, _ name: String) -> AnyObject? {
    var value: CFTypeRef?
    let err = AXUIElementCopyAttributeValue(el, name as CFString, &value)
    return err == .success ? value : nil
}

func string(_ el: AXUIElement, _ name: String) -> String? {
    guard let v = attr(el, name) else { return nil }
    if let s = v as? String { return s }
    if let n = v as? NSNumber { return n.stringValue }
    return nil
}

func bool(_ el: AXUIElement, _ name: String) -> Bool? {
    guard let v = attr(el, name) else { return nil }
    return (v as? NSNumber)?.boolValue
}

func frame(_ el: AXUIElement) -> CGRect? {
    guard let p = attr(el, kAXPositionAttribute), let s = attr(el, kAXSizeAttribute),
          CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
    var pt = CGPoint.zero, sz = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &pt), AXValueGetValue(s as! AXValue, .cgSize, &sz) else { return nil }
    return CGRect(origin: pt, size: sz)
}

func children(_ el: AXUIElement) -> [AXUIElement] {
    var values: CFArray?
    let err = AXUIElementCopyAttributeValues(el, kAXChildrenAttribute as CFString, 0, 4096, &values)
    guard err == .success, let arr = values as? [AXUIElement] else { return [] }
    return arr
}

struct Node { let el: AXUIElement; let depth: Int }

/// Depth-first walk (the order the screen reader sees: parents before children).
func optional(_ el: AXUIElement, _ attribute: String) -> AXUIElement? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, attribute as CFString, &value) == .success, let v = value else { return nil }
    return (v as! AXUIElement)
}

func walk(_ root: AXUIElement, maxDepth: Int, visit: (AXUIElement, Int) -> Void) {
    var stack: [Node] = [Node(el: root, depth: 0)]
    while let n = stack.popLast() {
        visit(n.el, n.depth)
        if n.depth < maxDepth {
            for c in children(n.el).reversed() { stack.append(Node(el: c, depth: n.depth + 1)) }
        }
    }
}

func windows(_ app: AXUIElement) -> [AXUIElement] {
    return children(app).filter { string($0, kAXRoleAttribute) == kAXWindowRole }
}

func describe(_ el: AXUIElement) -> (role: String, title: String, desc: String, value: String, enabled: String) {
    let role = string(el, kAXRoleAttribute) ?? ""
    let title = string(el, kAXTitleAttribute) ?? ""
    let desc = string(el, kAXDescriptionAttribute) ?? ""
    var value = string(el, kAXValueAttribute) ?? ""
    value = value.replacingOccurrences(of: "\n", with: "⏎").replacingOccurrences(of: "|", with: "¦")
    let en = bool(el, kAXEnabledAttribute)
    return (role, title, desc, value, en == nil ? "-" : (en! ? "1" : "0"))
}

func app(_ pid: Int32) -> AXUIElement {
    let el = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(el, 2)
    return el
}

func fmt(_ r: CGRect) -> String {
    return String(format: "%.0f,%.0f,%.0f,%.0f", r.origin.x, r.origin.y, r.size.width, r.size.height)
}

func findPid(_ key: String) -> Int32 {
    let apps = NSWorkspace.shared.runningApplications
    var hits = apps.filter { $0.bundleIdentifier == key }
    if hits.isEmpty {
        hits = apps.filter { app in
            guard let url = app.bundleURL else { return false }
            return url.path == key || url.path.hasSuffix(key) || url.path.contains(key)
        }
    }
    guard let first = hits.first else { fail("no running app for \(key)", 2) }
    return first.processIdentifier
}

func frontmost(_ pid: Int32) {
    if let app = NSRunningApplication(processIdentifier: pid) {
        app.unhide()
        // activate(options:) went deprecated in macOS 14 (the note was the
        // only line the old `tail -3` build step ever showed).
        if #available(macOS 14.0, *) {
            _ = app.activate(from: NSRunningApplication.current, options: [])
        } else {
            _ = app.activate(options: [.activateIgnoringOtherApps])
        }
    }
}

func postKey(_ pid: Int32, _ code: CGKeyCode) {
    let src = CGEventSource(stateID: .combinedSessionState)
    for down in [true, false] {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: down) else { continue }
        e.postToPid(pid)
        usleep(20_000)
    }
}

/// A key with modifiers held (cmd 55, shift 56, opt 58, ctrl 59), posted to the pid.
func postKey(_ pid: Int32, _ code: CGKeyCode, modifiers: [String]) {
    let src = CGEventSource(stateID: .combinedSessionState)
    let keys: [String: (CGKeyCode, CGEventFlags)] = ["cmd": (55, .maskCommand), "shift": (56, .maskShift),
                                                     "opt": (58, .maskAlternate), "ctrl": (59, .maskControl)]
    var flags: CGEventFlags = []
    for name in modifiers { if let k = keys[name] { flags.insert(k.1) } }
    func post(_ k: CGKeyCode, _ down: Bool, _ f: CGEventFlags) {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: k, keyDown: down) else { return }
        e.flags = f
        e.postToPid(pid)
        usleep(20_000)
    }
    for name in modifiers { if let k = keys[name] { post(k.0, true, flags) } }
    post(code, true, flags)
    post(code, false, flags)
    for name in modifiers.reversed() { if let k = keys[name] { post(k.0, false, []) } }
}

/// Text typed one scalar at a time (each key event carries its UTF-16 units).
func typeText(_ pid: Int32, _ text: String) {
    let src = CGEventSource(stateID: .combinedSessionState)
    for scalar in text.unicodeScalars {
        var units = Array(String(scalar).utf16)
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: 0, keyDown: down) else { continue }
            e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            e.postToPid(pid)
            usleep(15_000)
        }
    }
}

/// A key with modifiers held, posted through the HID tap — the frontmost
/// window gets it whatever process owns it. macOS hosts an app's open panel in
/// another process (openAndSavePanelService), so keys posted to the app's pid
/// never reach the panel or its Go to Folder sheet (runs 52855225543 onward).
func hidKey(_ code: CGKeyCode, modifiers: [String]) {
    let src = CGEventSource(stateID: .combinedSessionState)
    let keys: [String: (CGKeyCode, CGEventFlags)] = ["cmd": (55, .maskCommand), "shift": (56, .maskShift),
                                                     "opt": (58, .maskAlternate), "ctrl": (59, .maskControl)]
    var flags: CGEventFlags = []
    for name in modifiers { if let k = keys[name] { flags.insert(k.1) } }
    func post(_ k: CGKeyCode, _ down: Bool, _ f: CGEventFlags) {
        guard let e = CGEvent(keyboardEventSource: src, virtualKey: k, keyDown: down) else { return }
        e.flags = f
        e.post(tap: .cghidEventTap)
        usleep(40_000)
    }
    for name in modifiers { if let k = keys[name] { post(k.0, true, flags) } }
    post(code, true, flags)
    post(code, false, flags)
    for name in modifiers.reversed() { if let k = keys[name] { post(k.0, false, []) } }
}

/// Text typed through the HID tap, one scalar at a time.
func hidType(_ text: String) {
    let src = CGEventSource(stateID: .combinedSessionState)
    for scalar in text.unicodeScalars {
        var units = Array(String(scalar).utf16)
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: src, virtualKey: 0, keyDown: down) else { continue }
            e.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            e.post(tap: .cghidEventTap)
            usleep(30_000)
        }
    }
}

func click(at point: CGPoint, pid: Int32) {
    let src = CGEventSource(stateID: .combinedSessionState)
    for kind in [CGEventType.leftMouseDown, .leftMouseUp] {
        guard let e = CGEvent(mouseEventSource: src, mouseType: kind, mouseCursorPosition: point, mouseButton: .left) else { continue }
        if kind == .leftMouseDown { e.setIntegerValueField(.mouseEventClickState, value: 1) }
        e.postToPid(pid)
        usleep(30_000)
    }
}

/// A real double-click on a point (clickState 1 then 2, 60 ms apart) through the
/// HID tap — an open panel's row opens the folder that way (events posted to
/// the pid alone left the panel on Documents, run 52873730517).
func doubleClick(at point: CGPoint) {
    let src = CGEventSource(stateID: .combinedSessionState)
    CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(80_000)
    for state in [1, 2] {
        for kind in [CGEventType.leftMouseDown, .leftMouseUp] {
            guard let e = CGEvent(mouseEventSource: src, mouseType: kind, mouseCursorPosition: point, mouseButton: .left) else { continue }
            if kind == .leftMouseDown { e.setIntegerValueField(.mouseEventClickState, value: Int64(state)) }
            e.post(tap: .cghidEventTap)
            usleep(30_000)
        }
        usleep(60_000)
    }
}

/// Press an element: AX press first, a real mouse click on its centre second.
func press(_ el: AXUIElement, pid: Int32) -> Bool {
    if AXUIElementPerformAction(el, kAXPressAction as CFString) == .success { return true }
    guard let r = frame(el), r.width > 0, r.height > 0 else { return false }
    click(at: CGPoint(x: r.midX, y: r.midY), pid: pid)
    return true
}

func labels(_ el: AXUIElement) -> [String] {
    let d = describe(el)
    return [d.title, d.desc, d.value, string(el, kAXHelpAttribute) ?? ""].filter { !$0.isEmpty }
}

let args = CommandLine.arguments
guard args.count >= 2 else {
    print("usage: axtool <trusted|pid|frontmost|windows|dump|texts|buttons|click|clickn|settext|press|clickat> ...")
    exit(1)
}
let cmd = args[1]

if cmd == "trusted" {
    print(AXIsProcessTrusted() ? "1" : "0")
    exit(0)
}

switch cmd {
case "pid":
    guard args.count >= 3 else { fail("pid <key>", 1) }
    print(findPid(args[2]))
case "frontmost":
    guard args.count >= 3, let pid = Int32(args[2]) else { fail("frontmost <pid>", 1) }
    frontmost(pid)
case "press":
    guard args.count >= 4, let pid = Int32(args[2]), let code = UInt16(args[3]) else { fail("press <pid> <keycode>", 1) }
    frontmost(pid)
    usleep(150_000)
    postKey(pid, code)
case "pressmod":
    guard args.count >= 5, let pid = Int32(args[2]), let code = UInt16(args[3]) else { fail("pressmod <pid> <keycode> cmd|shift|opt|ctrl...", 1) }
    frontmost(pid)
    usleep(150_000)
    postKey(pid, code, modifiers: Array(args[4...]))
case "type":
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("type <pid> <text>", 1) }
    frontmost(pid)
    usleep(150_000)
    typeText(pid, args[3])
case "hidkey":
    guard args.count >= 3, let code = UInt16(args[2]) else { fail("hidkey <keycode> cmd|shift|opt|ctrl...", 1) }
    hidKey(code, modifiers: Array(args.dropFirst(3)))
case "hidtype":
    guard args.count >= 3 else { fail("hidtype <text>", 1) }
    hidType(args[2])
case "clickat":
    guard args.count >= 5, let pid = Int32(args[2]), let x = Double(args[3]), let y = Double(args[4]) else { fail("clickat <pid> <x> <y>", 1) }
    click(at: CGPoint(x: x, y: y), pid: pid)
case "windows":
    guard args.count >= 3, let pid = Int32(args[2]) else { fail("windows <pid>", 1) }
    for (i, w) in windows(app(pid)).enumerated() {
        let d = describe(w)
        print("\(i + 1)|\(d.title)|\(d.role)|\(frame(w).map(fmt) ?? "")")
    }
case "dump":
    guard args.count >= 3, let pid = Int32(args[2]) else { fail("dump <pid> [maxdepth]", 1) }
    let maxDepth = args.count >= 4 ? Int(args[3]) ?? 40 : 40
    let out = NSMutableString()
    for (i, w) in windows(app(pid)).enumerated() {
        let d = describe(w)
        out.append("-- window \(i + 1): \(d.title) [\(frame(w).map(fmt) ?? "")]\n")
        walk(w, maxDepth: maxDepth) { el, depth in
            let d = describe(el)
            let f = frame(el).map(fmt) ?? ""
            out.append(String(repeating: "  ", count: depth + 1) + "\(d.role) | \(d.title) | \(d.desc) | \(d.value) | \(f) | \(d.enabled)\n")
        }
    }
    print(out)
case "texts":
    guard args.count >= 3, let pid = Int32(args[2]) else { fail("texts <pid>", 1) }
    var lines: [String] = []
    for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            let d = describe(el)
            if d.role == kAXStaticTextRole || d.role == kAXButtonRole || d.role == kAXCheckBoxRole || d.role == kAXRadioButtonRole || d.role == kAXTextFieldRole {
                let parts = [d.title, d.desc, d.value].filter { !$0.isEmpty }
                if !parts.isEmpty { lines.append("\(d.role.replacingOccurrences(of: "AX", with: "")):" + parts.joined(separator: " / ")) }
            }
        }
    }
    print(lines.joined(separator: "\n"))
case "buttons":
    guard args.count >= 3, let pid = Int32(args[2]) else { fail("buttons <pid>", 1) }
    var idx = 0
    for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            if describe(el).role == kAXButtonRole {
                idx += 1
                let d = describe(el)
                let lab = labels(el).joined(separator: " / ").replacingOccurrences(of: "\n", with: "⏎")
                print("\(idx)|\(lab)|\(frame(el).map(fmt) ?? "")|\(d.enabled)")
            }
        }
    }
case "click":
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("click <pid> <label>", 1) }
    // A label written "~prefix" matches any title/description/value that starts
    // with it (the Sort pill reads "Sort 12 Files" / "Sort 1 File", a moving count).
    let raw = args[3].trimmingCharacters(in: .whitespacesAndNewlines)
    let prefix = raw.hasPrefix("~")
    let want = raw.dropFirst(prefix ? 1 : 0).lowercased()
    var found = false
    outer: for w in windows(app(pid)) {
        var candidates: [AXUIElement] = []
        walk(w, maxDepth: 60) { el, _ in
            let r = describe(el).role
            // AXTextField: an open panel's column view names each file in a text
            // field inside its row (run 52842042447: the demo folder was in the
            // texts but "File Florist Demo" was "not found" — the field was not a
            // candidate); a text field is not pressable, so press() clicks it.
            if [kAXButtonRole, kAXRowRole, kAXStaticTextRole, kAXImageRole, kAXCheckBoxRole, kAXRadioButtonRole, kAXMenuItemRole, kAXPopUpButtonRole, "AXLink", "AXGroupRole", kAXTextFieldRole].contains(r) || r.isEmpty {
                candidates.append(el)
            }
        }
        for el in candidates {
            if labels(el).contains(where: {
                let l = $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                return prefix ? l.hasPrefix(want) : l == want
            }) {
                if press(el, pid: pid) { found = true; break outer }
            }
        }
    }
    if !found { fail("not found: \(args[3])", 2) }
    print("clicked \(args[3])")
case "open":
    // The row's AXOpen action, as the Finder's panels offer it for folders.
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("open <pid> <label>", 1) }
    let openWant = args[3].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    var opened = false
    outer: for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            if !opened && labels(el).contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == openWant }) {
                var row: AXUIElement? = el
                for _ in 0..<6 {
                    if describe(row!).role == kAXRowRole { break }
                    var holder: CFTypeRef?
                    guard let current = row, AXUIElementCopyAttributeValue(current, kAXParentAttribute as CFString, &holder) == .success,
                          let parent = holder else { row = nil; break }
                    row = unsafeBitCast(parent, to: AXUIElement.self)
                }
                if let row, describe(row).role == kAXRowRole {
                    AXUIElementSetAttributeValue(row, kAXSelectedAttribute as CFString, kCFBooleanTrue)
                    if AXUIElementPerformAction(row, "AXOpen" as CFString) == .success { opened = true }
                }
            }
        }
        if opened { break outer }
    }
    print(opened ? "opened \(args[3])" : "no open action for \(args[3])")
    exit(opened ? 0 : 3)
case "dblclick":
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("dblclick <pid> <label>", 1) }
    frontmost(pid)
    usleep(150_000)
    let want = args[3].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    var found = false
    outer: for w in windows(app(pid)) {
        var candidates: [AXUIElement] = []
        walk(w, maxDepth: 60) { el, _ in
            let r = describe(el).role
            if [kAXRowRole, kAXStaticTextRole, kAXTextFieldRole, kAXImageRole, "AXGroup", "AXCell"].contains(r) || r.isEmpty { candidates.append(el) }
        }
        for el in candidates {
            if labels(el).contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == want }) {
                guard let r = frame(el), r.width > 0, r.height > 0 else { continue }
                doubleClick(at: CGPoint(x: r.midX, y: r.midY))
                found = true
                break outer
            }
        }
    }
    if !found { fail("not found: \(args[3])", 2) }
    print("double-clicked \(args[3])")
case "clickn":
    guard args.count >= 4, let pid = Int32(args[2]), let n = Int(args[3]) else { fail("clickn <pid> <n>", 1) }
    var all: [AXUIElement] = []
    for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in if describe(el).role == kAXButtonRole { all.append(el) } }
    }
    guard n >= 1, n <= all.count else { fail("only \(all.count) buttons", 2) }
    let el = all[n - 1]
    let lab = labels(el).joined(separator: " / ")
    if !press(el, pid: pid) { fail("press failed", 1) }
    print("clicked button \(n) of \(all.count)\(lab.isEmpty ? "" : ": " + lab)")
case "settext":
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("settext <pid> <text>", 1) }
    var field: AXUIElement?
    outer: for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            let r = describe(el).role
            if field == nil && (r == kAXTextFieldRole || r == kAXComboBoxRole) { field = el }
        }
        if field != nil { break outer }
    }
    guard let f = field else { fail("no text field", 2) }
    AXUIElementSetAttributeValue(f, kAXFocusedAttribute as CFString, kCFBooleanTrue)
    let err = AXUIElementSetAttributeValue(f, kAXValueAttribute as CFString, args[3] as CFTypeRef)
    if err != .success { fail("set failed: \(err.rawValue)", 1) }
    print("set")
case "select":
    // select <pid> <label> — mark the row that shows the label as selected
    // (an open panel's browser takes the selection through AXSelected on the
    // row; a click on the name's text field alone left panel.url nil — runs
    // 52842042447 and 52848335089 chose nothing for either app).
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("select <pid> <label>", 1) }
    let wantSelect = args[3].lowercased()
    var target: AXUIElement?
    outerSelect: for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            if target == nil && labels(el).contains(where: { $0.lowercased() == wantSelect }) { target = el }
        }
        if target != nil { break outerSelect }
    }
    guard var node = target else { fail("not found: \(args[3])", 2) }
    var row = node
    while describe(row).role != kAXRowRole, let parent = optional(row, kAXParentAttribute) { row = parent }
    var ok = false
    for el in [row, node] {
        if AXUIElementSetAttributeValue(el, kAXSelectedAttribute as CFString, kCFBooleanTrue) == .success { ok = true }
    }
    print(ok ? "selected \(args[3])" : "select failed: \(args[3])")
case "enabled":
    // enabled <pid> <label> — "1" when the button with that title is enabled
    guard args.count >= 4, let pid = Int32(args[2]) else { fail("enabled <pid> <label>", 1) }
    let wantEnabled = args[3].lowercased()
    var state = "0"
    for w in windows(app(pid)) {
        walk(w, maxDepth: 60) { el, _ in
            let d = describe(el)
            if d.role == kAXButtonRole && d.title.lowercased() == wantEnabled, let en = bool(el, kAXEnabledAttribute) { state = en ? "1" : "0" }
        }
    }
    print(state)
default:
    fail("unknown command \(cmd)", 1)
}
