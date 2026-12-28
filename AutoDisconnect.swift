import Foundation
import Darwin

/// Automatic mode runs as the login user. Never synthesize hotkeys, edit Clash's
/// configuration files, log responses, or fall back to a TCP controller.
enum AutoDisconnect {
    private struct Failure: Error {}
    private static let slots = ["webproxy", "securewebproxy", "socksfirewallproxy"]

    private struct Core: Decodable {
        struct Tun: Decodable { let enable: Bool }
        let tun: Tun
        let mixedPort, port, socksPort: Int?
        enum CodingKeys: String, CodingKey {
            case tun, port, mixedPort = "mixed-port", socksPort = "socks-port"
        }
        var ports: [Int] { [mixedPort ?? 0, port ?? 0, socksPort ?? 0] }
    }

    private enum Proxy: String { case off, clash, other }
    private struct State {
        let core: Core
        let proxies: [Proxy]
        var clear: Bool { !core.tun.enable && proxies.allSatisfy { $0 == .off } }
    }

    private typealias Permission = @MainActor @Sendable () -> Bool

    static func run(whileAllowed: @escaping @MainActor @Sendable () -> Bool) async -> Bool {
        (try? await live(apply: true, whileAllowed: whileAllowed).clear) == true
    }

    static func probe() async -> String {
        guard let state = try? await live(apply: false) else { return "Clash or Wi-Fi proxy state unavailable" }
        let values = state.proxies.map(\.rawValue).joined(separator: "/")
        return "TUN=\(state.core.tun.enable) Wi-Fi HTTP/HTTPS/SOCKS=\(values)"
    }

    private static func identity(_ path: String) -> ino_t? {
        var info = stat()
        guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFSOCK,
              info.st_uid == getuid() else { return nil }
        return info.st_ino
    }

    private typealias Command = (String, [String]) async throws -> Data

    private static func live(apply: Bool, whileAllowed: @escaping Permission = { false }) async throws -> State {
        let sockets = [
            "/var/run/clash-verge-service/users/\(getuid())/verge-mihomo.sock",
            FileManager.default.temporaryDirectory.appendingPathComponent("verge-mihomo.sock").path,
            "/tmp/verge/verge-mihomo.sock"
        ]
        guard getuid() != 0, let path = sockets.first(where: { identity($0) != nil }),
              let inode = identity(path) else { throw Failure() }
        let end = ContinuousClock.now + .seconds(9)
        return try await perform(apply: apply, socket: path, whileAllowed: whileAllowed) { executable, args in
            guard identity(path) == inode else { throw Failure() }
            return try await launch(executable, args, until: min(end, .now + .seconds(2)))
        }
    }

    private static func perform(apply: Bool, socket: String, whileAllowed: Permission, command: Command) async throws -> State {
        func request(disable: Bool = false) async throws -> Data {
            var args = ["-q", "--silent", "--fail", "--noproxy", "*", "--unix-socket", socket,
                        "--max-time", "1.5", "--write-out", "\n%{http_code}"]
            if disable {
                guard await whileAllowed() else { throw CancellationError() }
                args += ["-X", "PATCH", "-H", "Content-Type: application/json", "--data", #"{"tun":{"enable":false}}"#]
            }
            try Task.checkCancellation()
            let data = try await command("/usr/bin/curl", args + ["http://localhost/configs"])
            guard let split = data.lastIndex(of: 10),
                  let status = Int(String(decoding: data.suffix(from: split + 1), as: UTF8.self)),
                  (200..<300).contains(status) else { throw Failure() }
            return data.prefix(upTo: split)
        }
        func core() async throws -> Core {
            let result = try JSONDecoder().decode(Core.self, from: await request())
            guard result.ports.allSatisfy({ (0...65535).contains($0) }) else { throw Failure() }
            return result
        }
        func proxy(_ slot: String, _ current: Core) async throws -> Proxy {
            try Task.checkCancellation()
            let data = try await command("/usr/sbin/networksetup", ["-get" + slot, "Wi-Fi"])
            var fields = [String: String]()
            for line in String(decoding: data, as: UTF8.self).split(separator: "\n") {
                guard let colon = line.firstIndex(of: ":") else { continue }
                fields[String(line[..<colon])] = line[colon...].dropFirst().trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if fields["Enabled"] == "No" { return .off }
            guard fields["Enabled"] == "Yes", let host = fields["Server"]?.lowercased(),
                  let port = Int(fields["Port"] ?? ""), port > 0 else { throw Failure() }
            let protocolPort = slot == "socksfirewallproxy" ? current.socksPort : current.port
            let local = ["127.0.0.1", "::1", "[::1]", "localhost"].contains(host)
            return local && (port == current.mixedPort || port == protocolPort) ? .clash : .other
        }
        func readState() async throws -> State {
            let current = try await core()
            var proxies = [Proxy]()
            for slot in slots { proxies.append(try await proxy(slot, current)) }
            return State(core: current, proxies: proxies)
        }

        let before = try await readState()
        try Task.checkCancellation()
        guard apply, !before.clear, !before.proxies.contains(.other) else { return before }
        if before.core.tun.enable {
            _ = try await request(disable: true)
            let updated = try await core()
            guard !updated.tun.enable, updated.ports == before.core.ports else { throw Failure() }
        }
        for (slot, status) in zip(slots, before.proxies) where status == .clash {
            // Recheck just before changing a slot, in case the user changed networks.
            guard try await proxy(slot, before.core) == .clash else { continue }
            guard await whileAllowed() else { throw CancellationError() }
            try Task.checkCancellation()
            _ = try await command("/usr/sbin/networksetup", ["-set" + slot + "state", "Wi-Fi", "off"])
        }
        let after = try await readState()
        try Task.checkCancellation()
        guard after.core.ports == before.core.ports else { throw Failure() }
        return after
    }

    /// Drain stdout while the process is alive. A hung networksetup or a full
    /// controller response must never block the menu or postpone sleep forever.
    private static func launch(_ path: String, _ args: [String], until end: ContinuousClock.Instant) async throws -> Data {
        let process = Process(), pipe = Pipe()
        let output = pipe.fileHandleForReading
        defer { try? output.close() }
        let fd = output.fileDescriptor
        guard fcntl(fd, F_SETFL, O_NONBLOCK) == 0, ContinuousClock.now < end else { throw Failure() }
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        process.environment = ["LC_ALL": "C", "PATH": "/usr/bin:/usr/sbin:/bin:/sbin"]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try Task.checkCancellation()
        try process.run()
        defer { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
        var bytes = Data(), buffer = [UInt8](repeating: 0, count: 8192)
        while ContinuousClock.now < end {
            try Task.checkCancellation()
            let count = Darwin.read(fd, &buffer, buffer.count)
            if count > 0 {
                guard bytes.count + count <= 256 * 1024 else { throw Failure() }
                bytes.append(buffer, count: count)
                continue
            }
            if count == 0 && !process.isRunning {
                guard process.terminationStatus == 0 else { throw Failure() }
                return bytes
            }
            if count < 0 && errno != EAGAIN && errno != EINTR { throw Failure() }
            try await Task.sleep(for: .milliseconds(15))
        }
        throw Failure()
    }

    static func selfTest() async {
        for scenario in ["probe", "off", "on", "foreign", "wrongPort", "bad", "refused", "stuck", "cancel", "swap", "reset", "resumed", "tunOnly"] {
            var tun = scenario != "off", active = Set(slots), writes = 0, reads = 0
            if scenario == "off" || scenario == "tunOnly" { active.removeAll() }
            let result = try? await perform(apply: scenario != "probe", socket: "/mock", whileAllowed: { scenario != "resumed" }) { executable, args in
                if executable == "/usr/bin/curl" {
                    precondition(args.contains("/mock"))
                    if args.contains("PATCH") {
                        writes += 1
                        if scenario == "refused" { return Data("\n403".utf8) }
                        if scenario != "stuck" { tun = false }
                        return Data("\n204".utf8)
                    }
                    if scenario == "bad" { return Data("{}\n200".utf8) }
                    if scenario == "tunOnly" {
                        return Data("{\"tun\":{\"enable\":\(tun)},\"mixed-port\":0}\n200".utf8)
                    }
                    return Data("{\"tun\":{\"enable\":\(tun)},\"mixed-port\":7890,\"socks-port\":0,\"port\":0}\n200".utf8)
                }
                precondition(executable == "/usr/sbin/networksetup" && args[1] == "Wi-Fi")
                if args[0].hasPrefix("-set") {
                    precondition(args.last == "off")
                    writes += 1
                    if scenario != "reset" { active.remove(String(args[0].dropFirst(4).dropLast(5))) }
                    return Data()
                }
                reads += 1
                if scenario == "cancel" && reads == 3 { throw CancellationError() }
                let enabled = active.contains(String(args[0].dropFirst(4))) ? "Yes" : "No"
                let host = scenario == "foreign" || (scenario == "swap" && reads > 3) ? "example.org" : "127.0.0.1"
                let port = scenario == "wrongPort" ? 7891 : 7890
                return Data("Enabled: \(enabled)\nServer: \(host)\nPort: \(port)\n".utf8)
            }
            precondition((result?.clear == true) == ["off", "on", "tunOnly"].contains(scenario), scenario)
            let expected = ["on": 4, "tunOnly": 1, "reset": 4, "refused": 1, "stuck": 1, "swap": 1]
            precondition(writes == expected[scenario, default: 0], scenario)
        }
    }
}
