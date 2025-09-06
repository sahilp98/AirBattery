import SwiftUI
import WidgetKit

struct CircularBatteryViewWidget: View {
    let device: Device
    private var strokeColor: Color { device.isLow ? .yellow : .green }
    private var iconName: String { device.iconName }
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.15), lineWidth: 8)
                    .frame(width: 68, height: 68)
                Circle()
                    .trim(from: 0, to: CGFloat(max(0, min(100, device.percent))) / 100)
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 68, height: 68)
                Image(systemName: iconName)
                    .font(.system(size: 18))
                    .foregroundColor(.secondary)
            }
            Text("\(device.percent)%")
                .font(.system(size: 14, weight: .semibold))
        }
    }
}

struct CircularBatteryGridWidget: View {
    let devices: [Device]
    var body: some View {
        HStack(spacing: 14) {
            ForEach(devices) { device in
                CircularBatteryViewWidget(device: device)
            }
        }
    }
}

