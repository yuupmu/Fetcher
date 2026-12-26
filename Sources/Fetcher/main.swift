import AppKit
import SwiftUI

final class FirstClickHost<V: View>: NSHostingView<V> { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel(); var window: NSWindow!, settings: NSWindow?, monitor: Any?
    func applicationDidFinishLaunching(_ n: Notification) {
        buildMenu(); model.openSettings = { [weak self] in self?.openSettings() }
        model.languageChanged = { [weak self] in self?.buildMenu(); self?.settings?.title = L("Settings") }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1360, height: 860), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        w.title = "Fetcher"; w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.minSize = NSSize(width: 980, height: 560); w.appearance = NSAppearance(named: .darkAqua); w.backgroundColor = C.side
        w.isReleasedWhenClosed = false; w.contentView = FirstClickHost(rootView: RootView(m: model)); window = w
        let a = CommandLine.arguments
        if let i = a.firstIndex(of: "--check"), i + 1 < a.count { SelfCheck.run(self, out: a[i + 1]); return }
        w.center(); w.setFrameAutosaveName("main"); w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in self?.key(e) == true ? nil : e }
        DispatchQueue.main.async { self.model.focusList?() }
    }
    /// ↑↓ 이동하며 듣기, Space 재생/정지, L 좋아요, M 음소거, R 반복, ⌘F 검색
    func key(_ e: NSEvent) -> Bool {
        guard e.window === window else { return false }
        let mod = e.modifierFlags.intersection([.command, .option, .control]), typing = window.firstResponder is NSTextView
        if mod == .command, e.charactersIgnoringModifiers == "f" { if model.place == .packs, model.packID == nil { model.place = .all }; DispatchQueue.main.async { self.model.focusSearch?() }; return true }
        guard mod.isEmpty else { return false }
        switch e.keyCode {
        case 125, 126:
            if e.modifierFlags.contains(.shift) { return false }
            if model.place == .packs && model.packID == nil { return false }
            if typing { model.focusList?() }; model.move(e.keyCode == 125 ? 1 : -1); return true
        case 53 where typing: if !model.query.isEmpty { model.query = "" } else { model.focusList?() }; return true
        default: break
        }
        if typing { return false }
        switch e.keyCode {
        case 49: if model.player.current == nil { model.move(1) } else { model.player.toggle() }; return true
        case 36: model.player.seek(0); return true
        case 37: if let s = model.all.first(where: { $0.path == model.selected }) { model.like(s) }; return true
        case 46: model.player.muted.toggle(); return true
        case 15: model.player.loop.toggle(); return true
        default: return false
        }
    }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows f: Bool) -> Bool { if !f { window.makeKeyAndOrderFront(nil) }; return true }
    @objc func openSettings() {
        let w = settings ?? {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(m: model))); w.styleMask = [.titled, .closable]; w.isReleasedWhenClosed = false
            w.appearance = NSAppearance(named: .darkAqua); w.backgroundColor = C.bg; w.titlebarAppearsTransparent = true; w.center(); return w
        }()
        w.title = L("Settings"); settings = w; if !Player.silent { w.makeKeyAndOrderFront(nil) }
    }
    private func buildMenu() {
        let bar = NSMenu()
        func add(_ t: String, _ items: [(String, Selector, String)?]) { let i = NSMenuItem(), s = NSMenu(title: t); for x in items { if let x { s.addItem(NSMenuItem(title: x.0, action: x.1, keyEquivalent: x.2)) } else { s.addItem(.separator()) } }; i.submenu = s; bar.addItem(i) }
        let n = "Fetcher"
        add(n, [(L("About %@", n), #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), nil, (L("Settings…"), #selector(openSettings), ","), nil, (L("Hide %@", n), #selector(NSApplication.hide(_:)), "h"), (L("Quit %@", n), #selector(NSApplication.terminate(_:)), "q")])
        add(L("Edit"), [(L("Undo"), Selector(("undo:")), "z"), nil, (L("Cut"), #selector(NSText.cut(_:)), "x"), (L("Copy"), #selector(NSText.copy(_:)), "c"), (L("Paste"), #selector(NSText.paste(_:)), "v"), (L("Select All"), #selector(NSText.selectAll(_:)), "a")])
        add(L("Window"), [(L("Close"), #selector(NSWindow.performClose(_:)), "w"), (L("Minimize"), #selector(NSWindow.performMiniaturize(_:)), "m"), (L("Full Screen"), #selector(NSWindow.toggleFullScreen(_:)), "")])
        NSApp.mainMenu = bar
    }
}
// 입력칸 우클릭 메뉴처럼 macOS 가 넣는 글자도 앱 언어를 따르게 합니다. 이번 실행에만 적용되고 시스템 설정은 바꾸지 않습니다.
do {
    let u = (try? Data(contentsOf: Paths.home.appendingPathComponent("user.json"))).flatMap { try? JSONDecoder().decode(UserData.self, from: $0) }, d = UserDefaults.standard
    d.setVolatileDomain(d.volatileDomain(forName: UserDefaults.argumentDomain).merging(["AppleLanguages": [u?.lang ?? "en"]]) { $1 }, forName: UserDefaults.argumentDomain)
}
let app = NSApplication.shared, delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(CommandLine.arguments.contains("--check") ? .accessory : .regular)
app.run()
