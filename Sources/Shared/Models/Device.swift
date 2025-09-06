import Foundation

enum DeviceKind: String, Codable {
    case iPhone, iPad, watch, airpods, keyboard, mouse, trackpad, other
}

enum DeviceSource: String, Codable { case ble, iosBridge, lan }

struct Device: Identifiable, Codable, Equatable {
    let id: String
    let kind: DeviceKind
    var displayName: String
    var percent: Int
    var charging: Bool
    var lastUpdated: Date
    var source: DeviceSource
    var hidden: Bool

    var stale: Bool { Date().timeIntervalSince(lastUpdated) > 600 }
    var isLow: Bool { percent <= 20 }

    static func mockDevices() -> [Device] {
        return [
            Device(id: "mock-iphone", kind: .iPhone, displayName: "iPhone", percent: 14, charging: false, lastUpdated: Date(), source: .iosBridge, hidden: false),
            Device(id: "mock-ipad", kind: .iPad, displayName: "iPad", percent: 76, charging: false, lastUpdated: Date(), source: .iosBridge, hidden: false),
            Device(id: "mock-watch", kind: .watch, displayName: "Watch", percent: 45, charging: false, lastUpdated: Date(), source: .lan, hidden: false)
        ]
    }

    var iconName: String {
        switch kind {
        case .iPhone: return "iphone"
        case .iPad: return "ipad"
        case .watch: return "applewatch"
        case .airpods: return "airpodspro.chargingcase.wireless"
        case .keyboard: return "keyboard"
        case .mouse: return "rectangular.and.pencil.and.arrow.triangle"
        case .trackpad: return "rectangle.and.hand.point.up.left.filled"
        case .other: return "battery.100"
        }
    }

    var batterySymbolName: String {
        let p = max(0, min(100, percent))
        switch p {
        case 0..<5: return "battery.0"
        case 5..<25: return "battery.25"
        case 25..<50: return "battery.50"
        case 50..<75: return "battery.75"
        default: return "battery.100"
        }
    }
}

