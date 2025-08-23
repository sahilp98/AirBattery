import SwiftUI

@main
struct AirBatteryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        PreferencesService.shared.startSync()
        statusItemController = StatusItemController()
        statusItemController?.show()
        IOSDeviceService.shared.startPolling(interval: 10)
    }
}

