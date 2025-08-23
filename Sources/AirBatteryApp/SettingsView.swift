import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettings()
                .tabItem { Label("General", systemImage: "gear") }
            SharingSettings()
                .tabItem { Label("Sharing", systemImage: "antenna.radiowaves.left.and.right") }
        }
        .frame(width: 520, height: 360)
    }
}

struct GeneralSettings: View {
    @ObservedObject var prefs = PreferencesService.shared

    var body: some View {
        Form {
            Toggle("Show in Menu Bar", isOn: $prefs.showInMenuBar)
            Toggle("Show in Dock", isOn: $prefs.showInDock)
            Toggle("Live Status Bar Icon", isOn: $prefs.liveStatusBarIcon)
            Divider()
            Toggle("Low battery notifications (20%)", isOn: $prefs.notificationsEnabled)
            Text("Threshold applies to all devices and shows yellow when low.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

struct SharingSettings: View {
    @ObservedObject var prefs = PreferencesService.shared
    var body: some View {
        Form {
            Toggle("Enable LAN sharing (opt-in)", isOn: $prefs.lanSharingEnabled)
            Text("When enabled, device battery states are shared with your other Macs on the same LAN.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}



