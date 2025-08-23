import SwiftUI

struct MenuPopoverView: View {
    @ObservedObject var aggregator = DeviceAggregator.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AirBattery")
                .font(.headline)
                .padding(.leading, 12)
            Divider().padding(.bottom, 2)
            if aggregator.devices.isEmpty {
                VStack(alignment: .center) {
                    Spacer()
                    Image(systemName: "bolt.batteryblock")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)
                    Text("No devices yet")
                        .foregroundColor(.secondary)
                    Text("Connect your iPhone/iPad once via cable to trust.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Spacer()
                }
            } else {
                List(aggregator.devices) { device in
                    DeviceRowView(device: device)
                        .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                }
                .listStyle(.inset)
            }
        }
        .padding()
        .frame(minWidth: 340, minHeight: 320)
    }
}

struct DeviceRowView: View {
    let device: Device

    private var accentColor: Color {
        device.isLow ? .yellow : .green
    }

    var body: some View {
        HStack(spacing: 12) {
            // Leading icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.15))
                    .frame(width: 32, height: 32)
                Image(systemName: device.iconName)
                    .foregroundColor(.secondary)
            }

            // Name
            Text(device.displayName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)

            Spacer()

            // Percent
            Text("\(device.percent)%")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)
                .monospacedDigit()

            // Battery glyph reflecting level
            Image(systemName: device.batterySymbolName)
                .foregroundColor(accentColor)
        }
        .contentShape(Rectangle())
    }
}

