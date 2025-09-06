import Foundation
import Combine
import WidgetKit

final class DeviceAggregator: ObservableObject {
    static let shared = DeviceAggregator()

    @Published private(set) var devices: [Device] = []
    @Published private(set) var showWiFiSyncHint: Bool = false

    private init() {
        self.devices = []
    }

    func update(devices newDevices: [Device]) {
        DispatchQueue.main.async {
            self.devices = newDevices.sorted(by: { $0.displayName < $1.displayName })
            self.writeForWidget(self.devices)
        }
    }

    func setWiFiSyncHintVisible(_ visible: Bool) {
        DispatchQueue.main.async {
            self.showWiFiSyncHint = visible
        }
    }

    // Minimal inline writer for widget data to avoid cross-target import issues
    fileprivate func writeForWidget(_ devices: [Device]) {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: SharedUtils.appGroupID)?
            .appendingPathComponent("devices.json") else { return }
        do {
            let data = try JSONEncoder().encode(devices)
            try data.write(to: url, options: .atomic)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            print("[DeviceAggregator] WriteForWidget failed: \(error)")
        }
    }

}

