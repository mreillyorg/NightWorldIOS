import SwiftUI
import UIKit

@main
struct NightWorldApp: App {
    var body: some Scene {
        WindowGroup { BedsideClockView() }
    }
}

struct BedsideClockView: View {
    @AppStorage("cityIDs") private var cityIDs = City.defaults.map(\.id).joined(separator: ",")
    @AppStorage("twelveHour") private var twelveHour = false
    @AppStorage("twilight") private var twilight = true
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("intensity") private var intensity = 0.82
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    private var cities: [City] {
        cityIDs.split(separator: ",").compactMap { id in City.catalog.first { $0.id == String(id) } }
    }

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.periodic(from: .now, by: 5)) { timeline in
                let landscape = geometry.size.width > geometry.size.height
                Group {
                    if landscape {
                        HStack(spacing: 24) {
                            VStack(alignment: .leading, spacing: 4) {
                                LocalClock(date: timeline.date, twelveHour: twelveHour)
                                Text(timeline.date, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                                    .font(.system(size: 15, weight: .medium, design: .rounded))
                                    .foregroundStyle(NightPalette.muted)
                                Spacer(minLength: 8)
                                ForEach(cities) { city in cityRow(city, at: timeline.date) }
                            }
                            .frame(width: min(geometry.size.width * 0.29, 270))
                            VStack(spacing: 10) {
                                WorldMapView(date: timeline.date, cities: cities, twilight: twilight)
                                legend
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            LocalClock(date: timeline.date, twelveHour: twelveHour)
                            Text(timeline.date, format: .dateTime.weekday(.wide).month(.wide).day())
                                .foregroundStyle(NightPalette.muted)
                            WorldMapView(date: timeline.date, cities: cities, twilight: twilight)
                            legend
                            ForEach(cities) { city in cityRow(city, at: timeline.date) }
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(20)
                .padding(.trailing, landscape ? 28 : 0)
                .opacity(intensity)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .overlay(alignment: .topTrailing) {
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 19))
                        .foregroundStyle(NightPalette.muted)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Settings")
            }
        }
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $showSettings) {
            SettingsView(cityIDs: $cityIDs, twelveHour: $twelveHour, twilight: $twilight,
                         keepAwake: $keepAwake, intensity: $intensity)
        }
        .onAppear { updateIdleTimer() }
        .onChange(of: keepAwake) { _, _ in updateIdleTimer() }
        .onChange(of: scenePhase) { _, _ in updateIdleTimer() }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = keepAwake && scenePhase == .active
    }

    private var legend: some View {
        HStack(spacing: 12) {
            legendItem("Day", color: NightPalette.dayLand)
            if twilight { legendItem("Twilight", color: NightPalette.twilightLand) }
            legendItem("Night", color: NightPalette.nightLand)
        }
        .frame(maxWidth: .infinity)
    }

    private func legendItem(_ name: String, color: Color) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 12, height: 8)
            Text(name).font(.caption2).foregroundStyle(NightPalette.muted)
        }
    }

    private func cityRow(_ city: City, at date: Date) -> some View {
        HStack(spacing: 6) {
            let offset = city.dayOffset(at: date)
            Text(city.name).font(.system(size: 15, weight: .medium)).lineLimit(1)
            if offset != 0 {
                Text(offset > 0 ? "+\(offset)d" : "\(offset)d")
                    .font(.caption2).foregroundStyle(NightPalette.muted)
            }
            Spacer(minLength: 4)
            Text(city.clock(at: date, twelveHour: twelveHour))
                .font(.system(size: 18, weight: .regular, design: .rounded))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
        }
        .foregroundStyle(NightPalette.ink)
    }
}

struct SettingsView: View {
    @Binding var cityIDs: String
    @Binding var twelveHour: Bool
    @Binding var twilight: Bool
    @Binding var keepAwake: Bool
    @Binding var intensity: Double
    @Environment(\.dismiss) private var dismiss

    private var selected: [String] { cityIDs.split(separator: ",").map(String.init) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Clock") {
                    Toggle("12-hour time", isOn: $twelveHour)
                    Toggle("Civil twilight", isOn: $twilight)
                    Toggle("Keep screen awake", isOn: $keepAwake)
                    VStack(alignment: .leading) {
                        Text("Display intensity")
                        Slider(value: $intensity, in: 0.25...1)
                    }
                }
                Section("Cities · up to four") {
                    ForEach(City.catalog) { city in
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
                                if active { Image(systemName: "checkmark").foregroundStyle(NightPalette.ink) }
                            }
                        }
                        .disabled(!active && selected.count >= 4)
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
                Section {
                    Text("These settings apply to the bedside app. The initial StandBy widget has a fixed city set and theme.")
                }
            }
            .navigationTitle("NightWorld")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .tint(NightPalette.ink)
        .preferredColorScheme(.dark)
    }
}
