import Foundation
import WidgetKit

final class WidgetDataWriter {
    static let shared = WidgetDataWriter()
    private init() {}

    private var appGroupURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedUtils.appGroupID)
    }

    func write(devices: [Device]) {
        guard let url = appGroupURL?.appendingPathComponent("devices.json") else { return }
        do {
            let data = try JSONEncoder().encode(devices)
            try data.write(to: url, options: .atomic)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("[WidgetDataWriter] Failed writing devices: \(error)")
        }
    }
}

