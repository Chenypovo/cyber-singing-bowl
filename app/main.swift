import AppKit
import SwiftUI
import WebKit

let store = UserDefaults.standard
store.register(defaults: ["skin": "real", "tone": "real", "size": 180, "volume": 0.7, "onClose": "hide", "language": "system"])

final class Panel: NSPanel {
    override var canBecomeKey: Bool { false }
    // Let the bowl sit right at a screen edge instead of being pushed back in.
    override func constrainFrameRect(_ r: NSRect, to s: NSScreen?) -> NSRect { r }
}

/// Sits on top of the web view and takes the clicks: click to strike, drag to move, right-click for the menu.
final class TouchView: NSView {
    weak var pet: Pet?
    private(set) var grab: (mouse: NSPoint, origin: NSPoint, hit: NSPoint)?
    private var dragging = false
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) {
        guard let w = window else { return }
        if e.modifierFlags.contains(.control) { return rightMouseDown(with: e) }
        guard let pet else { return }
        dragging = false
        grab = (pet.mouse(), w.frame.origin, e.locationInWindow)
    }

    private func moveIfDragging(to mouse: NSPoint) {
        guard let g = grab else { return }
        let dx = mouse.x - g.mouse.x, dy = mouse.y - g.mouse.y
        // Once a drag starts, returning to the starting point still counts as a drag.
        guard dragging || hypot(dx, dy) >= 4 else { return }
        dragging = true
        window?.setFrameOrigin(NSPoint(x: g.origin.x + dx, y: g.origin.y + dy))
    }

    override func mouseDragged(with e: NSEvent) {
        if let pet { moveIfDragging(to: pet.mouse()) }
    }

    override func mouseUp(with e: NSEvent) {
        guard let g = grab, let pet else { return }
        let mouse = pet.mouse()
        moveIfDragging(to: mouse)
        grab = nil
        if dragging {
            pet.savePosition()
            pet.finishDrag(at: mouse)
        } else {
            pet.press(g.hit)
        }
    }
    override func rightMouseDown(with e: NSEvent) {
        pet.map { NSMenu.popUpContextMenu($0.buildMenu(), with: e, for: self) }
    }
}

final class Pet: NSObject, ObservableObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate, WKScriptMessageHandler {
    var panel: Panel!, web: WKWebView!, touch: TouchView!, status: NSStatusItem!
    var ready = false, lastMouse = NSPoint(x: -1e6, y: -1e6), near = false
    @Published var stopped = false { didSet { apply() } } // only dragging works; every launch starts awake
    var settings: NSWindow?, applied = "", appliedSize = 0.0, appliedLanguage = ""
    var quit: () -> Void = { NSApp.terminate(nil) }
    var mouse: () -> NSPoint = { NSEvent.mouseLocation }
    var buttons: () -> Int = { NSEvent.pressedMouseButtons }

    var bowl: CGFloat { CGFloat(store.double(forKey: "size")) }
    var windowSize: NSSize { NSSize(width: bowl * 2, height: bowl * 1.24) } // room for the sound rings

    func applicationDidFinishLaunching(_ n: Notification) {
        let conf = WKWebViewConfiguration()
        conf.mediaTypesRequiringUserActionForPlayback = [] // hovering alone may make sound
        conf.userContentController.add(self, name: "pet")
        web = WKWebView(frame: .zero, configuration: conf)
        web.setValue(false, forKey: "drawsBackground")
        web.autoresizingMask = [.width, .height]
        touch = TouchView(); touch.pet = self
        touch.autoresizingMask = [.width, .height]

        panel = Panel(contentRect: NSRect(origin: .zero, size: windowSize),
                      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.level = .floating; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false; panel.canHide = false // ⌘H hides the settings window, not the bowl
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        for v in [web!, touch!] as [NSView] { v.frame = panel.contentView!.bounds; panel.contentView!.addSubview(v) }

        appliedSize = bowl; place(); panel.orderFrontRegardless()
        let dir = Bundle.main.resourceURL!.appendingPathComponent("web")
        web.loadFileURL(dir.appendingPathComponent("pet.html"), allowingReadAccessTo: dir)

        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = Pet.icon(); 
        let menu = NSMenu(); menu.delegate = self; status.menu = menu

        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in self?.place() }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: store, queue: .main) { [weak self] _ in self?.preferencesChanged() }
        applyLanguage(); showSettings()
        let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in self?.track() }
        t.tolerance = 0.002
        RunLoop.main.add(t, forMode: .common)
    }

    // MARK: mouse

    /// Follows the global mouse position. The window ignores clicks except over the bowl itself.
    func track() {
        guard ready, touch.grab == nil else { return } // while dragged, the window moves with the mouse
        let m = mouse(), moved = m != lastMouse
        let reach = panel.frame.insetBy(dx: -40, dy: -40)
        let isNear = reach.contains(m) || (moved && lastMouse.x > -1e5 && Pet.crosses(lastMouse, m, reach))
        if buttons() != 0 || !isNear {
            if near { near = false; js("leave()") }
        } else if moved || !near {
            if !near, lastMouse.x > -1e5 { send(lastMouse) } // where the pass began, so its speed is right
            near = true; send(m)
        }
        lastMouse = m
    }
    static func crosses(_ a: NSPoint, _ b: NSPoint, _ r: NSRect) -> Bool {
        (1..<24).contains { i in let k = CGFloat(i) / 24
            return r.contains(NSPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k)) }
    }
    func send(_ p: NSPoint) { js("pointer(\(p.x - panel.frame.minX),\(panel.frame.maxY - p.y))") }
    func finishDrag(at mouse: NSPoint) {
        // Rebase both trackers without sweeping the cursor across the relocated bowl.
        lastMouse = mouse
        near = true
        js("finishDrag(\(mouse.x - panel.frame.minX),\(panel.frame.maxY - mouse.y))")
    }
    func press(_ p: NSPoint) { js("press(\(p.x),\(panel.frame.height - p.y))") }
    func js(_ s: String) { web.evaluateJavaScript(s) }

    func userContentController(_ c: WKUserContentController, didReceive msg: WKScriptMessage) {
        guard let o = msg.body as? [String: Any] else { return }
        if o["ready"] != nil { ready = true; apply() }
        if let over = o["over"] as? Bool { panel.ignoresMouseEvents = !over }
        if o["toggle"] != nil { toggleStop() }
        if let e = o["error"] { NSLog("pet page: %@", "\(e)") }
    }
    /// Settings window, menu bar and right-click menu all just write preferences; this is where they take effect.
    func preferencesChanged() {
        if bowl != appliedSize { appliedSize = bowl; place() }
        applyLanguage(); apply()
    }
    /// The other menus are built fresh each time they open.
    func applyLanguage() {
        let name = tr("颂钵", "Singing Bowl")
        guard name != appliedLanguage else { return }
        appliedLanguage = name
        NSApp.mainMenu = mainMenu(); settings?.title = name; status.button?.setAccessibilityLabel(name)
    }
    func apply() {
        let s = "configure({skin:'\(store.string(forKey: "skin")!)',tone:'\(store.string(forKey: "tone")!)',volume:\(store.double(forKey: "volume")),off:\(stopped)})"
        guard ready, s != applied else { return }
        applied = s; js(s)
    }
    @objc func toggleStop() { stopped.toggle() }

    // MARK: position

    /// Puts the bowl where it was left, or near the lower right the first time, always fully on a screen.
    func place() {
        let main = NSScreen.main ?? NSScreen.screens[0]
        var c = NSPoint(x: main.visibleFrame.maxX - 200, y: main.visibleFrame.minY + 190)
        if let s = store.string(forKey: "center") { c = NSPointFromString(s) }
        let screen = (NSScreen.screens.first { $0.frame.contains(c) } ?? main).visibleFrame.insetBy(dx: bowl / 2, dy: bowl / 2)
        c.x = min(max(c.x, screen.minX), screen.maxX); c.y = min(max(c.y, screen.minY), screen.maxY)
        let z = windowSize
        panel.setFrame(NSRect(x: c.x - z.width / 2, y: c.y - z.height / 2, width: z.width, height: z.height), display: true)
    }
    func savePosition() { store.set(NSStringFromPoint(NSPoint(x: panel.frame.midX, y: panel.frame.midY)), forKey: "center"); place() }

    // MARK: menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for i in buildMenu().items { i.menu?.removeItem(i); menu.addItem(i) }
    }
    func buildMenu(dock: Bool = false) -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ key: String, _ value: Any, to m: NSMenu) {
            let i = NSMenuItem(title: title, action: #selector(choose(_:)), keyEquivalent: "")
            i.target = self; i.representedObject = [key, value] as [Any]
            i.state = (store.object(forKey: key) as? NSObject)?.isEqual(value) == true ? .on : .off
            m.addItem(i)
        }
        func group(_ title: String, _ key: String, _ options: [(String, Any)]) {
            let sub = NSMenu(); options.forEach { add($0.0, key, $0.1, to: sub) }
            let i = NSMenuItem(title: title, action: nil, keyEquivalent: ""); i.submenu = sub; menu.addItem(i)
        }
        let stop = NSMenuItem(title: stopped ? tr("恢复互动", "Resume Interaction") : tr("停止互动", "Stop Interaction"), action: #selector(toggleStop), keyEquivalent: "")
        stop.target = self; menu.addItem(stop); menu.addItem(.separator())
        add(tr("写实", "Realistic"), "skin", "real", to: menu); add(tr("像素", "Pixel"), "skin", "pixel", to: menu)
        menu.addItem(.separator())
        group(tr("音色", "Tone"), "tone", [(tr("低沉", "Deep"), "real"), (tr("清亮", "Bright"), "pixel")])
        group(tr("音量", "Volume"), "volume", [(tr("静音", "Mute"), 0.0), (tr("轻", "Soft"), 0.4), (tr("中", "Medium"), 0.7), (tr("响", "Loud"), 1.0)])
        group(tr("大小", "Size"), "size", [(tr("小", "Small"), 120), (tr("中", "Medium"), 180), (tr("大", "Large"), 280)])
        if dock { return menu } // the Dock adds its own Quit
        menu.addItem(.separator())
        let w = NSMenuItem(title: tr("设置…", "Settings…"), action: #selector(showSettings), keyEquivalent: "")
        w.target = self; menu.addItem(w)
        let q = NSMenuItem(title: tr("退出颂钵", "Quit Singing Bowl"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        q.target = NSApp; menu.addItem(q)
        return menu
    }
    @objc func choose(_ i: NSMenuItem) {
        guard let a = i.representedObject as? [Any], let key = a[0] as? String else { return }
        store.set(a[1], forKey: key)
    }

    func applicationDockMenu(_ s: NSApplication) -> NSMenu? { buildMenu(dock: true) }
    func mainMenu() -> NSMenu {
        let bar = NSMenu()
        func menu(_ title: String, _ items: [(String, Selector, String)]) {
            let m = NSMenu(title: title); items.forEach { m.addItem(withTitle: $0.0, action: $0.1, keyEquivalent: $0.2) }
            let i = NSMenuItem(); i.submenu = m; bar.addItem(i)
        }
        menu(tr("颂钵", "Singing Bowl"), [(tr("关于颂钵", "About Singing Bowl"), #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), (tr("设置…", "Settings…"), #selector(showSettings), ","),
                    (tr("隐藏颂钵", "Hide Singing Bowl"), #selector(NSApplication.hide(_:)), "h"), (tr("退出颂钵", "Quit Singing Bowl"), #selector(NSApplication.terminate(_:)), "q")])
        menu(tr("窗口", "Window"), [(tr("关闭", "Close"), #selector(NSWindow.performClose(_:)), "w"), (tr("最小化", "Minimize"), #selector(NSWindow.performMiniaturize(_:)), "m")])
        return bar
    }

    // MARK: settings window

    @objc func showSettings() {
        if settings == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(pet: self)))
            w.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
            w.title = tr("颂钵", "Singing Bowl"); w.titleVisibility = .hidden; w.titlebarAppearsTransparent = true
            w.isReleasedWhenClosed = false; w.delegate = self
            w.setContentSize(w.contentView!.fittingSize); w.center(); settings = w // size first, or it centers an empty window
        }
        NSApp.setActivationPolicy(.regular) // brings the Dock icon back if closing had hidden it
        settings?.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { NSApp.activate(ignoringOtherApps: true) }
    }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows f: Bool) -> Bool { showSettings(); return false }
    func windowShouldClose(_ w: NSWindow) -> Bool {
        w.orderOut(nil)
        switch store.string(forKey: "onClose") {
        case "hideDock": NSApp.setActivationPolicy(.accessory) // menu bar only; Settings there reopens the window
        case "quit": quit()
        default: break
        }
        return false
    }

    static func icon() -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let b = NSBezierPath(); b.move(to: NSPoint(x: 2, y: 10))
            b.curve(to: NSPoint(x: 16, y: 10), controlPoint1: NSPoint(x: 3, y: 0.5), controlPoint2: NSPoint(x: 15, y: 0.5)); b.close(); b.fill()
            let r = NSBezierPath(ovalIn: NSRect(x: 2, y: 8.4, width: 14, height: 4)); r.lineWidth = 1.3; r.stroke()
            return true
        }
        img.isTemplate = true; return img
    }
}

let app = NSApplication.shared, pet = Pet()
app.delegate = pet
app.setActivationPolicy(.regular)
#if SELFTEST
startSelfTest(pet)
#endif
app.run()
