import SwiftUI
import WidgetKit
import AppIntents

// Widget configuration remains independent of the foreground application.
enum WidgetAppearance: String, AppEnum {
    case automatic, red, white, amber, cyan

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Colour"
    static var caseDisplayRepresentations: [WidgetAppearance: DisplayRepresentation] = [
        .automatic: "Automatic (scheduled)", .red: "Red",
        .white: "White", .amber: "Amber", .cyan: "Cyan"
    ]

    var mode: WidgetPaletteMode { WidgetPaletteMode(rawValue: rawValue) ?? .automatic }
}

enum WidgetHour: String, AppEnum {
    case h00, h01, h02, h03, h04, h05
    case h06, h07, h08, h09, h10, h11
    case h12, h13, h14, h15, h16, h17
    case h18, h19, h20, h21, h22, h23

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Local hour"
    static var caseDisplayRepresentations: [WidgetHour: DisplayRepresentation] = [
        .h00: "00:00", .h01: "01:00", .h02: "02:00", .h03: "03:00",
        .h04: "04:00", .h05: "05:00", .h06: "06:00", .h07: "07:00",
        .h08: "08:00", .h09: "09:00", .h10: "10:00", .h11: "11:00",
        .h12: "12:00", .h13: "13:00", .h14: "14:00", .h15: "15:00",
        .h16: "16:00", .h17: "17:00", .h18: "18:00", .h19: "19:00",
        .h20: "20:00", .h21: "21:00", .h22: "22:00", .h23: "23:00"
    ]

    var hour: Int { Int(rawValue.dropFirst()) ?? 0 }
}

enum WidgetIntensity: String, AppEnum {
    case full, high, medium, low, minimum

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Intensity"
    static var caseDisplayRepresentations: [WidgetIntensity: DisplayRepresentation] = [
        .full: "100%", .high: "75%", .medium: "50%", .low: "25%", .minimum: "10%"
    ]

    var opacity: Double { (WidgetIntensityLevel(rawValue: rawValue) ?? .full).opacity }
}

enum WidgetCity: String, AppEnum {
    case none, brisbane, london, newYork = "new-york", losAngeles = "los-angeles"
    case tokyo, sydney, paris, singapore, dubai, auckland, honolulu, mumbai, capeTown = "cape-town"
    case melbourne, athens, rome, miami, denver, chicago, sanDiego = "san-diego"

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "City"
    static var caseDisplayRepresentations: [WidgetCity: DisplayRepresentation] = [
        .none: "None", .brisbane: "Brisbane", .london: "London", .newYork: "New York",
        .losAngeles: "Los Angeles", .tokyo: "Tokyo", .sydney: "Sydney", .paris: "Paris",
        .singapore: "Singapore", .dubai: "Dubai", .auckland: "Auckland", .honolulu: "Honolulu",
        .mumbai: "Mumbai", .capeTown: "Cape Town",
        .melbourne: "Melbourne", .athens: "Athens", .rome: "Rome", .miami: "Miami",
        .denver: "Denver", .chicago: "Chicago", .sanDiego: "San Diego"
    ]
}

private enum WidgetPalettes {
    // These high-contrast palettes are widget-only; the app retains its original profiles.
    static let white = DisplayPalette(
        ink: .white, muted: Color(white: 0.77), bright: .white,
        nightLand: Color(white: 0.16), twilightLand: Color(white: 0.44),
        dayLand: Color(white: 0.92), coastline: Color(white: 0.64))
    static let red = DisplayPalette(
        ink: Color(red: 1, green: 0.25, blue: 0.20),
        muted: Color(red: 0.85, green: 0.20, blue: 0.16),
        bright: Color(red: 1, green: 0.65, blue: 0.58),
        nightLand: Color(red: 0.20, green: 0.035, blue: 0.027),
        twilightLand: Color(red: 0.52, green: 0.10, blue: 0.08),
        dayLand: Color(red: 0.98, green: 0.27, blue: 0.20),
        coastline: Color(red: 0.72, green: 0.20, blue: 0.15))
    static let amber = DisplayPalette(
        ink: Color(red: 1, green: 0.81, blue: 0.40),
        muted: Color(red: 0.85, green: 0.65, blue: 0.32),
        bright: Color(red: 1, green: 0.94, blue: 0.72),
        nightLand: Color(red: 0.20, green: 0.13, blue: 0.04),
        twilightLand: Color(red: 0.56, green: 0.37, blue: 0.11),
        dayLand: Color(red: 1, green: 0.79, blue: 0.33),
        coastline: Color(red: 0.75, green: 0.52, blue: 0.20))
    static let cyan = DisplayPalette(
        ink: Color(red: 0.53, green: 0.96, blue: 1),
        muted: Color(red: 0.47, green: 0.78, blue: 0.84),
        bright: Color(red: 0.93, green: 1, blue: 1),
        nightLand: Color(red: 0.05, green: 0.18, blue: 0.21),
        twilightLand: Color(red: 0.11, green: 0.45, blue: 0.52),
        dayLand: Color(red: 0.42, green: 0.91, blue: 0.97),
        coastline: Color(red: 0.26, green: 0.69, blue: 0.76))

    // In vibrant/accented rendering, use white and different opacity levels, so
    // system tint (including StandBy Night Mode) is not fighting a dim red palette.
    static let systemTint = DisplayPalette(
        ink: .white, muted: Color.white.opacity(0.80), bright: .white,
        nightLand: Color.white.opacity(0.19), twilightLand: Color.white.opacity(0.48),
        dayLand: Color.white.opacity(0.94), coastline: Color.white.opacity(0.70))

    static func resolve(_ mode: WidgetPaletteMode, date: Date,
                        renderingMode: WidgetRenderingMode) -> DisplayPalette {
        if renderingMode != .fullColor { return systemTint }
        switch mode.resolved(at: date) {
        case .automatic, .white: return white
        case .red: return red
        case .amber: return amber
        case .cyan: return cyan
        }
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
    let palette: DisplayPalette
    var twelveHour = false
    var fontSize: CGFloat = 15
    var showPhase = false
    var showDifference = false

    private var phase: CitySolarPhase { city.solarPhase(at: date) }
    private var difference: String {
        let offset = city.dayOffset(at: date)
        let indicator = offset == 0 ? "" : (offset > 0 ? " · +\(offset)d" : " · \(offset)d")
        return city.timeDifferenceLabel(at: date) + indicator
    }

    var body: some View {
        HStack(spacing: 3) {
            if showPhase {
                Image(systemName: phase == .day ? "sun.max.fill" : (phase == .twilight ? "sun.horizon.fill" : "moon.stars.fill"))
                    .font(.system(size: max(8, fontSize * 0.65), weight: .medium))
                    .foregroundStyle(palette.muted)
                    .accessibilityLabel(phase.rawValue)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(city.name)
                    .font(.system(size: fontSize * 0.86, weight: .medium, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.65)
                if showDifference {
                    Text(difference)
                        .font(.system(size: max(8, fontSize * 0.57), weight: .medium))
                        .foregroundStyle(palette.muted)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            Spacer(minLength: 2)
            Text(city.clock(at: date, twelveHour: twelveHour))
                .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
                .layoutPriority(1)
        }
        .foregroundStyle(palette.ink)
        .accessibilityElement(children: .combine)
    }
}

// The original combined widget retains its public kind. Existing static widgets
// may need to be removed and re-added once to expose the new intent settings.
struct WorldWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "World map and clocks"
    static var description = IntentDescription("Choose colour, separate map and clock intensities, and city markers.")

    @Parameter(title: "Colour", default: .automatic)
    var appearance: WidgetAppearance
    @Parameter(title: "Automatic day begins", default: .h07)
    var dayStart: WidgetHour
    @Parameter(title: "Automatic night begins", default: .h19)
    var nightStart: WidgetHour
    @Parameter(title: "Clock intensity", default: .full)
    var clockIntensity: WidgetIntensity
    @Parameter(title: "Map intensity", default: .full)
    var mapIntensity: WidgetIntensity
    @Parameter(title: "City markers", default: true)
    var showMarkers: Bool
}

struct WorldEntry: TimelineEntry {
    let date: Date
    let appearance: WidgetPaletteMode
    let clockIntensity: Double
    let mapIntensity: Double
    let showMarkers: Bool
}

struct WorldProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WorldEntry {
        WorldEntry(date: .now, appearance: .automatic, clockIntensity: 1, mapIntensity: 1, showMarkers: true)
    }

    private func entry(at date: Date, configuration: WorldWidgetIntent) -> WorldEntry {
        WorldEntry(date: date, appearance: configuration.appearance.mode.resolved(at: date, dayStartHour: configuration.dayStart.hour,
                                                                 nightStartHour: configuration.nightStart.hour),
                   clockIntensity: configuration.clockIntensity.opacity,
                   mapIntensity: configuration.mapIntensity.opacity,
                   showMarkers: configuration.showMarkers)
    }

    func snapshot(for configuration: WorldWidgetIntent, in context: Context) async -> WorldEntry {
        entry(at: .now, configuration: configuration)
    }

    func timeline(for configuration: WorldWidgetIntent, in context: Context) async -> Timeline<WorldEntry> {
        let dates = WidgetSnapshotSchedule.dates(from: .now, intervalMinutes: 1, count: 120)
        return Timeline(entries: dates.map { entry(at: $0, configuration: configuration) }, policy: .atEnd)
    }
}

struct WorldWidgetView: View {
    let entry: WorldEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var palette: DisplayPalette {
        WidgetPalettes.resolve(entry.appearance, date: entry.date, renderingMode: renderingMode)
    }

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            if family == .systemMedium {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        header(size: min(29, max(19, height * 0.23)))
                        cityRows(size: min(16, max(11, height * 0.12)))
                    }
                    .opacity(entry.clockIntensity)
                    .frame(maxWidth: .infinity)
                    map.frame(maxWidth: .infinity)
                }
                .frame(maxHeight: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    header(size: min(26, max(17, height * 0.18)))
                        .opacity(entry.clockIntensity)
                    map.frame(maxWidth: .infinity, maxHeight: height * 0.48)
                    cityRows(size: min(13, max(9, height * 0.088)))
                        .opacity(entry.clockIntensity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(8)
        .containerBackground(for: .widget) { Color.black }
    }

    private var map: some View {
        WorldMapView(date: entry.date, cities: City.defaults, compact: true,
                     palette: palette, showMarkers: entry.showMarkers,
                     highContrast: true, transparentBackground: true)
            .opacity(entry.mapIntensity)
    }

    private func header(size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("World").font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(palette.muted)
            Spacer(minLength: 2)
            Text(localTime(at: entry.date))
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(palette.ink)
        }
    }

    private func cityRows(size: CGFloat) -> some View {
        VStack(spacing: 2) {
            ForEach(Array(City.defaults.dropFirst())) { city in
                WidgetCityRow(city: city, date: entry.date, palette: palette, fontSize: size)
            }
        }
    }
}

struct NightWorldWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NightWorld.WorldMap", intent: WorldWidgetIntent.self,
                               provider: WorldProvider()) { entry in
            WorldWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Map")
        .description("Daylight world map and world clocks.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct DaylightWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Daylight map"
    static var description = IntentDescription("Choose the map colour, intensity and optional city markers.")

    @Parameter(title: "Colour", default: .automatic)
    var appearance: WidgetAppearance
    @Parameter(title: "Automatic day begins", default: .h07)
    var dayStart: WidgetHour
    @Parameter(title: "Automatic night begins", default: .h19)
    var nightStart: WidgetHour
    @Parameter(title: "Map intensity", default: .full)
    var intensity: WidgetIntensity
    @Parameter(title: "City markers", default: false)
    var showMarkers: Bool
    @Parameter(title: "Marker 1", default: .brisbane)
    var firstCity: WidgetCity
    @Parameter(title: "Marker 2", default: .london)
    var secondCity: WidgetCity
    @Parameter(title: "Marker 3", default: .newYork)
    var thirdCity: WidgetCity
    @Parameter(title: "Marker 4", default: .losAngeles)
    var fourthCity: WidgetCity
    @Parameter(title: "Legend", default: true)
    var showLegend: Bool

    var markers: [City] {
        guard showMarkers else { return [] }
        return City.widgetSelection(ids: [firstCity.rawValue, secondCity.rawValue,
                                          thirdCity.rawValue, fourthCity.rawValue])
    }
}

struct DaylightEntry: TimelineEntry {
    let date: Date
    let appearance: WidgetPaletteMode
    let intensity: Double
    let markers: [City]
    let showLegend: Bool
}

struct DaylightProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DaylightEntry {
        DaylightEntry(date: .now, appearance: .automatic, intensity: 1, markers: [], showLegend: true)
    }

    private func entry(at date: Date, configuration: DaylightWidgetIntent) -> DaylightEntry {
        DaylightEntry(date: date, appearance: configuration.appearance.mode.resolved(at: date, dayStartHour: configuration.dayStart.hour,
                                                                 nightStartHour: configuration.nightStart.hour),
                      intensity: configuration.intensity.opacity,
                      markers: configuration.markers, showLegend: configuration.showLegend)
    }

    func snapshot(for configuration: DaylightWidgetIntent, in context: Context) async -> DaylightEntry {
        entry(at: .now, configuration: configuration)
    }

    func timeline(for configuration: DaylightWidgetIntent, in context: Context) async -> Timeline<DaylightEntry> {
        let dates = WidgetSnapshotSchedule.dates(from: .now, intervalMinutes: 10, count: 36)
        return Timeline(entries: dates.map { entry(at: $0, configuration: configuration) }, policy: .atEnd)
    }
}

struct DaylightWidgetView: View {
    let entry: DaylightEntry
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var palette: DisplayPalette {
        WidgetPalettes.resolve(entry.appearance, date: entry.date, renderingMode: renderingMode)
    }

    var body: some View {
        VStack(spacing: 7) {
            Spacer(minLength: 0)
            WorldMapView(date: entry.date, cities: entry.markers, compact: true,
                         palette: palette, showMarkers: !entry.markers.isEmpty,
                         highContrast: true, transparentBackground: true)
            if entry.showLegend {
                HStack(spacing: 8) {
                    key("Day", color: palette.dayLand)
                    key("Twilight", color: palette.twilightLand)
                    key("Night", color: palette.nightLand)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(7)
        .opacity(entry.intensity)
        .containerBackground(for: .widget) { Color.black }
    }

    private func key(_ title: String, color: Color) -> some View {
        HStack(spacing: 3) {
            RoundedRectangle(cornerRadius: 1).fill(color).frame(width: 8, height: 6)
            Text(title).font(.system(size: 10, weight: .medium))
                .foregroundStyle(palette.ink).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

struct NightWorldDaylightWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NightWorld.Daylight", intent: DaylightWidgetIntent.self,
                               provider: DaylightProvider()) { entry in
            DaylightWidgetView(entry: entry)
        }
        .configurationDisplayName("NightWorld Daylight")
        .description("Offline daylight, twilight and night with optional city markers.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// Preserve the v0.3 intent type, city parameters and clock-format parameter,
// adding only optional/defaulted appearance choices.
struct ClockWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "World clocks"
    static var description = IntentDescription("Choose local time plus three cities, or four cities, with optional daylight and time differences.")

    @Parameter(title: "First city", default: .london)
    var firstCity: WidgetCity
    @Parameter(title: "Second city", default: .newYork)
    var secondCity: WidgetCity
    @Parameter(title: "Third city", default: .losAngeles)
    var thirdCity: WidgetCity
    @Parameter(title: "Show local clock", default: true)
    var showLocalClock: Bool
    @Parameter(title: "Fourth city (local clock hidden)", default: .brisbane)
    var fourthCity: WidgetCity
    @Parameter(title: "12-hour time", default: false)
    var twelveHour: Bool
    @Parameter(title: "City day/night indicators", default: true)
    var showPhase: Bool
    @Parameter(title: "Time differences", default: false)
    var showDifference: Bool
    @Parameter(title: "Colour", default: .automatic)
    var appearance: WidgetAppearance
    @Parameter(title: "Automatic day begins", default: .h07)
    var dayStart: WidgetHour
    @Parameter(title: "Automatic night begins", default: .h19)
    var nightStart: WidgetHour
    @Parameter(title: "Clock intensity", default: .full)
    var intensity: WidgetIntensity

    var cities: [City] {
        City.clockWidgetSelection(ids: [firstCity.rawValue, secondCity.rawValue,
                                        thirdCity.rawValue, fourthCity.rawValue],
                                  showLocalClock: showLocalClock)
    }
}

struct ClockEntry: TimelineEntry {
    let date: Date
    let cities: [City]
    let twelveHour: Bool
    let showLocalClock: Bool
    let showPhase: Bool
    let showDifference: Bool
    let appearance: WidgetPaletteMode
    let intensity: Double
}

struct ClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ClockEntry {
        ClockEntry(date: .now, cities: Array(City.defaults.dropFirst()), twelveHour: false,
                   showLocalClock: true, showPhase: true, showDifference: false,
                   appearance: .automatic, intensity: 1)
    }

    private func entry(at date: Date, configuration: ClockWidgetIntent) -> ClockEntry {
        ClockEntry(date: date, cities: configuration.cities, twelveHour: configuration.twelveHour,
                   showLocalClock: configuration.showLocalClock, showPhase: configuration.showPhase,
                   showDifference: configuration.showDifference,
                   appearance: configuration.appearance.mode.resolved(at: date, dayStartHour: configuration.dayStart.hour,
                                                                 nightStartHour: configuration.nightStart.hour), intensity: configuration.intensity.opacity)
    }

    func snapshot(for configuration: ClockWidgetIntent, in context: Context) async -> ClockEntry {
        entry(at: .now, configuration: configuration)
    }

    func timeline(for configuration: ClockWidgetIntent, in context: Context) async -> Timeline<ClockEntry> {
        let dates = WidgetSnapshotSchedule.dates(from: .now, intervalMinutes: 1, count: 120)
        return Timeline(entries: dates.map { entry(at: $0, configuration: configuration) }, policy: .atEnd)
    }
}

struct ClockWidgetView: View {
    let entry: ClockEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var palette: DisplayPalette {
        WidgetPalettes.resolve(entry.appearance, date: entry.date, renderingMode: renderingMode)
    }

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            Group {
                if !entry.showLocalClock && entry.cities.isEmpty {
                    Text("Choose cities in Edit Widget")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(palette.muted)
                        .multilineTextAlignment(.center)
                } else if !entry.showLocalClock && family == .systemMedium {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                        GridItem(.flexible(), spacing: 12)], spacing: 10) {
                        ForEach(entry.cities) { city in
                            cityRow(city, size: min(22, max(15, height * 0.16)))
                        }
                    }
                } else if family == .systemMedium {
                    HStack(spacing: 13) {
                        localClock(size: min(48, max(32, height * 0.35)))
                        if !entry.cities.isEmpty {
                            rows(size: min(19, max(13, height * (entry.showDifference ? 0.12 : 0.15))))
                        }
                    }
                } else if entry.showLocalClock {
                    VStack(alignment: .leading, spacing: 3) {
                        localClock(size: min(44, max(23, height * (entry.showDifference ? 0.24 : 0.30))))
                        if !entry.cities.isEmpty {
                            Spacer(minLength: 1)
                            rows(size: min(17, max(10, height * (entry.showDifference ? 0.096 : 0.113))))
                        }
                    }
                } else {
                    rows(size: min(21, max(13, height * (entry.showDifference ? 0.13 : 0.17))))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: entry.showLocalClock && family == .systemSmall && !entry.cities.isEmpty ? .topLeading : .center)
        }
        .padding(9)
        .opacity(entry.intensity)
        .containerBackground(for: .widget) { Color.black }
    }

    private func localClock(size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Local").font(.system(size: 11, weight: .medium))
                .foregroundStyle(palette.muted)
            Text(localTime(at: entry.date, twelveHour: entry.twelveHour))
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.48)
                .foregroundStyle(palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cityRow(_ city: City, size: CGFloat) -> some View {
        WidgetCityRow(city: city, date: entry.date, palette: palette,
                      twelveHour: entry.twelveHour, fontSize: size,
                      showPhase: entry.showPhase, showDifference: entry.showDifference)
    }

    private func rows(size: CGFloat) -> some View {
        VStack(spacing: 3) {
            ForEach(entry.cities) { city in
                cityRow(city, size: size)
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
        .description("Local time plus three cities, or four selected cities.")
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
