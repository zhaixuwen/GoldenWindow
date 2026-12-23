// GoldenWindow — 把前台窗口调整为黄金比例 (长边 : 短边 = φ ≈ 1.618)
// 菜单栏常驻应用，快捷键 ⌥⌘G。
// 可选「自动调整」：新窗口打开时、用户手动缩放窗口后自动恢复为黄金比例。

import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// 黄金比例 φ = (1 + √5) / 2 ≈ 1.6180339887
let phi: CGFloat = (1.0 + 5.0.squareRoot()) / 2.0

let goldenHotKeySignature: OSType = 0x474C4457 // 'GLDW'

// MARK: - 多语言

/// 界面语言：跟随系统（默认），或在菜单里手动指定。文案位于 Resources/{en,zh-Hans}.lproj/Localizable.strings
enum AppLanguage: String, CaseIterable {
    case system
    case zhHans = "zh-Hans"
    case en

    var title: String {
        switch self {
        case .system: return L("language.system")
        case .zhHans: return "简体中文"
        case .en: return "English"
        }
    }
}

var appLanguage: AppLanguage {
    get { AppLanguage(rawValue: UserDefaults.standard.string(forKey: "language") ?? "") ?? .system }
    set { UserDefaults.standard.set(newValue.rawValue, forKey: "language") }
}

func localizedBundle(for lang: AppLanguage) -> Bundle {
    let code: String
    switch lang {
    case .system: return Bundle.main   // 按系统首选语言自动选择，缺失时回落到开发语言 en
    case .zhHans: code = "zh-Hans"
    case .en: code = "en"
    }
    if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
       let bundle = Bundle(path: path) {
        return bundle
    }
    return Bundle.main
}

/// 取本地化文案，例如 L("menu.adjust")
func L(_ key: String) -> String {
    localizedBundle(for: appLanguage).localizedString(forKey: key, value: nil, table: "Localizable")
}

enum ResizeMode: String {
    case area   // 面积不变，围绕原中心缩放
    case height // 高度不变，只改宽度
    case width  // 宽度不变，只改高度

    var title: String {
        switch self {
        case .area:   return L("mode.area")
        case .height: return L("mode.height")
        case .width:  return L("mode.width")
        }
    }
}

// 私有 API：拿到 AXUIElement 对应的 CGWindowID，用作稳定的窗口标识
@_silgen_name("_AXUIElementGetWindow")
private func _AXUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>) -> AXError

// MARK: - 窗口几何

func primaryScreenHeight() -> CGFloat {
    let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.screens.first
    return primary?.frame.height ?? 0
}

func axSize(_ el: AXUIElement) -> CGSize? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, kAXSizeAttribute as CFString, &value) == .success,
          let v = value else { return nil }
    var size = CGSize.zero
    guard AXValueGetValue(v as! AXValue, .cgSize, &size) else { return nil }
    return size
}

func axPosition(_ el: AXUIElement) -> CGPoint? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, kAXPositionAttribute as CFString, &value) == .success,
          let v = value else { return nil }
    var point = CGPoint.zero
    guard AXValueGetValue(v as! AXValue, .cgPoint, &point) else { return nil }
    return point
}

func axString(_ el: AXUIElement, _ attr: String) -> String? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, attr as CFString, &value) == .success else { return nil }
    return value as? String
}

func axBool(_ el: AXUIElement, _ attr: String) -> Bool {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, attr as CFString, &value) == .success else { return false }
    return (value as? Bool) ?? false
}

func axWindows(_ appEl: AXUIElement) -> [AXUIElement] {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(appEl, kAXWindowsAttribute as CFString, &value) == .success,
          let arr = value as? [AXUIElement] else { return [] }
    return arr
}

func setAXSize(_ el: AXUIElement, _ size: CGSize) -> Bool {
    var s = size
    guard let v = AXValueCreate(.cgSize, &s) else { return false }
    return AXUIElementSetAttributeValue(el, kAXSizeAttribute as CFString, v) == .success
}

func setAXPosition(_ el: AXUIElement, _ point: CGPoint) -> Bool {
    var p = point
    guard let v = AXValueCreate(.cgPoint, &p) else { return false }
    return AXUIElementSetAttributeValue(el, kAXPositionAttribute as CFString, v) == .success
}

func isSizeSettable(_ el: AXUIElement) -> Bool {
    var settable: DarwinBoolean = false
    guard AXUIElementIsAttributeSettable(el, kAXSizeAttribute as CFString, &settable) == .success else { return false }
    return settable.boolValue
}

/// 标准、可缩放、非全屏窗口才参与调整。
func isAdjustableWindow(_ win: AXUIElement) -> Bool {
    // 必须是标准窗口（排除面板、对话框、弹窗等）
    guard axString(win, kAXSubroleAttribute as String) == (kAXStandardWindowSubrole as String) else { return false }
    if axBool(win, "AXFullScreen") { return false }
    if axBool(win, kAXMinimizedAttribute as String) { return false }
    return isSizeSettable(win)
}

func windowIDKey(_ win: AXUIElement) -> CGWindowID {
    var wid: CGWindowID = 0
    if _AXUIElementGetWindow(win, &wid) == .success, wid != 0 { return wid }
    return CGWindowID(truncatingIfNeeded: CFHash(win))
}

/// 找出与窗口（Cocoa 坐标）重叠面积最大的屏幕。
func screen(forCocoaRect rect: CGRect) -> NSScreen? {
    var best: NSScreen?
    var bestArea: CGFloat = 0
    for s in NSScreen.screens {
        let inter = s.frame.intersection(rect)
        let area = inter.isNull ? 0 : inter.width * inter.height
        if area > bestArea {
            bestArea = area
            best = s
        }
    }
    return best ?? NSScreen.main
}

/// 计算目标矩形并把窗口设置过去。返回是否成功。
@discardableResult
func fitWindow(_ win: AXUIElement, mode: ResizeMode) -> Bool {
    guard let size = axSize(win), let pos = axPosition(win),
          size.width > 20, size.height > 20 else { return false }

    // 长边 / 短边 = φ；横屏窗口 w/h = φ，竖屏窗口 w/h = 1/φ
    let ratio: CGFloat = size.width >= size.height ? phi : 1.0 / phi

    var w: CGFloat
    var h: CGFloat
    switch mode {
    case .area:
        let area = size.width * size.height
        w = (area * ratio).squareRoot()
        h = w / ratio
    case .height:
        h = size.height
        w = h * ratio
    case .width:
        w = size.width
        h = w / ratio
    }

    // AX 坐标（原点在左上）→ Cocoa 坐标（原点在左下）
    let primaryH = primaryScreenHeight()
    let oldRect = CGRect(x: pos.x, y: primaryH - pos.y - size.height,
                         width: size.width, height: size.height)
    let visible = screen(forCocoaRect: oldRect)?.visibleFrame ?? oldRect

    // 放不下就等比缩小
    let scale = min(1.0, visible.width / w, visible.height / h)
    w = (w * scale).rounded()
    h = (h * scale).rounded()

    // 保持中心点不动，再夹在可见区域内
    let cx = oldRect.midX
    let cy = oldRect.midY
    var x = (cx - w / 2).rounded()
    var y = (cy - h / 2).rounded()
    x = min(max(x, visible.minX), visible.maxX - w)
    y = min(max(y, visible.minY), visible.maxY - h)

    let newPos = CGPoint(x: x, y: (primaryH - y - h).rounded())
    let okSize = setAXSize(win, CGSize(width: w, height: h))
    let okPos = setAXPosition(win, newPos)
    return okSize && okPos
}

// MARK: - App

var gDelegate: AppDelegate?

let axObserverCallback: AXObserverCallback = { _, element, notification, _ in
    let name = notification as String
    DispatchQueue.main.async {
        gDelegate?.handleAXNotification(element: element, name: name)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    var menu: NSMenu!
    var infoItem: NSMenuItem!
    var modeItems: [ResizeMode: NSMenuItem] = [:]
    var languageItems: [AppLanguage: NSMenuItem] = [:]
    var autoItem: NSMenuItem!
    var hotKeyRef: EventHotKeyRef?
    var handlerRef: EventHandlerRef?

    // 自动调整状态
    var observers: [pid_t: AXObserver] = [:]
    var debounceItems: [CGWindowID: DispatchWorkItem] = [:]
    var lastSelfAdjust: [CGWindowID: Date] = [:]

    var mode: ResizeMode {
        get { ResizeMode(rawValue: UserDefaults.standard.string(forKey: "mode") ?? "") ?? .area }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "mode") }
    }

    var autoEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "autoEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "autoEnabled") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        gDelegate = self
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "aspectratio", accessibilityDescription: L("app.name"))
            button.image?.isTemplate = true
        }

        buildMenu()

        registerHotKey()

        // 监听 App 启动/退出，用于挂 AX 观察者
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(appLaunched(_:)),
                       name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(appTerminated(_:)),
                       name: NSWorkspace.didTerminateApplicationNotification, object: nil)

        // 首次运行：请求辅助功能权限（系统弹窗会把本 App 加进列表）
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)

        if autoEnabled {
            startAuto()
        }
    }

    // MARK: 菜单

    /// 按当前语言重建整个菜单（切换语言时调用）。
    func buildMenu() {
        let m = NSMenu()
        m.delegate = self
        m.autoenablesItems = false

        infoItem = NSMenuItem(title: L("info.initial"), action: nil, keyEquivalent: "")
        infoItem.isEnabled = false
        m.addItem(infoItem)
        m.addItem(.separator())

        let adjustItem = NSMenuItem(title: L("menu.adjust"), action: #selector(adjustAction), keyEquivalent: "g")
        adjustItem.keyEquivalentModifierMask = [.option, .command]
        adjustItem.target = self
        m.addItem(adjustItem)

        autoItem = NSMenuItem(title: L("menu.auto"), action: #selector(toggleAutoAction), keyEquivalent: "")
        autoItem.target = self
        m.addItem(autoItem)

        let modeParent = NSMenuItem(title: L("menu.mode"), action: nil, keyEquivalent: "")
        let modeMenu = NSMenu()
        modeItems = [:]
        for rm in [ResizeMode.area, .height, .width] {
            let item = NSMenuItem(title: rm.title, action: #selector(modeAction(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = rm.rawValue
            modeMenu.addItem(item)
            modeItems[rm] = item
        }
        modeParent.submenu = modeMenu
        m.addItem(modeParent)

        let langParent = NSMenuItem(title: L("menu.language"), action: nil, keyEquivalent: "")
        let langMenu = NSMenu()
        languageItems = [:]
        for lang in AppLanguage.allCases {
            let item = NSMenuItem(title: lang.title, action: #selector(languageAction(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = lang.rawValue
            langMenu.addItem(item)
            languageItems[lang] = item
        }
        langParent.submenu = langMenu
        m.addItem(langParent)

        m.addItem(.separator())

        let authItem = NSMenuItem(title: L("menu.accessibility"), action: #selector(openAccessibilitySettings), keyEquivalent: "")
        authItem.target = self
        m.addItem(authItem)

        let quitItem = NSMenuItem(title: L("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.target = NSApp
        m.addItem(quitItem)

        menu = m
        statusItem.menu = m
        statusItem.button?.image?.accessibilityDescription = L("app.name")

        refreshModeCheckmarks()
        refreshAutoCheckmark()
        refreshLanguageCheckmarks()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshModeCheckmarks()
        refreshAutoCheckmark()
        refreshLanguageCheckmarks()
        guard AXIsProcessTrusted() else {
            infoItem.title = L("info.no_permission")
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              let win = focusedWindow(of: app),
              let size = axSize(win) else {
            infoItem.title = L("info.no_window")
            return
        }
        let long = max(size.width, size.height)
        let short = min(size.width, size.height)
        let current = short > 0 ? long / short : 0
        let name = app.localizedName ?? L("info.window")
        let autoTag = autoEnabled ? L("info.auto_tag") : ""
        infoItem.title = String(format: L("info.line"),
                                name, size.width, size.height, current, autoTag)
    }

    func refreshModeCheckmarks() {
        for (rm, item) in modeItems {
            item.state = (rm == mode) ? .on : .off
        }
    }

    func refreshAutoCheckmark() {
        autoItem?.state = autoEnabled ? .on : .off
    }

    func refreshLanguageCheckmarks() {
        for (lang, item) in languageItems {
            item.state = (lang == appLanguage) ? .on : .off
        }
    }

    func focusedWindow(of app: NSRunningApplication) -> AXUIElement? {
        focusedWindow(of: AXUIElementCreateApplication(app.processIdentifier))
    }

    func focusedWindow(of appEl: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appEl, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let v = value else { return nil }
        return (v as! AXUIElement)
    }

    // MARK: 动作

    @objc func adjustAction() {
        adjustFrontWindow()
    }

    @objc func modeAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let m = ResizeMode(rawValue: raw) else { return }
        mode = m
        refreshModeCheckmarks()
    }

    @objc func languageAction(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let lang = AppLanguage(rawValue: raw) else { return }
        appLanguage = lang
        buildMenu()
    }

    @objc func toggleAutoAction() {
        autoEnabled.toggle()
        refreshAutoCheckmark()
        if autoEnabled {
            startAuto()
        } else {
            stopAuto()
        }
    }

    @objc func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func adjustFrontWindow() {
        guard AXIsProcessTrusted() else {
            NSSound.beep()
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(opts)
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              let win = focusedWindow(of: app) else {
            NSSound.beep()
            return
        }
        lastSelfAdjust[windowIDKey(win)] = Date()
        if !fitWindow(win, mode: mode) {
            NSSound.beep()
        }
    }

    // MARK: 自动调整：观察窗口创建 / 缩放

    @objc func appLaunched(_ note: Notification) {
        guard autoEnabled,
              let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        // 稍等片刻让 App 完成初始化，再挂观察者；期间已出现的窗口也补调一次
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.autoEnabled, !app.isTerminated else { return }
            self.registerObserver(for: app)
            let appEl = AXUIElementCreateApplication(app.processIdentifier)
            for w in axWindows(appEl) where isAdjustableWindow(w) {
                self.scheduleAdjust(w, delay: 0.25, force: true)
            }
        }
    }

    @objc func appTerminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        removeObserver(for: app.processIdentifier)
    }

    func startAuto() {
        for app in NSWorkspace.shared.runningApplications {
            registerObserver(for: app)
        }
    }

    func stopAuto() {
        for (_, obs) in observers {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
        }
        observers.removeAll()
        debounceItems.values.forEach { $0.cancel() }
        debounceItems.removeAll()
        lastSelfAdjust.removeAll()
    }

    func registerObserver(for app: NSRunningApplication) {
        let pid = app.processIdentifier
        guard pid != getpid(), observers[pid] == nil else { return }
        var created: AXObserver?
        guard AXObserverCreate(pid, axObserverCallback, &created) == .success, let observer = created else { return }
        let appEl = AXUIElementCreateApplication(pid)
        AXObserverAddNotification(observer, appEl, kAXWindowCreatedNotification as CFString, nil)
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        observers[pid] = observer
        // 已有窗口：挂上「缩放」通知（只监听，不主动改）
        for w in axWindows(appEl) {
            observeWindow(w, observer: observer)
        }
    }

    func removeObserver(for pid: pid_t) {
        guard let obs = observers.removeValue(forKey: pid) else { return }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
    }

    func observeWindow(_ win: AXUIElement, observer: AXObserver) {
        guard isAdjustableWindow(win) else { return }
        AXObserverAddNotification(observer, win, kAXWindowResizedNotification as CFString, nil)
    }

    func handleAXNotification(element: AXUIElement, name: String) {
        guard autoEnabled, AXIsProcessTrusted() else { return }

        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        guard pid != getpid() else { return }

        if name == kAXWindowCreatedNotification as String {
            if observers[pid] == nil,
               let app = NSRunningApplication(processIdentifier: pid) {
                registerObserver(for: app)
            }
            guard let obs = observers[pid] else { return }

            // 回调里的 element 可能是新窗口本身，也可能是 App 元素，两种都兼容
            if axString(element, kAXRoleAttribute as String) == (kAXWindowRole as String) {
                observeWindow(element, observer: obs)
                scheduleAdjust(element, delay: 0.35, force: true)
            } else {
                let win = focusedWindow(of: element) ?? axWindows(element).last
                guard let w = win else { return }
                observeWindow(w, observer: obs)
                scheduleAdjust(w, delay: 0.35, force: true)
            }
        } else if name == kAXWindowResizedNotification as String {
            let wid = windowIDKey(element)
            // 忽略我们自己刚刚设置尺寸触发的通知
            if let t = lastSelfAdjust[wid], Date().timeIntervalSince(t) < 0.8 { return }
            // 用户拖动缩放时通知会连续到达，停手 0.6s 后再校正
            scheduleAdjust(element, delay: 0.6, force: false)
        }
    }

    func scheduleAdjust(_ win: AXUIElement, delay: TimeInterval, force: Bool) {
        let wid = windowIDKey(win)
        debounceItems[wid]?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.performAutoAdjust(win, wid: wid, force: force)
        }
        debounceItems[wid] = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    func performAutoAdjust(_ win: AXUIElement, wid: CGWindowID, force: Bool) {
        debounceItems[wid] = nil
        guard autoEnabled, isAdjustableWindow(win) else { return }
        guard let size = axSize(win), size.width > 20, size.height > 20 else { return }

        let long = max(size.width, size.height)
        let short = min(size.width, size.height)
        let ratio = long / short
        // 已经是黄金比例（误差 < 1%）：无需再动，同时避免自我触发循环
        if !force && abs(ratio - phi) / phi < 0.01 { return }

        lastSelfAdjust[wid] = Date()
        fitWindow(win, mode: mode)
    }

    // MARK: 全局快捷键 ⌥⌘G

    func registerHotKey() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
            var hkID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            if hkID.signature == goldenHotKeySignature {
                DispatchQueue.main.async { gDelegate?.adjustFrontWindow() }
            }
            return noErr
        }, 1, &eventType, nil, &handlerRef)

        let hotKeyID = EventHotKeyID(signature: goldenHotKeySignature, id: 1)
        RegisterEventHotKey(UInt32(kVK_ANSI_G), UInt32(cmdKey | optionKey),
                            hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()