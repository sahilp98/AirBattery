import SwiftUI

struct MenuPopoverView: View {
    @ObservedObject var aggregator = DeviceAggregator.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AirBattery")
                .font(.headline)
                .padding(.bottom, 4)
            if aggregator.devices.isEmpty {
                VStack(alignment: .center) {
                    Spacer()
                    Image(systemName: "bolt.batteryblock")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary)
                    Text("No devices yet")
                        .foregroundColor(.secondary)
                    Text("Connect your iPhone/iPad once via cable to trust, and keep Bluetooth on.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Spacer()
                }
            } else {
                List(aggregator.devices) { device in
                    HStack {
                        Image(systemName: device.iconName)
                        VStack(alignment: .leading) {
                            Text(device.displayName)
                            Text("\(device.percent)% \(device.charging ? "(Charging)" : "")")
                                .foregroundColor(device.isLow ? .yellow : .secondary)
                                .font(.caption)
                        }
                        Spacer()
                        Text(device.stale ? "⚠︎" : "")
                    }
                }
                .listStyle(.inset)
            }
        }
        .padding()
        .frame(minWidth: 320, minHeight: 320)
    }
}



