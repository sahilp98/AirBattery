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
    @Published var preferHomebrewOnly: Bool
    @Published var watchIngestionEnabled: Bool
    @Published var secretToken: String

    private init() {
        showInMenuBar = defaults.object(forKey: "showInMenuBar") as? Bool ?? true
        showInDock = defaults.object(forKey: "showInDock") as? Bool ?? true
        liveStatusBarIcon = defaults.object(forKey: "liveStatusBarIcon") as? Bool ?? false
        notificationsEnabled = defaults.object(forKey: "notificationsEnabled") as? Bool ?? true
        lanSharingEnabled = defaults.object(forKey: "lanSharingEnabled") as? Bool ?? false
        preferHomebrewOnly = defaults.object(forKey: "preferHomebrewOnly") as? Bool ?? false
        watchIngestionEnabled = defaults.object(forKey: "watchIngestionEnabled") as? Bool ?? false
        secretToken = defaults.object(forKey: "secretToken") as? String ?? UUID().uuidString
    }

    private var cancellables = Set<AnyCancellable>()

    func startSync() {
        $showInMenuBar.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "showInMenuBar") }.store(in: &cancellables)
        $showInDock.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "showInDock") }.store(in: &cancellables)
        $liveStatusBarIcon.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "liveStatusBarIcon") }.store(in: &cancellables)
        $notificationsEnabled.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "notificationsEnabled") }.store(in: &cancellables)
        $lanSharingEnabled.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "lanSharingEnabled") }.store(in: &cancellables)
        $preferHomebrewOnly.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "preferHomebrewOnly") }.store(in: &cancellables)
        $watchIngestionEnabled.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "watchIngestionEnabled") }.store(in: &cancellables)
        $secretToken.dropFirst().sink { [weak self] in self?.defaults.set($0, forKey: "secretToken") }.store(in: &cancellables)
    }
}

