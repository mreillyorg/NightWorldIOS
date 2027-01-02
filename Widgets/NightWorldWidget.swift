import SwiftUI
import WidgetKit
import AppIntents

struct WorldEntry: TimelineEntry {
    let date: Date
}

struct WorldProvider: TimelineProvider {
    var mapOnly = false

    func placeholder(in context: Context) -> WorldEntry { WorldEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (WorldEntry) -> Void) {
        completion(WorldEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WorldEntry>) -> Void) {
        // Map-only needs fewer snapshots; WidgetKit retains control of scheduling.
        let dates = WidgetSnapshotSchedule.dates(from: .now, intervalMinutes: mapOnly ? 10 : 1,
                                  count: mapOnly ? 36 : 120)
        completion(Timeline(entries: dates.map { WorldEntry(date: $0) }, policy: .atEnd))
    }
}

private func localTime(at date: Date, twelveHour: Bool = false) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = .current
    formatter.dateFormat = twelveHour ? "h:mm a" : "HH:mm"
    return formatter.string(from: date)
}

private struct WidgetCityRow: View {
    let city: City
    let date: Date
    var twelveHour = false
    var fontSize: CGFloat = 10

    var body: some View {
        HStack(spacing: 4) {
            Text(city.name).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            Text(city.clock(at: date, twelveHour: twelveHour))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
                .layoutPriority(1)
        }
        .font(.system(size: fontSize, weight: .medium, design: .rounded))
        .foregroundStyle(NightPalette.ink)
        .accessibilityElement(children: .combine)
    }
}

struct WorldWidgetView: View {
    let entry: WorldEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .systemMedium {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        header
                        ForEach(Array(City.defaults.dropFirst())) { city in
                            WidgetCityRow(city: city, date: entry.date, fontSize: 12)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    WorldMapView(date: entry.date, cities: City.defaults, compact: true)
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    header
                    WorldMapView(date: entry.date, cities: City.defaults, compact: true)
                    ForEach(Array(City.defaults.dropFirst())) { city in
                        WidgetCityRow(city: city, date: entry.date)
                    }
                }
            }
        }
        .padding(8)
        .containerBackground(for: .widget) { Color.black }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("WORLD")
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(NightPalette.muted)
            Spacer(minLength: 2)
            Text(localTime(at: entry.date))
                .font(.system(size: 23, weight: .light, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(NightPalette.ink)
        }
    }
}

struct NightWorldWidget: Widget {
    var body: some WidgetConfiguration {
        // Preserve the original widget kind for existing installations.
        StaticConfiguration(kind: "NightWorld.WorldMap", provider: WorldProvider()) { entry in
            WorldWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Map")
        .description("Daylight world map and world clocks.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct DaylightWidgetView: View {
    let entry: WorldEntry

    var body: some View {
        VStack(spacing: 5) {
            Spacer(minLength: 0)
            WorldMapView(date: entry.date, cities: [], compact: true,
                         palette: .night, showMarkers: false)
            HStack(spacing: 7) {
                key("Day", color: DisplayPalette.night.dayLand)
                key("Twilight", color: DisplayPalette.night.twilightLand)
                key("Night", color: DisplayPalette.night.nightLand)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .containerBackground(for: .widget) { Color.black }
    }

    private func key(_ title: String, color: Color) -> some View {
        HStack(spacing: 2) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(title).font(.system(size: 9))
                .foregroundStyle(NightPalette.ink).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

struct NightWorldDaylightWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NightWorld.Daylight", provider: WorldProvider(mapOnly: true)) { entry in
            DaylightWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Daylight")
        .description("An offline map of daylight, civil twilight and night, without clocks.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// Widget preferences are independent of the app; no App Groups entitlement required.
enum WidgetCity: String, AppEnum {
    case none, brisbane, london, newYork = "new-york", losAngeles = "los-angeles"
    case tokyo, sydney, paris, singapore, dubai, auckland, honolulu, mumbai, capeTown = "cape-town"

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "City"
    static var caseDisplayRepresentations: [WidgetCity: DisplayRepresentation] = [
        .none: "None", .brisbane: "Brisbane", .london: "London", .newYork: "New York",
        .losAngeles: "Los Angeles", .tokyo: "Tokyo", .sydney: "Sydney", .paris: "Paris",
        .singapore: "Singapore", .dubai: "Dubai", .auckland: "Auckland", .honolulu: "Honolulu",
        .mumbai: "Mumbai", .capeTown: "Cape Town"
    ]
}

struct ClockWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "World clocks"
    static var description = IntentDescription("Choose up to three cities and a clock format.")

    @Parameter(title: "First city", default: .london)
    var firstCity: WidgetCity
    @Parameter(title: "Second city", default: .newYork)
    var secondCity: WidgetCity
    @Parameter(title: "Third city", default: .losAngeles)
    var thirdCity: WidgetCity
    @Parameter(title: "12-hour time", default: false)
    var twelveHour: Bool

    var cities: [City] {
        City.widgetSelection(ids: [firstCity.rawValue, secondCity.rawValue, thirdCity.rawValue])
    }
}

struct ClockEntry: TimelineEntry {
    let date: Date
    let cities: [City]
    let twelveHour: Bool
}

struct ClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ClockEntry {
        ClockEntry(date: .now, cities: Array(City.defaults.dropFirst()), twelveHour: false)
    }

    func snapshot(for configuration: ClockWidgetIntent, in context: Context) async -> ClockEntry {
        ClockEntry(date: .now, cities: configuration.cities, twelveHour: configuration.twelveHour)
    }

    func timeline(for configuration: ClockWidgetIntent, in context: Context) async -> Timeline<ClockEntry> {
        let cities = configuration.cities
        let entries = WidgetSnapshotSchedule.dates(from: .now, intervalMinutes: 1, count: 120).map {
            ClockEntry(date: $0, cities: cities, twelveHour: configuration.twelveHour)
        }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

struct ClockWidgetView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if family == .systemMedium {
                HStack(spacing: 13) {
                    localClock
                    rows
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    localClock
                    rows
                }
            }
        }
        .padding(12)
        .containerBackground(for: .widget) { Color.black }
    }

    private var localClock: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Local").font(.system(size: 11, weight: .medium))
                .foregroundStyle(NightPalette.muted)
            Text(localTime(at: entry.date, twelveHour: entry.twelveHour))
                .font(.system(size: 36, weight: .medium, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                .foregroundStyle(NightPalette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rows: some View {
        VStack(spacing: 4) {
            ForEach(entry.cities) { city in
                WidgetCityRow(city: city, date: entry.date, twelveHour: entry.twelveHour, fontSize: 14)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct NightWorldClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NightWorld.Clocks", intent: ClockWidgetIntent.self,
                               provider: ClockProvider()) { entry in
            ClockWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Clocks")
        .description("Local time and up to three configurable cities.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct NightWorldWidgets: WidgetBundle {
    var body: some Widget {
        NightWorldWidget()
        NightWorldDaylightWidget()
        NightWorldClockWidget()
    }
}
