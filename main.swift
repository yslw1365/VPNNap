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
    let toggle = ModeSwitch(frame: NSRect(x: 218, y: 31, width: 46, height: 30))
    let status = NSTextField(labelWithString: "")
    let hint = NSTextField(labelWithString: "")
    let awake = Awake()
    let lid = ModeSwitch(frame: NSRect(x: 218, y: 31, width: 46, height: 30))
    let lidStatus = NSTextField(labelWithString: "")
    let lidHint = NSTextField(labelWithString: "")
    let menu = NSMenu()
    private var displayedIcon: StatusIcon?
    let startup = NSMenuItem(title: "登录时启动 VPNNap", action: #selector(changeLogin), keyEquivalent: "")
    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = NSView(frame: NSRect(x:0,y:0,width:280,height:68))
        let title = NSTextField(labelWithString: "自动断开 VPN")
        title.font = .systemFont(ofSize: 14, weight: .semibold)
        title.frame = NSRect(x:16,y:36,width:137,height:21)
        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .secondaryLabelColor
        hint.frame = NSRect(x:16,y:9,width:252,height:20)
        status.frame = NSRect(x:155,y:36,width:56,height:20)
        status.font = .systemFont(ofSize: 13, weight: .semibold)
        status.alignment = .right
        toggle.setButtonType(.toggle)
        toggle.isBordered = false
        toggle.title = ""
        toggle.setAccessibilityRole(.checkBox)
        toggle.setAccessibilityLabel("睡眠和唤醒时自动断开 VPN")
        toggle.target = self
        toggle.action = #selector(changeMode)
        for view in [title,hint,status,toggle] { panel.addSubview(view) }
        let header = NSMenuItem()
        header.isEnabled = true
        header.view = panel
        menu.addItem(header)
        menu.addItem(.separator())
        let second = NSView(frame: panel.frame)
        let lidTitle = NSTextField(labelWithString: "合盖保持运行")
        lidTitle.frame = title.frame
        lidTitle.font = title.font
        lidStatus.frame = NSRect(x:140,y:36,width:71,height:20)
        lidStatus.alignment = .right
        lidStatus.font = status.font
        lidHint.frame = hint.frame
        lidHint.font = hint.font
        lidHint.textColor = .secondaryLabelColor
        lid.setButtonType(.toggle)
        lid.isBordered = false
        lid.title = ""
        lid.setAccessibilityRole(.checkBox)
        lid.setAccessibilityLabel(lidTitle.stringValue)
        lid.target = self
        lid.action = #selector(changeLid)
        for view in [lidTitle,lidStatus,lidHint,lid] { second.addSubview(view) }
        let row = NSMenuItem()
        row.view = second
        menu.addItem(row)
        awake.changed = { [weak self] in self?.refresh() }
        menu.addItem(.separator())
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
            func checkedIcon(_ enabled: Bool, _ keeping: Bool) -> NSImage {
                precondition(displayedIcon == StatusIcon(disconnect: enabled, keepAwake: keeping))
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
            try! files.removeItem(at: home)
            print("VPNNap tests passed")
            exit(0)
        }
    }
    func menuNeedsUpdate(_ menu: NSMenu) { refresh() }
    func refresh() {
        let enabled = !exists(flag)
        toggle.state = enabled ? .on : .off
        toggle.needsDisplay = true
        status.stringValue = enabled ? "已开启" : "已暂停"
        status.textColor = enabled ? .systemBlue : .secondaryLabelColor
        hint.stringValue = enabled ? "睡眠时断开，唤醒 5 秒后再次尝试" : "睡眠和唤醒时都不会自动断开 VPN"
        startup.state = exists(login) ? .on : .off
        let actual = awake.active
        let keeping = actual == true
        let busy = awake.running
        let stopping = busy && awake.marker == nil && !testing
        lid.isEnabled = busy ? !stopping : actual == false
        lid.state = keeping ? .on : .off
        lid.needsDisplay = true
        lidStatus.textColor = keeping ? .systemBlue : .secondaryLabelColor
        lidStatus.stringValue = stopping ? "恢复中" : busy ? (keeping ? "已开启" : "等待授权") : actual == nil ? "未知" : keeping ? "外部开启" : "已关闭"
        lidHint.stringValue = stopping ? "正在恢复系统睡眠设置" : busy && !keeping ? "请先完成授权，确认已开启后再合盖" : !busy && keeping ? "由其他系统设置控制，请在原处关闭" : actual == nil ? "无法读取系统睡眠设置" : keeping ? "勿放入包内 · 电池 ≤ 15% 时自动关闭" : "临时禁止系统睡眠，开启需管理员授权"
        var description = "VPNNap · 自动断开 VPN " + (enabled ? "已开启" : "已关闭")
        if keeping { description += " · 已禁止睡眠" }
        let icon = StatusIcon(disconnect: enabled, keepAwake: keeping)
        if icon != displayedIcon, let button = item.button {
            button.image = icon.image(description: description)
            button.toolTip = description
            displayedIcon = icon
        }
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
    func applicationWillTerminate(_ notification: Notification) { awake.stop() }
    @objc func changeLid() {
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
if CommandLine.arguments.contains("--probe") {
    print("SleepDisabled:", sleepDisabled() as Any)
    print(guardScript(getpid(), UUID()))
    exit(0)
}
if testing { try files.createDirectory(at: home, withIntermediateDirectories: true) }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
app.delegate = controller
app.run()
