import AppKit

let files = FileManager.default
let testing = CommandLine.arguments.contains("--test")
let home = testing ? files.temporaryDirectory.appendingPathComponent(UUID().uuidString) : files.homeDirectoryForCurrentUser
let flag = home.appendingPathComponent(".clash-sleep-disconnect.disabled")
let logURL = home.appendingPathComponent(".clash-sleep-disconnect.log")
let label = "local.wangxin.VPNNap"
let login = home.appendingPathComponent("Library/LaunchAgents/\(label).plist")
@MainActor func exists(_ url: URL) -> Bool { files.fileExists(atPath: url.path) }

@MainActor final class ModeSwitch: NSButton {
    override func draw(_ dirtyRect: NSRect) {
        let on = state == .on
        let track = NSRect(x: 2, y: 3, width: 42, height: 24)
        let color = on ? NSColor.systemBlue : NSColor.systemGray
        color.setFill()
        NSBezierPath(roundedRect: track, xRadius: 12, yRadius: 12).fill()
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: on ? 22 : 4, y: 5, width: 20, height: 20)).fill()
        if isHighlighted {
            NSColor.black.withAlphaComponent(0.12).setFill()
            NSBezierPath(roundedRect: track, xRadius: 12, yRadius: 12).fill()
        }
    }
}

@MainActor final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let toggle = ModeSwitch(frame: .zero)
    let status = NSTextField(labelWithString: "")
    let hint = NSTextField(labelWithString: "")
    let awake = Awake()
    let lid = ModeSwitch(frame: .zero)
    let lidStatus = NSTextField(labelWithString: "")
    let lidHint = NSTextField(labelWithString: "")
    lazy var auto = CodexMode(awake: awake)
    let codex = ModeSwitch(frame: .zero)
    let codexStatus = NSTextField(labelWithString: "")
    let codexHint = NSTextField(labelWithString: "")
    let menu = NSMenu()
    let openLidMenu = NSMenu()
    let openLidItem = NSMenuItem(title: "开盖时任务结束后", action: nil, keyEquivalent: "")
    private var displayedIcon: StatusIcon?
    private var legends: [StatusIcon.Mark: NSImageView] = [:]
    let startup = NSMenuItem(title: "登录时启动 VPNNap", action: #selector(changeLogin), keyEquivalent: "")
    private func addControl(_ name: String, mark: StatusIcon.Mark, _ control: ModeSwitch, _ status: NSTextField,
                            _ hint: NSTextField, _ action: Selector) {
        let panel = NSView(frame: NSRect(x: 0, y: 0, width: 324, height: 62))
        let legend = NSImageView(frame: NSRect(x: 18, y: 30, width: 48, height: 24))
        legend.toolTip = mark.help
        legend.setAccessibilityElement(false)
        legends[mark] = legend
        let title = NSTextField(labelWithString: name)
        title.font = .systemFont(ofSize: 14, weight: .semibold)
        title.frame = NSRect(x: 74, y: 32, width: 118, height: 21)
        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .secondaryLabelColor
        hint.frame = NSRect(x: 16, y: 6, width: 292, height: 20)
        status.frame = NSRect(x: 192, y: 32, width: 62, height: 20)
        status.font = .systemFont(ofSize: 13, weight: .semibold)
        status.alignment = .right
        control.frame = NSRect(x: 262, y: 27, width: 46, height: 30)
        control.setButtonType(.toggle)
        control.isBordered = false
        control.title = ""
        control.setAccessibilityRole(.checkBox)
        control.setAccessibilityLabel(name)
        control.setAccessibilityHelp(mark.help)
        control.target = self
        control.action = action
        for view in [legend, title, hint, status, control] { panel.addSubview(view) }
        let row = NSMenuItem()
        row.view = panel
        menu.addItem(row)
        menu.addItem(.separator())
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        do { try auto.restoreManualPreference() }
        catch { awake.warn("上次自动模式未能恢复，请检查自动断开设置。") }
        addControl("自动断开 VPN", mark: .shield, toggle, status, hint, #selector(changeMode))
        addControl("合盖保持运行", mark: .cup, lid, lidStatus, lidHint, #selector(changeLid))
        addControl("Codex 自动模式", mark: .dot, codex, codexStatus, codexHint, #selector(changeCodex))
        for option in OpenLidAction.allCases {
            let entry = openLidMenu.addItem(withTitle: option.title, action: #selector(selectOpenLidAction(_:)), keyEquivalent: "")
            entry.target = self
            entry.tag = option.rawValue
        }
        openLidItem.submenu = openLidMenu
        menu.addItem(openLidItem)
        menu.addItem(.separator())
        awake.changed = { [weak self] in
            self?.auto.tick()
            self?.refresh()
        }
        auto.changed = { [weak self] in self?.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(willSleep),
                                                           name: NSWorkspace.willSleepNotification, object: nil)
        menu.addItem(withTitle: "查看运行日志", action: #selector(showLog), keyEquivalent: "").target = self
        startup.target = self
        menu.addItem(startup)
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 VPNNap（结束合盖保活）", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        menu.delegate = self
        item.menu = menu
        refresh()
        if testing {
            precondition(toggle.state == .on && item.button?.image != nil)
            // Check each glyph in every row. Testing the capsule as a whole
            // misses the case where only one of two active glyphs turns blue.
            func checkLegendColors(_ image: NSImage, expected: StatusIcon) {
                let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
                let scale = bitmap.pixelsWide / 48
                func blue(in columns: Range<Int>) -> Bool {
                    for x in (columns.lowerBound * scale)..<(columns.upperBound * scale) {
                        for y in 0..<bitmap.pixelsHigh {
                            let pixel = bitmap.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
                            if pixel.alphaComponent > 0.8 && pixel.blueComponent - pixel.redComponent > 0.35 {
                                return true
                            }
                        }
                    }
                    return false
                }
                precondition(blue(in: 7..<20) == expected.disconnect, "Wrong shield color")
                precondition(blue(in: 22..<26) == expected.automatic, "Wrong Codex dot color")
                precondition(blue(in: 28..<43) == expected.keepAwake, "Wrong cup color")
            }
            @discardableResult
            func checkedIcon(_ enabled: Bool, _ keeping: Bool, automatic: Bool = false) -> NSImage {
                let expected = StatusIcon(disconnect: enabled, keepAwake: keeping, automatic: automatic)
                precondition(displayedIcon == expected)
                let rows: [StatusIcon.Mark: ModeSwitch] = [.shield: toggle, .cup: lid, .dot: codex]
                for mark in StatusIcon.Mark.allCases {
                    let view = legends[mark]!
                    let control = rows[mark]!
                    precondition(view.superview === control.superview && view.image?.size == view.frame.size)
                    precondition(view.image?.accessibilityDescription == mark.help)
                    precondition(expected.isActive(mark) == (control.state == .on))
                    checkLegendColors(view.image!, expected: expected)
                }
                let button = item.button!
                let image = button.image!
                precondition(!image.isTemplate && button.title.isEmpty)
                precondition(image.size == NSSize(width: 48, height: 24))
                precondition(image.accessibilityDescription == button.toolTip)
                return image
            }
            let initial = checkedIcon(true, false)
            refresh()
            precondition(checkedIcon(true, false) === initial)
            precondition(status.stringValue == "已开启")
            toggle.performClick(nil)
            precondition(exists(flag) && toggle.state == .off && item.button?.image != nil)
            precondition(status.stringValue == "已暂停")
            let paused = checkedIcon(false, false)
            precondition(paused !== initial)
            precondition(lid.state == .off && lid.isEnabled)
            lid.performClick(nil)
            precondition(lid.state == .on && exists(flag) && lidStatus.stringValue == "已开启")
            let awakeOnly = checkedIcon(false, true)
            precondition(awakeOnly !== paused)
            toggle.performClick(nil)
            precondition(checkedIcon(true, true) !== awakeOnly)
            toggle.performClick(nil)
            lid.performClick(nil)
            precondition(lid.state == .off && exists(flag))
            toggle.performClick(nil)
            precondition(!exists(flag))
            changeLogin()
            precondition(exists(login))
            changeLogin()
            precondition(!exists(login))
            precondition(auto.openLidAction == .keep && openLidMenu.items.count == 3)
            for entry in openLidMenu.items.reversed() {
                selectOpenLidAction(entry)
                precondition(auto.openLidAction.rawValue == entry.tag && entry.state == .on)
                precondition(openLidMenu.items.filter { $0.state == .on }.count == 1)
            }
            codex.performClick(nil)
            precondition(auto.enabled && codex.state == .on && exists(flag))
            precondition(!toggle.isEnabled && !lid.isEnabled && codexStatus.stringValue == "待命")
            checkedIcon(false, false, automatic: true)
            auto.advance(busy: true, closed: false, time: 0)
            auto.advance(busy: true, closed: true, time: 1)
            refresh()
            checkedIcon(false, true, automatic: true)
            precondition(lid.state == .on && codexStatus.stringValue == "工作中")
            auto.advance(busy: false, closed: true, time: 2)
            auto.advance(busy: false, closed: true, time: 62)
            refresh()
            checkedIcon(true, true, automatic: true)
            precondition(auto.phase == .disconnecting && awake.active == true)
            auto.advance(busy: false, closed: true, time: 63, result: true)
            precondition(awake.active == false)
            auto.advance(busy: false, closed: true, time: 64)
            precondition(auto.phase == .idle)
            codex.performClick(nil)
            precondition(!auto.enabled && !exists(flag) && toggle.isEnabled && lid.isEnabled)
            checkedIcon(true, false)
            toggle.performClick(nil)
            codex.performClick(nil)
            codex.performClick(nil)
            precondition(exists(flag) && toggle.state == .off)
            testCodexPolicy()
            try! files.removeItem(at: home)
            Task {
                await AutoDisconnect.selfTest()
                print("VPNNap tests passed (controls, Codex cycles, simulated Clash)")
                exit(0)
            }
        }
    }
    func menuNeedsUpdate(_ menu: NSMenu) { refresh() }
    func refresh() {
        let enabled = !exists(flag)
        let managed = auto.enabled
        let actual = awake.active
        let keeping = actual == true
        let icon = StatusIcon(disconnect: managed ? auto.phase == .disconnecting : enabled, keepAwake: keeping, automatic: managed)
        for entry in openLidMenu.items {
            entry.state = entry.tag == auto.openLidAction.rawValue ? .on : .off
        }
        toggle.isEnabled = !managed
        toggle.state = icon.disconnect ? .on : .off
        toggle.needsDisplay = true
        status.stringValue = enabled ? "已开启" : "已暂停"
        status.textColor = enabled ? .systemBlue : .secondaryLabelColor
        hint.stringValue = enabled ? "睡眠时断开，唤醒 5 秒后再次尝试" : "睡眠和唤醒时都不会自动断开 VPN"
        startup.state = exists(login) ? .on : .off
        let busy = awake.running
        let stopping = busy && awake.marker == nil && !testing
        lid.isEnabled = busy ? !stopping : actual == false
        lid.state = keeping ? .on : .off
        lid.needsDisplay = true
        lidStatus.textColor = keeping ? .systemBlue : .secondaryLabelColor
        lidStatus.stringValue = stopping ? "恢复中" : busy ? (keeping ? "已开启" : "等待授权") : actual == nil ? "未知" : keeping ? "外部开启" : "已关闭"
        lidHint.stringValue = stopping ? "正在恢复系统睡眠设置" : busy && !keeping ? "请先完成授权，确认已开启后再合盖" : !busy && keeping ? "由其他系统设置控制，请在原处关闭" : actual == nil ? "无法读取系统睡眠设置" : keeping ? "勿放入包内 · 电池 ≤ 15% 时自动关闭" : "临时禁止系统睡眠，开启需管理员授权"
        codex.isEnabled = managed || (!busy && actual == false)
        codex.state = managed ? .on : .off
        codex.needsDisplay = true
        (codexStatus.stringValue, codexHint.stringValue) = auto.display
        codexStatus.textColor = managed ? .systemBlue : .secondaryLabelColor
        if managed {
            lid.isEnabled = false
            status.stringValue = "自动管理"
            status.textColor = .secondaryLabelColor
            hint.stringValue = "合盖断开 VPN 并休眠 · 开盖" + auto.openLidAction.title
            lidStatus.stringValue = keeping ? "已开启" : "自动管理"
            lidHint.stringValue = keeping ? "勿放入包内 · 电池 ≤ 15% 时自动关闭" : "检测到 Codex 任务后自动保持运行"
        } else if !codex.isEnabled {
            codexHint.stringValue = "请先关闭现有的合盖保活"
        }
        for control in [toggle, lid, codex] { control.alphaValue = control.isEnabled ? 1 : 0.5 }
        var description = "VPNNap · 自动断开 VPN " + (enabled ? "已开启" : "已关闭")
        if managed { description = "VPNNap · Codex 自动模式 · " + codexStatus.stringValue }
        if keeping { description += " · 已禁止睡眠" }
        if icon != displayedIcon, let button = item.button {
            button.image = icon.image(description: description)
            for (mark, legend) in legends {
                legend.image = icon.image(description: mark.help, highlighting: mark)
            }
            displayedIcon = icon
        }
        item.button?.toolTip = description
        item.button?.setAccessibilityLabel(description)
    }
    func update(_ body: () throws -> Void) {
        do { try body() } catch {
            if testing { fatalError(error.localizedDescription) }
            menu.cancelTracking()
            let alert = NSAlert(error: error)
            alert.runModal()
        }
        refresh()
    }
    @objc func willSleep(_ notification: Notification) { auto.willSleep() }
    func applicationWillTerminate(_ notification: Notification) {
        auto.stop()
        awake.stop()
    }
    @objc func selectOpenLidAction(_ sender: NSMenuItem) {
        guard let option = OpenLidAction(rawValue: sender.tag) else { return }
        auto.openLidAction = option
        auto.tick()
        refresh()
    }
    @objc func changeCodex() {
        if auto.enabled { auto.stop(); refresh(); return }
        guard !awake.running, awake.active == false else { refresh(); return }
        if !testing {
            menu.cancelTracking()
            guard CodexSignal.closed() != nil else {
                refresh()
                awake.warn("无法读取合盖状态，不能开启自动模式。")
                return
            }
            let alert = NSAlert()
            alert.messageText = "开启 Codex 自动模式？"
            alert.informativeText = """
            请先在 Codex 设置中开启「运行时防止睡眠」。检测到任务后将保持运行，确认显示「工作中」再合盖。

            连续空闲 60 秒后，合盖时会尝试关闭 Clash Verge 的系统代理与 TUN，然后请求睡眠。开盖时的设置为「\(auto.openLidAction.title)」。等待输入也可能算空闲。

            授权在本次模式内有效。关闭模式或退出将恢复手动设置。请保持通风，勿放入包内。
            """
            alert.addButton(withTitle: "继续授权")
            alert.addButton(withTitle: "取消")
            guard alert.runModal() == .alertFirstButtonReturn else { refresh(); return }
        }
        update { try auto.start() }
    }
    @objc func changeLid() {
        guard !auto.enabled else { return }
        if awake.running { awake.stop(); refresh(); return }
        if !testing {
            menu.cancelTracking()
            let alert = NSAlert()
            alert.messageText = "开启合盖保持运行？"
            alert.informativeText = "这会暂时禁止整台 Mac 睡眠，合盖后仍耗电、发热。请放在通风桌面，勿放进包里。建议接电并先锁屏。\n\n关闭开关、退出 VPNNap 或使用电池且电量降至 15% 时恢复。不会更改 VPN 设置。"
            alert.addButton(withTitle: "继续授权")
            alert.addButton(withTitle: "取消")
            guard alert.runModal() == .alertFirstButtonReturn else { refresh(); return }
        }
        update { try awake.start() }
    }
    @objc func changeMode() {
        guard !auto.enabled else { return }
        update {
            if toggle.state == .off { try Data().write(to: flag, options: .atomic) }
            else if exists(flag) { try files.removeItem(at: flag) }
        }
    }
    @objc func changeLogin() {
        update {
            if exists(login) { try files.removeItem(at: login) }
            else {
                let settings: [String:Any] = ["Label":label, "ProgramArguments":["/usr/bin/open","-g",Bundle.main.bundlePath], "RunAtLoad":true, "LimitLoadToSessionType":"Aqua"]
                try files.createDirectory(at: login.deletingLastPathComponent(), withIntermediateDirectories: true)
                try PropertyListSerialization.data(fromPropertyList: settings, format: .xml, options: 0).write(to: login, options: .atomic)
            }
        }
    }
    @objc func showLog() {
        update {
            if !exists(logURL) { try Data().write(to: logURL, options: .withoutOverwriting) }
            if !NSWorkspace.shared.open(logURL) { NSWorkspace.shared.activateFileViewerSelecting([logURL]) }
        }
    }
}
if CommandLine.arguments.contains("--status") {
    print("Codex working:", CodexSignal.busy() as Any, "lid closed:", CodexSignal.closed() as Any,
          "sleep disabled:", sleepDisabled() as Any)
    Task {
        print(await AutoDisconnect.probe())
        exit(0)
    }
    dispatchMain()
}
let probeAuto = CommandLine.arguments.contains("--probe-auto")
if CommandLine.arguments.contains("--probe") || probeAuto {
    print("SleepDisabled:", sleepDisabled() as Any)
    print(guardScript(getpid(), UUID(), automatic: probeAuto))
    exit(0)
}
if testing { try files.createDirectory(at: home, withIntermediateDirectories: true) }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
app.delegate = controller
app.run()
