import Foundation
#if canImport(Network)
import Network
#endif

/// Minimal local HTTP listener for Shortcut-based Watch battery ingestion.
/// Personal-use only; disabled by default; binds to 127.0.0.1; token required.
final class WatchIngestionServer {
    static let shared = WatchIngestionServer()
    private var listener: NWListener?

    func startIfNeeded() {
        guard PreferencesService.shared.watchIngestionEnabled else { stop(); return }
        #if canImport(Network)
        if listener != nil { return }
        do {
            let params = NWParameters.tcp
            listener = try NWListener(using: params, on: 9756)
            listener?.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
            listener?.start(queue: .global())
            print("[WatchIngestion] Listening on 127.0.0.1:9756")
        } catch {
            print("[WatchIngestion] Failed to start: \(error)")
        }
        #endif
    }

    func stop() {
        listener?.cancel(); listener = nil
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: .global())
        conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, _, _ in
            guard let data = data, let req = String(data: data, encoding: .utf8) else { conn.cancel(); return }
            let ok = self.process(request: req)
            let resp = ok ? "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK" : "HTTP/1.1 401 Unauthorized\r\nContent-Length: 12\r\n\r\nUnauthorized"
            conn.send(content: resp.data(using: .utf8), completion: .contentProcessed { _ in conn.cancel() })
        }
    }

    private func process(request: String) -> Bool {
        // Very small HTTP parser: expect POST /ingest/watch with header X-Token and JSON body
        guard request.contains("POST /ingest/watch") else { return false }
        guard let tokenLine = request.components(separatedBy: "\r\n").first(where: { $0.lowercased().hasPrefix("x-token:") }) else { return false }
        let provided = tokenLine.split(separator: ":", maxSplits: 1).last?.trimmingCharacters(in: .whitespaces) ?? ""
        guard provided == PreferencesService.shared.secretToken else { return false }
        guard let jsonStartRange = request.range(of: "\r\n\r\n") else { return false }
        let body = String(request[jsonStartRange.upperBound...])
        struct Payload: Codable { let name: String?; let percent: Int }
        guard let data = body.data(using: .utf8), let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return false }
        let display = payload.name ?? "Apple Watch"
        let device = Device(id: "watch-local", kind: .watch, displayName: display, percent: max(0, min(100, payload.percent)), charging: false, lastUpdated: Date(), source: .lan, hidden: false)
        DeviceAggregator.shared.update(devices: mergeWatch(device))
        return true
    }

    private func mergeWatch(_ watch: Device) -> [Device] {
        var current = DeviceAggregator.shared.devices
        current.removeAll { $0.kind == .watch }
        current.append(watch)
        return current
    }
}

