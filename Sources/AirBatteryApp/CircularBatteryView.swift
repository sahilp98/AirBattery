import SwiftUI

struct CircularBatteryView: View {
    let device: Device

    private var strokeColor: Color { device.isLow ? .yellow : .green }
    private var iconName: String { device.iconName }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.15), lineWidth: 10)
                    .frame(width: 96, height: 96)
                Circle()
                    .trim(from: 0, to: CGFloat(max(0, min(100, device.percent))) / 100)
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 96, height: 96)
                Image(systemName: iconName)
                    .font(.system(size: 28))
                    .foregroundColor(.secondary)
            }
            Text("\(device.percent)%")
                .font(.system(size: 22, weight: .semibold))
        }
        .padding(6)
    }
}

struct CircularBatteryGrid: View {
    let devices: [Device]

    var body: some View {
        HStack(spacing: 28) {
            ForEach(devices) { device in
                CircularBatteryView(device: device)
            }
            if devices.count < 4 {
                ForEach(0..<(4 - devices.count), id: \.self) { _ in
                    ZStack {
                        Circle()
                            .stroke(Color.primary.opacity(0.15), lineWidth: 10)
                            .frame(width: 96, height: 96)
                    }
                    .frame(width: 96, height: 128)
                }
            }
        }
    }
}

