import SwiftUI
import UIKit

@main
struct NightWorldApp: App {
    var body: some Scene {
        WindowGroup { BedsideClockView() }
    }
}

private enum LandscapeLayout: String {
    case clocksLeft, clocksRight, mapOnly
}

private final class SolarEventCache: ObservableObject {
    private struct Cached {
        let localDay: Date
        let events: DailySunEvents
    }
    private var cached: [String: Cached] = [:]

    func events(for city: City, at date: Date) -> DailySunEvents {
        let day = city.localCalendar.startOfDay(for: date)
        if let result = cached[city.id], result.localDay == day { return result.events }
        let events = DailySunEvents.calculate(for: date, city: city)
        cached[city.id] = Cached(localDay: day, events: events)
        return events
    }
}

private struct CitySelectionView: View {
    @Binding var cityIDs: String
    @State private var search = ""

    private var selected: [City] {
        Array(City.widgetSelection(ids: cityIDs.split(separator: ",").map(String.init)).prefix(8))
    }

    private var available: [City] {
        let selectedIDs = Set(selected.map(\.id))
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return City.catalog.filter {
            !selectedIDs.contains($0.id) &&
            (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) ||
             $0.zoneID.localizedCaseInsensitiveContains(query))
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        List {
            Section {
                if selected.isEmpty {
                    Text("No world clocks selected").foregroundStyle(.secondary)
                }
                ForEach(selected) { city in
                    Text(city.name)
                }
                .onMove { offsets, destination in
                    var list = selected.map(\.id)
                    list.move(fromOffsets: offsets, toOffset: destination)
                    cityIDs = list.joined(separator: ",")
                }
                .onDelete { offsets in
                    var list = selected.map(\.id)
                    list.remove(atOffsets: offsets)
                    cityIDs = list.joined(separator: ",")
                }
            } header: {
                Text("Selected · \(selected.count)/8")
            } footer: {
                Text("Tap Edit and drag to change the display order, or swipe to remove a city.")
            }
            Section("Available cities") {
                if available.isEmpty {
                    Text("No matching cities").foregroundStyle(.secondary)
                }
                ForEach(available) { city in
                    Button {
                        var list = selected.map(\.id)
                        guard list.count < 8, !list.contains(city.id) else { return }
                        list.append(city.id)
                        cityIDs = list.joined(separator: ",")
                    } label: {
                        HStack {
                            Text(city.name).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "plus.circle")
                        }
                    }
                    .disabled(selected.count >= 8)
                    .accessibilityLabel("Add \(city.name)")
                }
            }
        }
        .navigationTitle("World clocks")
        .searchable(text: $search, prompt: "Find a city")
        .toolbar { ToolbarItem(placement: .topBarTrailing) { EditButton() } }
    }
}

struct BedsideClockView: View {
    @AppStorage("cityIDs") private var cityIDs = City.defaults.map(\.id).joined(separator: ",")
    @AppStorage("twelveHour") private var twelveHour = false
    @AppStorage("twilight") private var twilight = true
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("displayMode") private var mode = DisplayMode.night.rawValue
    @AppStorage("dayStartHour") private var dayStartHour = 7
    @AppStorage("nightStartHour") private var nightStartHour = 19
    @AppStorage("nightClockIntensity") private var nightClockIntensity = 0.95
    @AppStorage("nightMapIntensity") private var nightMapIntensity = 0.82
    @AppStorage("dayClockIntensity") private var dayClockIntensity = 1.0
    @AppStorage("dayMapIntensity") private var dayMapIntensity = 1.0
    @AppStorage("showMarkers") private var showMarkers = true
    @AppStorage("showCoastlines") private var showCoastlines = true
    @AppStorage("showLegend") private var showLegend = true
    @AppStorage("pixelShift") private var pixelShift = true
    @AppStorage("showSeconds") private var showSeconds = false
    @AppStorage("showDaylightIndicators") private var showDaylightIndicators = true
    @AppStorage("showTimeDifference") private var showTimeDifference = true
    @AppStorage("showSunTimes") private var showSunTimes = false
    @AppStorage("landscapeLayout") private var landscapeLayout = LandscapeLayout.clocksLeft.rawValue
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @StateObject private var solarCache = SolarEventCache()

    private var cities: [City] {
        Array(City.widgetSelection(ids: cityIDs.split(separator: ",").map(String.init)).prefix(8))
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: showSeconds ? 1 : 5)) { timeline in
                let date = timeline.date
                // Seconds are optional; the map needs no faster than five-second samples.
                let mapDate = Date(timeIntervalSince1970: floor(date.timeIntervalSince1970 / 5) * 5)
                let day = (DisplayMode(rawValue: mode) ?? .night).usesDayPalette(
                    at: date, dayStartHour: dayStartHour, nightStartHour: nightStartHour)
                let palette: DisplayPalette = day ? .day : .night
                let clockIntensity = day ? dayClockIntensity : nightClockIntensity
                let mapIntensity = day ? dayMapIntensity : nightMapIntensity
                let shift = DisplayShift.at(date)
                let dx = pixelShift ? CGFloat(shift.x) : 0
                let dy = pixelShift ? CGFloat(shift.y) : 0
                let landscape = geometry.size.width > geometry.size.height
                Group {
                    if landscape {
                        let layout = LandscapeLayout(rawValue: landscapeLayout) ?? .clocksLeft
                        let expanded = cities.count > 4
                        let clockWidth = expanded
                            ? min(420, max(240, geometry.size.width * 0.46))
                            : min(285, max(185, geometry.size.width * 0.32))
                        let clocks = clockPanel(date: date, palette: palette,
                                                mainSize: expanded ? 52 : 65,
                                                citySize: expanded ? 22 : 24,
                                                compact: geometry.size.height < 330)
                            .frame(width: clockWidth)
                            .opacity(clockIntensity)
                        let map = mapPanel(date: mapDate, palette: palette)
                            .opacity(mapIntensity)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        HStack(spacing: 18) {
                            if layout == .clocksLeft { clocks }
                            map
                            if layout == .clocksRight { clocks }
                        }
                        .padding(.leading, 16)
                        .padding(.trailing, 42)
                        .padding(.vertical, 12)
                        .offset(x: dx, y: dy)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 22) {
                                VStack(alignment: .leading, spacing: 4) {
                                    LocalClock(date: date, twelveHour: twelveHour, palette: palette, fontSize: showSeconds ? 60 : 74, showSeconds: showSeconds)
                                    dateLabel(date, palette: palette)
                                }
                                .padding(.trailing, 42)
                                .opacity(clockIntensity)
                                mapPanel(date: mapDate, palette: palette)
                                    .opacity(mapIntensity)
                                VStack(spacing: 12) {
                                    ForEach(cities) { city in
                                        cityRow(city, date: date, palette: palette, size: 30)
                                    }
                                }
                                .opacity(clockIntensity)
                            }
                            .padding(20)
                            .offset(x: dx, y: dy)
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .topTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 19))
                            .foregroundStyle(palette.muted)
                            .opacity(max(0.45, clockIntensity))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Settings")
                    .offset(x: dx - 4, y: dy + 4)
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showSettings) { settings }
        .onAppear {
            migrateIntensity()
            updateIdleTimer()
        }
        .onChange(of: keepAwake) { _, _ in updateIdleTimer() }
        .onChange(of: scenePhase) { _, _ in updateIdleTimer() }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func migrateIntensity() {
        // Preserve the v0.1 slider once per new intensity key.
        let defaults = UserDefaults.standard
        guard let identifier = Bundle.main.bundleIdentifier,
              let existing = defaults.persistentDomain(forName: identifier),
              let old = existing["intensity"] as? NSNumber else { return }
        let value = min(1, max(0.1, old.doubleValue))
        if existing["nightClockIntensity"] == nil { nightClockIntensity = value }
        if existing["nightMapIntensity"] == nil { nightMapIntensity = value }
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = keepAwake && scenePhase == .active
    }

    private func dateLabel(_ date: Date, palette: DisplayPalette) -> some View {
        Text(date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(palette.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
    }

    private func clockPanel(date: Date, palette: DisplayPalette, mainSize: CGFloat,
                            citySize: CGFloat, compact: Bool) -> some View {
        GeometryReader { panel in
            ScrollView {
                VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                    LocalClock(date: date, twelveHour: twelveHour, palette: palette,
                               fontSize: (compact ? mainSize - 8 : mainSize) * (showSeconds ? 0.83 : 1),
                               showSeconds: showSeconds)
                    dateLabel(date, palette: palette)
                    if cities.count > 4 {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                            GridItem(.flexible(), spacing: 10)],
                                  alignment: .leading, spacing: compact ? 4 : 7) {
                            ForEach(cities) { city in
                                cityTile(city, date: date, palette: palette, size: compact ? citySize - 2 : citySize)
                            }
                        }
                    } else {
                        VStack(spacing: compact ? 4 : 8) {
                            ForEach(cities) { city in
                                cityRow(city, date: date, palette: palette, size: compact ? citySize - 3 : citySize)
                            }
                        }
                    }
                }
                .frame(minHeight: panel.size.height, alignment: .center)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func cityMetadata(_ city: City, at date: Date) -> String {
        let day = city.dayOffset(at: date)
        var pieces: [String] = []
        if showTimeDifference { pieces.append(city.timeDifferenceLabel(at: date)) }
        if day != 0 { pieces.append(day > 0 ? "+\(day)d" : "\(day)d") }
        return pieces.joined(separator: " · ")
    }

    private func phaseIcon(_ city: City, at date: Date, palette: DisplayPalette) -> some View {
        let phase = city.solarPhase(at: date)
        let symbol = phase == .day ? "sun.max.fill" : (phase == .twilight ? "sun.horizon.fill" : "moon.stars.fill")
        return Image(systemName: symbol)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(palette.muted)
            .accessibilityLabel(phase.rawValue)
    }

    private func sunLabel(_ city: City, at date: Date, palette: DisplayPalette) -> some View {
        let events = solarCache.events(for: city, at: date)
        let label = events.compactLabel(for: city, twelveHour: twelveHour)
        return Text(label)
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(palette.muted)
            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
    }

    private func cityRow(_ city: City, date: Date, palette: DisplayPalette, size: CGFloat) -> some View {
        let metadata = cityMetadata(city, at: date)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                if showDaylightIndicators { phaseIcon(city, at: date, palette: palette) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(city.name)
                        .font(.system(size: size * 0.69, weight: .medium))
                        .lineLimit(1).minimumScaleFactor(0.65)
                    if !metadata.isEmpty {
                        Text(metadata)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(palette.muted)
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                }
                Spacer(minLength: 3)
                Text(city.clock(at: date, twelveHour: twelveHour, showSeconds: showSeconds))
                    .font(.system(size: size, weight: .medium, design: .rounded))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
                    .layoutPriority(1)
            }
            if showSunTimes { sunLabel(city, at: date, palette: palette) }
        }
        .foregroundStyle(palette.ink)
        .accessibilityElement(children: .combine)
    }

    private func cityTile(_ city: City, date: Date, palette: DisplayPalette, size: CGFloat) -> some View {
        let metadata = cityMetadata(city, at: date)
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 3) {
                if showDaylightIndicators { phaseIcon(city, at: date, palette: palette) }
                Text(city.name)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Text(city.clock(at: date, twelveHour: twelveHour, showSeconds: showSeconds))
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.53)
            if !metadata.isEmpty {
                Text(metadata).font(.system(size: 10, weight: .medium))
                    .foregroundStyle(palette.muted)
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
            if showSunTimes { sunLabel(city, at: date, palette: palette) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(palette.ink)
        .accessibilityElement(children: .combine)
    }

    private func mapPanel(date: Date, palette: DisplayPalette) -> some View {
        VStack(spacing: 8) {
            WorldMapView(date: date, cities: cities, twilight: twilight, palette: palette,
                         showMarkers: showMarkers, showCoastlines: showCoastlines)
            if showLegend {
                HStack(spacing: 12) {
                    legendItem("Day", color: palette.dayLand, palette: palette)
                    if twilight { legendItem("Twilight", color: palette.twilightLand, palette: palette) }
                    legendItem("Night", color: palette.nightLand, palette: palette)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func legendItem(_ name: String, color: Color, palette: DisplayPalette) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 12, height: 8)
            Text(name).font(.caption2).foregroundStyle(palette.muted)
        }
    }

    private var settings: some View {
        NavigationStack {
            Form {
                Section("Display profile") {
                    Picker("Appearance", selection: $mode) {
                        Text("Red night").tag(DisplayMode.night.rawValue)
                        Text("Daylight").tag(DisplayMode.day.rawValue)
                        Text("Automatic").tag(DisplayMode.automatic.rawValue)
                    }
                    if mode == DisplayMode.automatic.rawValue {
                        hourPicker("Day begins", selection: $dayStartHour)
                        hourPicker("Night begins", selection: $nightStartHour)
                        if dayStartHour == nightStartHour {
                            Text("With identical start times, the night profile stays active.")
                                .font(.caption)
                        }
                    }
                }
                Section("Night intensity") {
                    intensitySlider("Clocks", value: $nightClockIntensity, color: DisplayPalette.night.ink)
                    intensitySlider("Map", value: $nightMapIntensity, color: DisplayPalette.night.dayLand)
                }
                Section("Day intensity") {
                    intensitySlider("Clocks", value: $dayClockIntensity, color: DisplayPalette.day.ink)
                    intensitySlider("Map", value: $dayMapIntensity, color: DisplayPalette.day.dayLand)
                }
                Section {
                    Toggle("12-hour time", isOn: $twelveHour)
                    Toggle("Show seconds", isOn: $showSeconds)
                    Toggle("City day/night indicators", isOn: $showDaylightIndicators)
                    Toggle("Time differences", isOn: $showTimeDifference)
                    Toggle("Sunrise and sunset", isOn: $showSunTimes)
                    Toggle("Keep screen awake", isOn: $keepAwake)
                    Toggle("Subtle pixel shift", isOn: $pixelShift)
                } header: {
                    Text("Clock")
                } footer: {
                    Text("Sunrise ↑ and sunset ↓ are approximate times on each city’s local date. Time differences include daylight saving. Pixel shift does not prevent OLED wear; intensity does not change hardware brightness.")
                }
                Section("Landscape layout") {
                    Picker("Clock position", selection: $landscapeLayout) {
                        Text("Clocks on left").tag(LandscapeLayout.clocksLeft.rawValue)
                        Text("Clocks on right").tag(LandscapeLayout.clocksRight.rawValue)
                        Text("Map only").tag(LandscapeLayout.mapOnly.rawValue)
                    }
                }
                Section("Map") {
                    Toggle("Civil twilight", isOn: $twilight)
                    Toggle("City markers", isOn: $showMarkers)
                    Toggle("Coastline outlines", isOn: $showCoastlines)
                    Toggle("Map legend", isOn: $showLegend)
                }
                Section("Cities") {
                    NavigationLink {
                        CitySelectionView(cityIDs: $cityIDs)
                    } label: {
                        HStack {
                            Text("Manage world clocks")
                            Spacer()
                            Text("\(cities.count)/8").foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    Text("StandBy offers NightWorld Map, Daylight and Clocks. Edit each widget directly for its colour and intensity. Daylight supports optional city markers; Clocks supports up to four cities when local time is hidden. Edit each widget’s automatic schedule independently. These settings apply only to the foreground app.")
                        .font(.footnote)
                    Text("NightWorld v0.5.0").font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("NightWorld")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showSettings = false }
                }
            }
        }
        .tint(DisplayPalette.night.ink)
        .preferredColorScheme(.dark)
    }

    private func hourPicker(_ title: String, selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            ForEach(0..<24, id: \.self) { hour in
                Text(String(format: "%02d:00", hour)).tag(hour)
            }
        }
    }

    private func intensitySlider(_ title: String, value: Binding<Double>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((value.wrappedValue * 100).rounded()))%")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                Slider(value: value, in: 0.1...1, step: 0.05)
                    .accessibilityLabel(title + " intensity")
                RoundedRectangle(cornerRadius: 4)
                    .fill(color.opacity(value.wrappedValue))
                    .frame(width: 34, height: 20)
                    .accessibilityHidden(true)
            }
        }
    }
}
