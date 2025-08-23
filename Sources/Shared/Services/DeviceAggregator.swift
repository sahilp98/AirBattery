import Foundation
import Combine

final class DeviceAggregator: ObservableObject {
    static let shared = DeviceAggregator()

    @Published private(set) var devices: [Device] = []

    private init() {
        // Placeholder seed device for UI preview; remove when services are wired
        self.devices = []
    }

    func update(devices newDevices: [Device]) {
        DispatchQueue.main.async {
            self.devices = newDevices.sorted(by: { $0.displayName < $1.displayName })
        }
    }
}

