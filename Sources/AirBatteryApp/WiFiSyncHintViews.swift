import SwiftUI

struct WiFiSyncHintRow: View {
    @State private var showingHelp = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "wifi.exclamationmark")
                    .foregroundColor(.yellow)
                Text("Found device on Wi‑Fi but couldn’t read battery.")
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Button("Retry") {
                    IOSDeviceService.shared.startPolling(interval: 0.1)
                }.buttonStyle(.borderedProminent)
                Button("Help") { showingHelp = true }
            }
            Text("On your iPhone/iPad: connect via USB once, open Finder > enable ‘Show this device when on Wi‑Fi’ and ‘Sync over Wi‑Fi’, unlock and Trust. Then unplug and retry.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.12)))
        .sheet(isPresented: $showingHelp) {
            WiFiHelpSheet()
        }
    }
}

struct WiFiHelpSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Fix Wi‑Fi Sync Pairing")
                .font(.title3).bold()
            Text("Steps:")
            VStack(alignment: .leading, spacing: 6) {
                Text("1. Connect iPhone/iPad via USB and unlock it. Press Trust on both sides.")
                Text("2. In Finder: enable ‘Show this iPhone when on Wi‑Fi’ and ‘Sync with this iPhone over Wi‑Fi’.")
                Text("3. Eject device, unplug the cable, ensure both are on same Wi‑Fi.")
                Text("4. Optional: In Terminal run ‘idevicepair validate’ to confirm pairing.")
                Text("5. If still stuck: restart usbmuxd with ‘sudo killall -9 usbmuxd’ and replug once.")
            }
            Text("Close this window and press Retry in the menu.")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(20)
        .frame(width: 520, height: 340)
    }
}

