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
            for udid in udids {
                if let phone = self.fetchBattery(udid: udid) { devices.append(phone) }
                if let watch = self.fetchWatchBattery(udid: udid) { devices.append(watch) }
            }
            if !devices.isEmpty {
                if self.verbose { print("[IOSDeviceService] Updating \(devices.count) device(s)") }
                DeviceAggregator.shared.update(devices: devices)
            }
        }
    }

    private func listDeviceUDIDs() -> [String] {
        guard let tool = bundleToolPath("idevice_id") else {
            if verbose { print("[IOSDeviceService] idevice_id not found in bundle") }
            return []
        }
        let result = run(tool, args: ["-l"]) // list UDIDs
        if verbose { print("[IOSDeviceService] idevice_id exit=\(result.exitCode) out=\n\(result.stdout) err=\n\(result.stderr)") }
        let lines = result.stdout.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        return lines.filter { !$0.isEmpty }
    }

    private func fetchBattery(udid: String) -> Device? {
        guard let ideviceinfo = bundleToolPath("ideviceinfo") else {
            if verbose { print("[IOSDeviceService] ideviceinfo not found in bundle") }
            return nil
        }

        var percent: Int?
        var isCharging = false
        var name: String = "iOS Device"

        // Try to get the human-friendly device name first
        let nameRes = run(ideviceinfo, args: ["-u", udid, "-k", "DeviceName"]) // single key
        if verbose { print("[IOSDeviceService] DeviceName out=\(nameRes.stdout) err=\(nameRes.stderr)") }
        if !nameRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = nameRes.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Strategy 1: com.apple.mobile.battery with -s (simple)
        var out = run(ideviceinfo, args: ["-u", udid, "-q", "com.apple.mobile.battery", "-s"]).stdout
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Strategy 2: com.apple.mobile.battery without -s (parse lines)
            out = run(ideviceinfo, args: ["-u", udid, "-q", "com.apple.mobile.battery"]).stdout
        }
        if out.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            // Strategy 3: full ideviceinfo
            out = run(ideviceinfo, args: ["-u", udid]).stdout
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
            return nil
        }
        let kind: DeviceKind = name.lowercased().contains("ipad") ? .iPad : .iPhone
        return Device(
            id: udid,
            kind: kind,
            displayName: name,
            percent: max(0, min(100, pct)),
            charging: isCharging,
            lastUpdated: Date(),
            source: .iosBridge,
            hidden: false
        )
    }

    private func bundleToolPath(_ name: String) -> String? {
        let fm = FileManager.default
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
                if verbose { print("[IOSDeviceService] Found candidate: \(url.path)") }
                return url.path
            } else if verbose {
                print("[IOSDeviceService] Not found: \(url.path)")
            }
        }
        if verbose { print("[IOSDeviceService] None of the candidates exist. resourceURL=\(base.path)") }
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

