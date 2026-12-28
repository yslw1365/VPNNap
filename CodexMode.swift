import AppKit
import IOKit.pwr_mgt

enum CodexSignal {
    // The Codex desktop app can appear as "ChatGPT" in pmset. Match its bundle
    // and PID, not the display name or the assertions of unrelated Electron apps.
    static func isBusy(owners: Set<Int32>, assertions: [NSNumber: [[String: Any]]]) -> Bool {
        for (pid, entries) in assertions where owners.contains(pid.int32Value) {
            for row in entries {
                guard let type = row["AssertType"] as? String,
                      type == "NoIdleSleepAssertion" || type == "PreventUserIdleSystemSleep",
                      row["AssertName"] as? String == "Electron",
                      let level = row["AssertLevel"] as? NSNumber, level.intValue > 0 else { continue }
                return true
            }
        }
        return false
    }

    @MainActor static func busy() -> Bool? {
        var raw: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&raw) == kIOReturnSuccess,
              let entries = raw?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return nil }
        let clients = NSRunningApplication.runningApplications(withBundleIdentifier: "com.openai.codex")
        return isBusy(owners: Set(clients.map(\.processIdentifier)), assertions: entries)
    }

    static func closed() -> Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Bool
    }
}

enum OpenLidAction: Int, CaseIterable {
    case keep = 0, disconnect, disconnectAndSleep
    var title: String {
        switch self {
        case .keep: return "保留 VPN"
        case .disconnect: return "仅断开 VPN"
        case .disconnectAndSleep: return "断开 VPN 并休眠"
        }
    }
    func disconnectAllowed(closed: Bool?) -> Bool {
        closed == true || (closed == false && self != .keep)
    }
    func sleepAllowed(closed: Bool?) -> Bool {
        closed == true || (closed == false && self == .disconnectAndSleep)
    }
}

/// One cycle starts only after observing work. No work at launch means no
/// disconnect or sleep. A failed sensor reading is never evidence of completion.
struct CodexCycle {
    enum Phase: Equatable {
        case idle, starting(TimeInterval), active, grace(TimeInterval)
        case disconnecting, restoring(deadline: TimeInterval, sleep: Bool)
    }
    enum Action: Equatable { case none, hold, release, disconnect, sleep, stop }
    private(set) var phase = Phase.idle
    private(set) var unreadableSince: TimeInterval?
    static let grace: TimeInterval = 60

    mutating func step(now: TimeInterval, busy: Bool?, closed: Bool?, held: Bool?,
                       finishedDisconnect: Bool = false, open: OpenLidAction = .keep) -> Action {
        guard let busy, let closed, let held else {
            if unreadableSince == nil { unreadableSince = now }
            switch phase {
            case .grace, .disconnecting: phase = .active
            case .restoring: phase = .idle
            default: break
            }
            return now - (unreadableSince ?? now) >= 30 ? .stop : .none
        }
        unreadableSince = nil
        switch phase {
        case .idle:
            guard !held else { return .stop }
            guard busy else { return .none }
            phase = .starting(now + 10)
            return .hold
        case .starting(let limit):
            guard held else { return now >= limit ? .stop : .none }
            phase = busy ? .active : .grace(now + Self.grace)
        case .active, .grace, .disconnecting:
            guard held else { return .stop }
            if busy {
                phase = .active
            } else if case .active = phase {
                phase = .grace(now + Self.grace)
            } else if case .grace(let until) = phase, now < until {
                return .none
            } else if !open.disconnectAllowed(closed: closed) {
                phase = .restoring(deadline: now + 8, sleep: false)
                return .release
            } else if case .disconnecting = phase {
                guard finishedDisconnect else { return .none }
                phase = .restoring(deadline: now + 8, sleep: open.sleepAllowed(closed: closed))
                return .release
            } else {
                phase = .disconnecting
                return .disconnect
            }
        case .restoring(let deadline, let shouldSleep):
            if busy {
                phase = .starting(now + 10)
                return .hold
            }
            if !open.sleepAllowed(closed: closed) { phase = .restoring(deadline: deadline, sleep: false) }
            guard !held else { return now >= deadline ? .stop : .none }
            phase = .idle
            if shouldSleep, open.sleepAllowed(closed: closed), now <= deadline { return .sleep }
        }
        return .none
    }
}

@MainActor final class CodexMode {
    private let awake: Awake
    private var activity: NSObjectProtocol?
    private var cycle = CodexCycle()
    private var disconnect: Task<Void, Never>?
    private var lastResult = ""
    private(set) var enabled = false
    var changed: (() -> Void)?
    var phase: CodexCycle.Phase { cycle.phase }
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private static let openLidKey = "codexOpenLidAction"
    var openLidAction: OpenLidAction {
        didSet {
            if !testing { UserDefaults.standard.set(openLidAction.rawValue, forKey: Self.openLidKey) }
        }
    }

    init(awake: Awake) {
        self.awake = awake
        openLidAction = testing ? .keep : OpenLidAction(rawValue: UserDefaults.standard.integer(forKey: Self.openLidKey)) ?? .keep
    }

    // Both legacy SleepWatcher hooks honor this flag. Never remove a preexisting
    // manual pause. Recover our own pause if the previous process was interrupted.
    private let autoPause = Data("VPNNap: Codex automatic mode\n".utf8)
    func restoreManualPreference() throws {
        guard exists(flag), (try? Data(contentsOf: flag)) == autoPause else { return }
        try files.removeItem(at: flag)
    }

    func start() throws {
        guard !enabled, !awake.running, awake.active == false else { return }
        if !exists(flag) { try autoPause.write(to: flag, options: .withoutOverwriting) }
        do {
            try awake.start(automatic: true)
            guard awake.automatic else { try restoreManualPreference(); return }
            enabled = true
            if !testing {
                // Keep the monitor responsive without holding the Mac awake while idle.
                activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep,
                                                               reason: "Monitor Codex work and lid changes")
            }
            lastResult = ""
        } catch {
            try restoreManualPreference()
            throw error
        }
    }

    func stop() {
        guard enabled else { return }
        enabled = false
        if let activity { ProcessInfo.processInfo.endActivity(activity); self.activity = nil }
        disconnect?.cancel()
        disconnect = nil
        cycle = CodexCycle()
        if awake.automatic { awake.stop() }
        do { try restoreManualPreference() }
        catch { record("未能恢复自动断开设置，请手动检查") }
    }

    func willSleep() {
        // Re-enabling normal sleep may already put a closed MacBook to sleep.
        // Never carry a second sleep request across the subsequent wake.
        if case .restoring = phase { cycle = CodexCycle() }
    }

    func tick() {
        guard enabled else { return }
        guard awake.automatic, awake.running else { stop(); return }
        guard awake.ready, !testing else { return }
        advance(busy: CodexSignal.busy(), closed: CodexSignal.closed(), time: now)
    }

    func advance(busy: Bool?, closed: Bool?, time: TimeInterval, result: Bool? = nil) {
        guard enabled, awake.automatic, awake.ready else { return }
        let action = cycle.step(now: time, busy: busy, closed: closed, held: awake.active,
                                finishedDisconnect: result != nil, open: openLidAction)
        if phase != .disconnecting {
            disconnect?.cancel()
            disconnect = nil
        }
        do {
            switch action {
            case .none: break
            case .hold:
                lastResult = ""
                try awake.request(true)
                record("Codex 工作中，申请保持运行")
            case .release:
                if let result {
                    lastResult = result ? "上次已断开 VPN" : "上次断开未确认，请检查日志"
                    record(result ? "已验证代理与 TUN 关闭，结束保活" : "代理或 TUN 关闭未确认，结束保活")
                } else {
                    record("盖子已打开，恢复正常睡眠策略，保留 VPN")
                }
                try awake.request(false)
            case .disconnect:
                guard !testing else { return }
                record("Codex 持续空闲，开始断开 VPN")
                disconnect = Task { [weak self] in
                    let ok = await AutoDisconnect.run { [weak self] in
                        // Re-read immediately before EACH write. A job can resume
                        // or the lid can open between two network commands.
                        guard let self else { return false }
                        return self.enabled && self.phase == .disconnecting && self.awake.active == true &&
                            self.openLidAction.disconnectAllowed(closed: CodexSignal.closed()) && CodexSignal.busy() == false
                    }
                    guard !Task.isCancelled, let self, self.phase == .disconnecting else { return }
                    self.advance(busy: CodexSignal.busy(), closed: CodexSignal.closed(), time: self.now, result: ok)
                    self.changed?()
                }
            case .sleep:
                guard !testing, CodexSignal.busy() == false, openLidAction.sleepAllowed(closed: CodexSignal.closed()),
                      awake.active == false else { return }
                let connection = IOPMFindPowerManagement(0)
                guard connection != 0 else { record("系统睡眠请求不可用"); return }
                defer { IOServiceClose(connection) }
                if IOPMSleepSystem(connection) != kIOReturnSuccess { record("系统未接受睡眠请求") }
            case .stop:
                record("电源或任务状态异常，停止自动模式")
                stop()
            }
        } catch {
            record("电源控制失败，停止自动模式")
            stop()
        }
    }

    var display: (String, String) {
        if !enabled { return ("已关闭", "工作时保持运行，合盖空闲 60 秒后断开并休眠") }
        if !awake.ready { return ("等待授权", "完成授权后再合盖") }
        if cycle.unreadableSince != nil { return ("检测中", "暂时无法读取状态，暂停自动断开") }
        switch phase {
        case .idle: return ("待命", lastResult.isEmpty ? "等待 Codex 运行任务时的防睡眠信号" : lastResult)
        case .starting: return ("启动中", "正在禁止睡眠，请稍后再合盖")
        case .active: return ("工作中", "正在保持运行，勿放入包内")
        case .grace(let until):
            let seconds = Int(min(CodexCycle.grace, max(0, ceil(until - now))))
            let plan = CodexSignal.closed() == true ? "断开 VPN 并休眠" : openLidAction.title
            return ("空闲 \(seconds)s", "即将" + plan + "，新任务会取消倒计时")
        case .disconnecting: return ("断开中", "正在关闭 Clash 代理与 TUN")
        case .restoring: return ("恢复中", "正在恢复系统睡眠设置")
        }
    }

    private func record(_ text: String) {
        if testing { return }
        let line = Data("\(ISO8601DateFormatter().string(from: Date())) [Codex] \(text)\n".utf8)
        if !exists(logURL) { try? line.write(to: logURL, options: .withoutOverwriting); return }
        guard let file = try? FileHandle(forWritingTo: logURL) else { return }
        defer { try? file.close() }
        do { try file.seekToEnd(); try file.write(contentsOf: line) } catch {}
    }
}

func testCodexPolicy() {
    let signal: [String: Any] = ["AssertType": "NoIdleSleepAssertion", "AssertName": "Electron", "AssertLevel": 255]
    let other = ["AssertName":"Another app", "AssertType":"NoIdleSleepAssertion", "AssertLevel":255] as [String:Any]
    let disabled = ["AssertName":"Electron", "AssertType":"NoIdleSleepAssertion", "AssertLevel":0] as [String:Any]
    precondition(CodexSignal.isBusy(owners: [3, 4], assertions: [4:[other, signal]]))
    precondition(!CodexSignal.isBusy(owners: [3], assertions: [3:[other, disabled], 4:[signal]]))
    var c = CodexCycle()
    func check(_ time: Double, _ busy: Bool?, _ closed: Bool?, _ held: Bool?, _ expected: CodexCycle.Action,
               finished: Bool = false) {
        let action = c.step(now: time, busy: busy, closed: closed, held: held, finishedDisconnect: finished)
        precondition(action == expected, "Unexpected action at \(time): \(action)")
    }
    check(0, false, true, false, .none)
    check(1, true, false, false, .hold)
    check(2, true, false, true, .none)
    check(3, false, true, true, .none)
    check(62, false, true, true, .none)
    check(63, true, true, true, .none)
    check(64, false, true, true, .none)
    check(124, false, true, true, .disconnect)
    check(125, true, true, true, .none, finished: true)
    precondition(c.phase == .active)
    check(126, false, true, true, .none)
    check(186, false, false, true, .release)
    check(187, false, true, false, .none)
    check(188, true, true, false, .hold)
    check(189, true, true, true, .none)
    check(190, false, true, true, .none)
    check(250, nil, true, true, .none)
    check(251, false, true, true, .none)
    check(310, false, true, true, .none)
    check(311, false, true, true, .disconnect)
    check(312, false, true, true, .release, finished: true)
    check(313, false, true, true, .none)
    check(314, false, true, false, .sleep)
    check(315, false, true, false, .none)
    check(316, true, true, false, .hold)
    check(317, true, true, true, .none)
    check(318, false, true, true, .none)
    check(378, false, true, true, .disconnect)
    check(379, false, true, true, .release, finished: true)
    check(380, false, false, false, .none)
    check(381, true, true, false, .hold)
    check(391, true, true, false, .stop)
    c = CodexCycle()
    check(400, false, false, true, .stop)
    check(401, true, nil, false, .none)
    check(431, true, nil, false, .stop)
    c = CodexCycle()
    check(500, true, false, false, .hold)
    check(501, true, true, true, .none)
    check(502, false, true, true, .none)
    check(562, false, true, true, .disconnect)
    check(563, false, false, true, .release)
    check(571, false, true, true, .stop)
    c = CodexCycle()
    check(600, true, false, false, .hold)
    check(601, true, true, true, .none)
    check(602, false, true, true, .none)
    check(662, false, true, true, .disconnect)
    check(663, false, true, true, .release, finished: true)
    check(664, true, true, true, .hold)
    for open in OpenLidAction.allCases {
        precondition(!open.disconnectAllowed(closed: nil) && !open.sleepAllowed(closed: nil))
        for closed in [true, false] {
            var state = CodexCycle()
            func observe(_ t: Double, done: Bool = false, held: Bool = true) -> CodexCycle.Action {
                state.step(now: t, busy: t < 2, closed: closed, held: held, finishedDisconnect: done, open: open)
            }
            precondition(observe(0, held: false) == .hold)
            precondition(observe(1) == .none)
            precondition(observe(2) == .none)
            precondition(observe(61) == .none)
            let shouldDisconnect = closed || open != .keep
            precondition(observe(62) == (shouldDisconnect ? .disconnect : .release))
            if shouldDisconnect { precondition(observe(63, done: true) == .release) }
            let shouldSleep = closed || open == .disconnectAndSleep
            precondition(observe(64, held: false) == (shouldSleep ? .sleep : .none))
            precondition(observe(65, held: false) == .none)
        }
    }
}
