import AppKit
import IOKit

func sleepDisabled() -> Bool? {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    guard service != 0 else { return nil }
    defer { IOObjectRelease(service) }
    return IORegistryEntryCreateCFProperty(service, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
}

// Only a numeric PID and a generated UUID enter the privileged command.
// The marker is checked for existence, never read or written by root.
func guardScript(_ pid: Int32, _ token: UUID) -> String {
    #"""
    export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
    marker=/private/tmp/VPNNap-\#(token.uuidString)
    alive() { test -f "$marker" && kill -0 \#(pid) 2>/dev/null; }
    state() { /usr/sbin/ioreg -r -n IOPMrootDomain -d1 | /usr/bin/awk '/"SleepDisabled" = / {print $3; exit}'; }
    batteryOK() {
      /usr/bin/pmset -g batt | /usr/bin/awk '
        /AC Power/ {ok=1}
        /InternalBattery/ && match($0,/[0-9]+%/) {if (substr($0,RSTART,RLENGTH-1)+0 > 15) ok=1}
        END {exit !ok}'
    }
    alive || exit 0
    batteryOK || { echo low >&2; exit 2; }
    [ "$(state)" = No ] || exit 3
    restore() {
      trap - EXIT HUP INT TERM
      for i in 1 2 3; do
        /usr/bin/pmset -a disablesleep 0 && [ "$(state)" = No ] && return
        /bin/sleep 1
      done
      exit 4
    }
    trap restore EXIT
    trap 'exit 5' HUP INT TERM
    /usr/bin/pmset -a disablesleep 1 || exit 6
    [ "$(state)" = Yes ] || exit 7
    while alive; do
      /bin/sleep 2
      batteryOK || { echo low >&2; exit 2; }
    done
    """#
}

let authorization = """
on run argv
    with timeout of 604800 seconds
        do shell script (item 1 of argv) with administrator privileges
    end timeout
end run
"""

@MainActor final class Awake {
    var marker: URL?
    var process: Process?
    var mock = false
    var active: Bool? { testing ? mock : sleepDisabled() }
    var running: Bool { testing ? mock : process != nil }
    var changed: (() -> Void)?
    var timer: Timer?
    func start() throws {
        guard active == false, !running else { return }
        if testing { mock = true; return }
        let id = UUID()
        let url = URL(fileURLWithPath: "/private/tmp/VPNNap-" + id.uuidString)
        try Data().write(to: url, options: .withoutOverwriting)
        marker = url
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", authorization, guardScript(getpid(), id)]
        let errors = Pipe()
        task.standardError = errors
        task.terminationHandler = { p in
            let reason = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            Task { @MainActor in
                self.timer?.invalidate()
                self.process = nil
                self.stop()
                self.changed?()
                if self.active == true {
                    self.warn("系统仍禁止睡眠，请检查其他保活工具。若需恢复，请在终端执行 sudo pmset -a disablesleep 0。")
                } else if reason.contains("low (2)") || reason.contains("error: low") {
                    self.warn("电池电量不足或无法读取。请接通电源后再开启。")
                } else if p.terminationStatus != 0 && !reason.contains("(-128)") {
                    self.warn("合盖保持运行已停止或未能开启，请检查管理员授权和系统电源状态。")
                }
            }
        }
        do { try task.run() } catch { stop(); throw error }
        process = task
        timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.changed?() }
        }
        RunLoop.main.add(timer!, forMode: .common)
    }
    func stop() {
        mock = false
        if let marker { try? FileManager.default.removeItem(at: marker) }
        marker = nil
    }
    func warn(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "VPNNap"
        alert.informativeText = message
        alert.runModal()
    }
}
