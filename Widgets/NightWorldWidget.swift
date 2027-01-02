import SwiftUI
import WidgetKit

struct WorldEntry: TimelineEntry {
    let date: Date
}

struct WorldProvider: TimelineProvider {
    func placeholder(in context: Context) -> WorldEntry { WorldEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (WorldEntry) -> Void) {
        completion(WorldEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<WorldEntry>) -> Void) {
        let now = Date()
        let minute = floor(now.timeIntervalSince1970 / 60) * 60
        // Each requested minute has a matching map and time; iOS may coalesce entries.
        let entries = [WorldEntry(date: now)] + (1...120).map {
            WorldEntry(date: Date(timeIntervalSince1970: minute + Double($0) * 60))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct WorldWidgetView: View {
    let entry: WorldEntry

    private var localTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: entry.date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text("WORLD")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(NightPalette.muted)
                Spacer(minLength: 2)
                Text(localTime)
                    .font(.system(size: 23, weight: .light, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    .foregroundStyle(NightPalette.ink)
            }
            WorldMapView(date: entry.date, cities: City.defaults, compact: true)
            ForEach(Array(City.defaults.dropFirst())) { city in
                HStack {
                    Text(city.name).lineLimit(1)
                    Spacer(minLength: 3)
                    Text(city.clock(at: entry.date)).monospacedDigit()
                }
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(NightPalette.ink)
            }
        }
        .padding(8)
        .containerBackground(for: .widget) { Color.black }
    }
}

@main
struct NightWorldWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightWorld.WorldMap", provider: WorldProvider()) { entry in
            WorldWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Map")
        .description("A local sunrise and sunset world map with world times.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
