import WidgetKit
// NOTE: Widget target imports shared models; Circular views are defined in app target.

import SwiftUI

struct BatteryEntry: TimelineEntry { let date: Date; let devices: [Device] }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> BatteryEntry {
        BatteryEntry(date: Date(), devices: [])
    }
    func getSnapshot(in context: Context, completion: @escaping (BatteryEntry) -> ()) {
        completion(BatteryEntry(date: Date(), devices: SharedReader.readDevices()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BatteryEntry>) -> ()) {
        let devices = SharedReader.readDevices()
        let entry = BatteryEntry(date: Date(), devices: devices)
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(300))))
    }
}

struct AirBatteryWidgetEntryView: View {
    var entry: Provider.Entry
    var body: some View {
        VStack(alignment: .leading) {
            if entry.devices.isEmpty {
                Text("AirBattery").font(.headline)
                Text("Open app to populate devices")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                CircularBatteryGridWidget(devices: Array(entry.devices.prefix(4)))
            }
        }
        .padding()
    }
}

enum SharedReader {
    static func readDevices() -> [Device] {
        guard let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedUtils.appGroupID)?.appendingPathComponent("devices.json") else { return [] }
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Device].self, from: data)) ?? []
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

