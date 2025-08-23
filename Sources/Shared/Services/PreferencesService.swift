import Foundation
import Combine

final class PreferencesService: ObservableObject {
    static let shared = PreferencesService()
    private let defaults = UserDefaults(suiteName: "group.com.personal.AirBattery")!

    @Published var showInMenuBar: Bool
    @Published var showInDock: Bool
    @Published var liveStatusBarIcon: Bool
    @Published var notificationsEnabled: Bool
    @Published var lanSharingEnabled: Bool

    private init() {
        showInMenuBar = defaults.object(forKey: "showInMenuBar") as? Bool ?? true
        showInDock = defaults.object(forKey: "showInDock") as? Bool ?? true
        liveStatusBarIcon = defaults.object(forKey: "liveStatusBarIcon") as? Bool ?? false
        notificationsEnabled = defaults.object(forKey: "notificationsEnabled") as? Bool ?? true
        lanSharingEnabled = defaults.object(forKey: "lanSharingEnabled") as? Bool ?? false
    }

    private var cancellables = Set<AnyCancellable>()

    func startSync() {
        $showInMenuBar.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "showInMenuBar") }.store(in: &cancellables)
        $showInDock.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "showInDock") }.store(in: &cancellables)
        $liveStatusBarIcon.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "liveStatusBarIcon") }.store(in: &cancellables)
        $notificationsEnabled.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "notificationsEnabled") }.store(in: &cancellables)
        $lanSharingEnabled.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "lanSharingEnabled") }.store(in: &cancellables)
    }
}

