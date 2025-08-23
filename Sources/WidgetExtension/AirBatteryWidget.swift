import WidgetKit
import SwiftUI

struct BatteryEntry: TimelineEntry { let date: Date }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> BatteryEntry { BatteryEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (BatteryEntry) -> ()) {
        completion(BatteryEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BatteryEntry>) -> ()) {
        let entry = BatteryEntry(date: Date())
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(300))))
    }
}

struct AirBatteryWidgetEntryView: View {
    var entry: Provider.Entry
    var body: some View {
        VStack(alignment: .leading) {
            Text("AirBattery")
                .font(.headline)
            Text("Configure devices in app")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

@main
struct AirBatteryWidget: Widget {
    let kind: String = "AirBatteryWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            AirBatteryWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("AirBattery")
        .description("Shows battery levels of your devices.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

