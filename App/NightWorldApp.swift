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
    @AppStorage("landscapeLayout") private var landscapeLayout = LandscapeLayout.clocksLeft.rawValue
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    private var selected: [String] { cityIDs.split(separator: ",").map(String.init) }
    private var cities: [City] {
        selected.prefix(4).compactMap { id in City.catalog.first { $0.id == id } }
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: 5)) { timeline in
                let date = timeline.date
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
                        let clocks = clockPanel(date: date, palette: palette,
                                                mainSize: 65, citySize: 24, compact: geometry.size.height < 330)
                            .frame(width: min(285, max(185, geometry.size.width * 0.32)))
                            .opacity(clockIntensity)
                        let map = mapPanel(date: date, palette: palette)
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
                                    LocalClock(date: date, twelveHour: twelveHour, palette: palette, fontSize: 74)
                                    dateLabel(date, palette: palette)
                                }
                                .padding(.trailing, 42)
                                .opacity(clockIntensity)
                                mapPanel(date: date, palette: palette)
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
        VStack(alignment: .leading, spacing: compact ? 3 : 6) {
            LocalClock(date: date, twelveHour: twelveHour, palette: palette,
                       fontSize: compact ? mainSize - 10 : mainSize)
            dateLabel(date, palette: palette)
            Spacer(minLength: 8)
            ForEach(cities) { city in
                cityRow(city, date: date, palette: palette, size: compact ? citySize - 3 : citySize)
            }
            Spacer(minLength: 0)
        }
    }

    private func cityRow(_ city: City, date: Date, palette: DisplayPalette, size: CGFloat) -> some View {
        let dayOffset = city.dayOffset(at: date)
        let dayDescription = dayOffset > 0 ? "+\(dayOffset)d" : "\(dayOffset)d"
        return HStack(spacing: 5) {
            VStack(alignment: .leading, spacing: 1) {
                Text(city.name)
                    .font(.system(size: size * 0.69, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if dayOffset != 0 {
                    Text(dayDescription)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.muted)
                }
            }
            Spacer(minLength: 4)
            Text(city.clock(at: date, twelveHour: twelveHour))
                .font(.system(size: size, weight: .medium, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .layoutPriority(1)
        }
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
                    Toggle("Keep screen awake", isOn: $keepAwake)
                    Toggle("Subtle pixel shift", isOn: $pixelShift)
                } header: {
                    Text("Clock")
                } footer: {
                    Text("Pixel shift moves the foreground display a few points every five minutes. It does not prevent OLED wear. Intensity controls do not change hardware brightness.")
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
                Section("Cities · up to four") {
                    ForEach(City.catalog.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }) { city in
                        let active = selected.contains(city.id)
                        Button {
                            var list = selected
                            if active { list.removeAll { $0 == city.id } }
                            else if list.count < 4 { list.append(city.id) }
                            cityIDs = list.joined(separator: ",")
                        } label: {
                            HStack {
                                Text(city.name).foregroundStyle(.primary)
                                Spacer()
                                if active { Image(systemName: "checkmark").foregroundStyle(DisplayPalette.night.ink) }
                            }
                        }
                        .disabled(!active && selected.count >= 4)
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
                Section {
                    Text("StandBy offers NightWorld Map, Daylight and Clocks. Edit each widget directly for its colour and intensity. Daylight supports optional city markers; Clocks supports city and time format choices. These settings apply only to the foreground app.")
                        .font(.footnote)
                    Text("NightWorld v0.4.1").font(.footnote).foregroundStyle(.secondary)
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
