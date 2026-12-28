import AppKit
import IOKit

func sleepDisabled() -> Bool? {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    guard service != 0 else { return nil }
    defer { IOObjectRelease(service) }
    return IORegistryEntryCreateCFProperty(service, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
}

// The privileged guard only observes fixed, random marker names and its owner's
// PID. No file contents, paths from preferences or network commands run as root.
func guardScript(_ pid: Int32, _ token: UUID, automatic: Bool = false) -> String {
    #"""
    export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
    marker=/private/tmp/VPNNap-\#(token.uuidString)/\#(token.uuidString)
    auto=\#(automatic ? 1 : 0)
    alive() { test -f "$marker" && kill -0 \#(pid) 2>/dev/null; }
    state() { /usr/sbin/ioreg -r -n IOPMrootDomain -d1 | /usr/bin/awk '/"SleepDisabled" = / {print $3; exit}'; }
    batteryOK() {
      /usr/bin/pmset -g batt | /usr/bin/awk '
        /AC Power/ {ok=1}
        /InternalBattery/ && match($0,/[0-9]+%/) {if (substr($0,RSTART,RLENGTH-1)+0 > 15) ok=1}
        END {exit !ok}'
    }
    checkPower() { batteryOK || { echo low >&2; exit 2; }; }
    owned=0
    restore() {
      [ "$owned" = 1 ] || return 0
      for i in 1 2 3; do
        if /usr/bin/pmset -a disablesleep 0 && [ "$(state)" = No ]; then
          owned=0
          return 0
        fi
        /bin/sleep 1
      done
      return 4
    }
    alive || exit 0
    checkPower
    [ "$(state)" = No ] || exit 3
    trap 'trap - EXIT HUP INT TERM; restore || exit 4' EXIT
    trap 'exit 5' HUP INT TERM
    if [ "$auto" = 1 ]; then
      /bin/unlink "$marker.pending" || exit 8
    fi
    while alive; do
      if [ "$auto" = 0 ] || [ -f "$marker.keep" ]; then
        if [ "$owned" = 0 ]; then
          checkPower
          [ "$(state)" = No ] || exit 3
          alive || exit 0
          owned=1
          /usr/bin/pmset -a disablesleep 1 || exit 6
          [ "$(state)" = Yes ] || exit 7
        fi
        /bin/sleep 2
        checkPower
      else
        restore || exit 4
        /bin/sleep 1
      fi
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
    var running: Bool { testing ? marker != nil : process != nil }
    private(set) var automatic = false
    var ready: Bool {
        guard let marker else { return false }
        return testing || !automatic || !exists(marker.appendingPathExtension("pending"))
    }
    func request(_ keep: Bool) throws {
        guard let marker, automatic else { return }
        if testing { mock = keep; return }
        let request = marker.appendingPathExtension("keep")
        if keep && !exists(request) { try Data().write(to: request, options: .withoutOverwriting) }
        if !keep && exists(request) { try FileManager.default.removeItem(at: request) }
    }
    var changed: (() -> Void)?
    var timer: Timer?
    func start(automatic: Bool = false) throws {
        guard active == false, !running else { return }
        if testing {
            self.automatic = automatic
            marker = home.appendingPathComponent("mock")
            mock = !automatic
            return
        }
        let id = UUID()
        let dir = URL(fileURLWithPath: "/private/tmp/VPNNap-" + id.uuidString, isDirectory: true)
        try files.createDirectory(at: dir, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let url = dir.appendingPathComponent(id.uuidString)
        do { try Data().write(to: url, options: .withoutOverwriting) }
        catch { _ = rmdir(dir.path); throw error }
        marker = url
        self.automatic = automatic
        if automatic {
            do { try Data().write(to: url.appendingPathExtension("pending"), options: .withoutOverwriting) }
            catch { stop(); throw error }
        }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", authorization, guardScript(getpid(), id, automatic: automatic)]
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
        if let marker, !testing {
            _ = unlink(marker.path)
            if automatic {
                _ = unlink(marker.appendingPathExtension("keep").path)
                _ = unlink(marker.appendingPathExtension("pending").path)
            }
            _ = rmdir(marker.deletingLastPathComponent().path)
        }
        marker = nil
        automatic = false
    }
    func warn(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "VPNNap"
        alert.informativeText = message
        alert.runModal()
    }
}
