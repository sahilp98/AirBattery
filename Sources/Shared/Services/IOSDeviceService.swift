import Foundation

/// A tiny wrapper for libimobiledevice binaries to fetch iOS/iPadOS battery info.
/// For personal use, place the binaries in the app bundle under Resources/idevice/
/// Required tools (typical): ideviceinfo, idevice_id
///
/// We call: `idevice_id -l` to enumerate UDIDs, then `ideviceinfo -u <udid> -q com.apple.mobile.battery`.
/// Fallback: `ideviceinfo -u <udid> -q com.apple.mobile.battery -s` (simple key/values)
final class IOSDeviceService {
    static let shared = IOSDeviceService()

    private let queue = DispatchQueue(label: "IOSDeviceService.queue")
    private var timer: Timer?
    private let verbose = true
    private var networkUDIDs = Set<String>()

    // Public API: start polling every N seconds
    func startPolling(interval: TimeInterval = 20.0) {
        stopPolling()
        DispatchQueue.main.async { [weak self] in
            self?.timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
                self?.pollOnce()
            }
            // kick off immediately
            self?.pollOnce()
        }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    private func pollOnce() {
        queue.async {
            if self.verbose { print("[IOSDeviceService] Polling…") }
            let udids = self.listDeviceUDIDs()
            if self.verbose { print("[IOSDeviceService] Found UDIDs: \(udids)") }
            var devices: [Device] = []
            var hadNetworkFailures = false
            for udid in udids {
                let result = self.fetchBatteryWithDiagnostics(udid: udid)
                if let phone = result.device { devices.append(phone) }
                if result.networkProbeFailed { hadNetworkFailures = true }
                if let watch = self.fetchWatchBattery(udid: udid) { devices.append(watch) }
            }
            if !devices.isEmpty {
                if self.verbose { print("[IOSDeviceService] Updating \(devices.count) device(s)") }
                DeviceAggregator.shared.update(devices: devices)
            }
            if hadNetworkFailures {
                // Hint only if any of the failing UDIDs are known to be from Network list
                let shouldShow = !self.networkUDIDs.isEmpty
                DeviceAggregator.shared.setWiFiSyncHintVisible(shouldShow)
            } else {
                DeviceAggregator.shared.setWiFiSyncHintVisible(false)
            }
        }
    }

    private func listDeviceUDIDs() -> [String] {
        guard let tool = bundleToolPath("idevice_id") else {
            if verbose { print("[IOSDeviceService] idevice_id not found in bundle") }
            return []
        }
        // USB devices
        let usb = run(tool, args: ["-l"]) // list UDIDs (USB)
        if verbose { print("[IOSDeviceService] idevice_id (USB) exit=\(usb.exitCode) out=\n\(usb.stdout) err=\n\(usb.stderr)") }
        let usbLines = usb.stdout.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }

        // Network devices (Wi‑Fi sync)
        let net = run(tool, args: ["-n", "-l"]) // list UDIDs (Network)
        if verbose { print("[IOSDeviceService] idevice_id (NET) exit=\(net.exitCode) out=\n\(net.stdout) err=\n\(net.stderr)") }
        let netLines = net.stdout.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        self.networkUDIDs = Set(netLines.map { line in
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if let idx = t.firstIndex(of: "(") { return String(t[..<idx]).trimmingCharacters(in: .whitespaces) }
            if let idx = t.firstIndex(where: { $0.isWhitespace }) { return String(t[..<idx]) }
            return t
        }.filter { !$0.isEmpty })

        // Sanitize lines like "<UDID> (USB)" or "<UDID> (Network)" to just UDID
        func sanitize(_ s: String) -> String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if let idx = t.firstIndex(of: "(") {
                return String(t[..<idx]).trimmingCharacters(in: .whitespaces)
            }
            if let idx = t.firstIndex(where: { $0.isWhitespace }) {
                return String(t[..<idx])
            }
            return t
        }

        let allRaw = (usbLines + netLines).filter { !$0.isEmpty }
        let all = allRaw.map(sanitize).filter { !$0.isEmpty }
        let unique = Array(Set(all))
        if verbose { print("[IOSDeviceService] UDIDs (sanitized): \(unique)") }
        return unique
    }

    private func fetchBatteryWithDiagnostics(udid: String) -> (device: Device?, networkProbeFailed: Bool) {
        guard let ideviceinfo = bundleToolPath("ideviceinfo") else {
            if verbose { print("[IOSDeviceService] ideviceinfo not found in bundle") }
            return (nil, false)
        }

        var percent: Int?
        var isCharging = false
        var name: String = "iOS Device"
        var hadNetworkFailure = false

        // Try to get the human-friendly device name first
        var nameRes = run(ideviceinfo, args: ["-u", udid, "-k", "DeviceName"]) // single key (USB)
        if nameRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Try network mode for Wi‑Fi devices
            let netRes = run(ideviceinfo, args: ["-n", "-u", udid, "-k", "DeviceName"]) // single key (NET)
            nameRes = netRes
            if netRes.exitCode != 0 || (!netRes.stderr.isEmpty && netRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                hadNetworkFailure = true
                if verbose { print("[IOSDeviceService] DeviceName NET failed exit=\(netRes.exitCode) err=\(netRes.stderr)") }
            }
        }
        if verbose { print("[IOSDeviceService] DeviceName out=\(nameRes.stdout) err=\(nameRes.stderr)") }
        if !nameRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = nameRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Strategy 1: com.apple.mobile.battery with -s (simple) — try NET first for Wi‑Fi devices
        let res1 = run(ideviceinfo, args: ["-n", "-u", udid, "-q", "com.apple.mobile.battery", "-s"])
        var out = res1.stdout
        if res1.exitCode != 0 || (out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !res1.stderr.isEmpty) {
            hadNetworkFailure = true
            if verbose { print("[IOSDeviceService] NET -s failed exit=\(res1.exitCode) err=\(res1.stderr)") }
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Strategy 1b: try USB
            let usb1 = run(ideviceinfo, args: ["-u", udid, "-q", "com.apple.mobile.battery", "-s"])
            out = usb1.stdout
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Strategy 2: com.apple.mobile.battery without -s (parse lines) — try NET then USB
            let res2 = run(ideviceinfo, args: ["-n", "-u", udid, "-q", "com.apple.mobile.battery"])
            out = res2.stdout
            if res2.exitCode != 0 || (out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !res2.stderr.isEmpty) {
                hadNetworkFailure = true
                if verbose { print("[IOSDeviceService] NET query failed exit=\(res2.exitCode) err=\(res2.stderr)") }
            }
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let usb2 = run(ideviceinfo, args: ["-u", udid, "-q", "com.apple.mobile.battery"])
            out = usb2.stdout
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Strategy 3: full ideviceinfo — try NET then USB
            let res3 = run(ideviceinfo, args: ["-n", "-u", udid])
            out = res3.stdout
            if res3.exitCode != 0 || (out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !res3.stderr.isEmpty) {
                hadNetworkFailure = true
                if verbose { print("[IOSDeviceService] NET full failed exit=\(res3.exitCode) err=\(res3.stderr)") }
            }
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let usb3 = run(ideviceinfo, args: ["-u", udid])
            out = usb3.stdout
        }
        if verbose { print("[IOSDeviceService] Combined battery output=\n\(out)") }

        let lines = out.split(separator: "\n").map(String.init)
        for line in lines {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { continue }
            let keyLower = parts[0].lowercased()
            let value = parts[1]
            if keyLower.contains("batterycurrentcapacity") || keyLower == "capacity" || keyLower.contains("percent") || keyLower.contains("batterypercent") {
                if let p = Int(value.filter({ $0.isNumber })) {
                    percent = p
                }
            }
            if keyLower.contains("ischarging") || keyLower.contains("externalconnected") || keyLower.contains("externalpowerconnected") || keyLower.contains("chargerconnected") {
                isCharging = (value.lowercased() == "true" || value == "1")
            }
        }

        guard let pct = percent else {
            if verbose { print("[IOSDeviceService] Could not parse battery percent from output") }
            return (nil, hadNetworkFailure)
        }
        let kind: DeviceKind = name.lowercased().contains("ipad") ? .iPad : .iPhone
        let device = Device(
            id: udid,
            kind: kind,
            displayName: name,
            percent: max(0, min(100, pct)),
            charging: isCharging,
            lastUpdated: Date(),
            source: .iosBridge,
            hidden: false
        )
        return (device, hadNetworkFailure)
    }

    private func bundleToolPath(_ name: String) -> String? {
        let fm = FileManager.default

        // 1) Prefer tools from PATH (e.g., Homebrew) so users can upgrade independently
        if let pathTool = which(name), fm.isExecutableFile(atPath: pathTool) {
            if verbose { print("[IOSDeviceService] Using \(name) from PATH: \(pathTool)") }
            return pathTool
        }

        // 2) Common Homebrew locations (Apple Silicon, Intel)
        let brewCandidates = [
            "/opt/homebrew/bin/\(name)",
            "/usr/local/bin/\(name)"
        ]
        for p in brewCandidates where fm.isExecutableFile(atPath: p) {
            if verbose { print("[IOSDeviceService] Using Homebrew \(name): \(p)") }
            return p
        }

        // 3) Bundled fallbacks inside the app (skip if user prefers Homebrew only)
        if PreferencesService.shared.preferHomebrewOnly {
            if verbose { print("[IOSDeviceService] Skipping bundled fallback for \(name) due to preference") }
            return nil
        }
        guard let base = Bundle.main.resourceURL else {
            if verbose { print("[IOSDeviceService] Bundle resourceURL is nil") }
            return nil
        }
        let candidates: [URL] = [
            base.appendingPathComponent("idevice").appendingPathComponent(name),
            base.appendingPathComponent("Resources/idevice").appendingPathComponent(name),
            base.appendingPathComponent(name)
        ]
        for url in candidates {
            if fm.fileExists(atPath: url.path) {
                if verbose { print("[IOSDeviceService] Found bundled candidate: \(url.path)") }
                return url.path
            } else if verbose {
                print("[IOSDeviceService] Not found: \(url.path)")
            }
        }
        if verbose { print("[IOSDeviceService] No \(name) found in PATH, Homebrew, or bundle.") }
        return nil
    }

    private func which(_ name: String) -> String? {
        let env = ProcessInfo.processInfo.environment
        let paths = (env["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin").split(separator: ":").map(String.init)
        let fm = FileManager.default
        for dir in paths {
            let cand = (dir as NSString).appendingPathComponent(name)
            if fm.isExecutableFile(atPath: cand) { return cand }
        }
        return nil
    }

    // Attempt to read watch battery via the paired iPhone using ideviceinfo keys
    private func fetchWatchBattery(udid: String) -> Device? {
        guard let ideviceinfo = bundleToolPath("ideviceinfo") else { return nil }
        // Several builds expose Apple Watch info via keys under com.apple.mobile.battery or main info.
        // We'll scan the full dump for watch-specific capacity hints.
        let dump = run(ideviceinfo, args: ["-u", udid]).stdout
        // Common patterns seen in the wild
        let candidates = [
            "WatchBatteryCurrentCapacity",
            "WatchBatteryPercent",
            "BatteryCurrentCapacity_Watch"
        ]
        var percent: Int?
        for line in dump.split(separator: "\n").map(String.init) {
            for key in candidates {
                if line.lowercased().hasPrefix(key.lowercased() + ":") {
                    let value = line.split(separator: ":", maxSplits: 1).last?.trimmingCharacters(in: .whitespaces) ?? ""
                    if let p = Int(value.filter({ $0.isNumber })) { percent = p }
                }
            }
        }
        if let pct = percent {
            return Device(
                id: udid + "-watch",
                kind: .watch,
                displayName: "Apple Watch",
                percent: max(0, min(100, pct)),
                charging: false,
                lastUpdated: Date(),
                source: .iosBridge,
                hidden: false
            )
        } else {
            // Probe for any watch-related keys so we can learn what your device exposes
            probeWatchHints(udid: udid)
            return nil
        }
    }

    private func probeWatchHints(udid: String) {
        guard let ideviceinfo = bundleToolPath("ideviceinfo") else { return }
        let out = run(ideviceinfo, args: ["-u", udid]).stdout
        let keywords = ["watch", "companion", "gizmo", "paired", "wrist"]
        let lines = out.split(separator: "\n").map(String.init)
        let hits = lines.filter { line in
            let lower = line.lowercased()
            return keywords.contains { lower.contains($0) }
        }
        if hits.isEmpty {
            if verbose { print("[IOSDeviceService] Watch probe: no hints found in ideviceinfo dump") }
        } else {
            if verbose { print("[IOSDeviceService] Watch probe hits (\(hits.count)):\n\(hits.joined(separator: "\n"))") }
        }
    }

    @discardableResult
    private func run(_ launchPath: String, args: [String]) -> (stdout: String, stderr: String, exitCode: Int32) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: launchPath)
        task.arguments = args

        let outPipe = Pipe(); task.standardOutput = outPipe
        let errPipe = Pipe(); task.standardError = errPipe

        do {
            try task.run()
        } catch {
            if verbose { print("[IOSDeviceService] Failed to run: \(launchPath) \(args) error=\(error)") }
            return ("", String(describing: error), -1)
        }
        task.waitUntilExit()

        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        let outStr = String(data: outData, encoding: .utf8) ?? ""
        let errStr = String(data: errData, encoding: .utf8) ?? ""
        return (outStr, errStr, task.terminationStatus)
    }
}

