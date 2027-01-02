import SwiftUI

enum NightPalette {
    static let ink = Color(red: 0.86, green: 0.24, blue: 0.19)
    static let muted = Color(red: 0.59, green: 0.19, blue: 0.15)
    static let bright = Color(red: 1.0, green: 0.40, blue: 0.31)
    static let nightLand = Color(red: 0.18, green: 0.045, blue: 0.035)
    static let twilightLand = Color(red: 0.39, green: 0.09, blue: 0.065)
    static let dayLand = Color(red: 0.68, green: 0.19, blue: 0.13)
}

private enum LandData {
    // [polygon][ring][coordinate][longitude, latitude]. Each target bundles its own copy.
    static let polygons: [[[[Double]]]] = {
        guard let url = Bundle.main.url(forResource: "land", withExtension: "json"),
              let bytes = try? Data(contentsOf: url),
              let data = try? JSONDecoder().decode([[[[Double]]]].self, from: bytes) else { return [] }
        return data
    }()
}

struct WorldMapView: View {
    let date: Date
    let cities: [City]
    var twilight = true
    var compact = false

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            let solar = SolarPosition(date: date)
            let stroke = max(0.35, size.width / 900)
            func point(_ longitude: Double, _ latitude: Double) -> CGPoint {
                CGPoint(x: size.width * CGFloat((longitude + 180) / 360),
                        y: size.height * CGFloat((90 - latitude) / 180))
            }
            let outline = Path { path in
                for polygon in LandData.polygons {
                    for ring in polygon {
                        guard let first = ring.first, first.count == 2 else { continue }
                        path.move(to: point(first[0], first[1]))
                        for coordinate in ring.dropFirst() where coordinate.count == 2 {
                            path.addLine(to: point(coordinate[0], coordinate[1]))
                        }
                        path.closeSubpath()
                    }
                }
            }

            // Generate the illumination shape from latitude bands. Adjacent bands
            // share exact endpoints, so antimeridian splits and polar regions stay valid.
            func lightMask(threshold: Double) -> Path {
                let rows = max(90, min(360, Int(size.height * 2)))
                let step = size.height / CGFloat(rows)
                return Path { path in
                    for row in 0..<rows {
                        let latitude = 90 - (Double(row) + 0.5) * 180 / Double(rows)
                        for interval in solar.illuminatedIntervals(latitude: latitude, threshold: threshold) {
                            let x0 = point(interval.lowerBound, latitude).x
                            let x1 = point(interval.upperBound, latitude).x
                            path.addRect(CGRect(x: x0, y: CGFloat(row) * step,
                                width: x1 - x0, height: step + 0.25))
                        }
                    }
                }
            }

            let day = lightMask(threshold: 0)
            let dusk = twilight ? lightMask(threshold: -6) : day
            context.fill(Path(bounds), with: .color(.black))
            // Subtle ocean tint distinguishes the sunlit hemisphere even over water.
            if twilight {
                context.fill(dusk, with: .color(NightPalette.twilightLand.opacity(0.12)))
            }
            context.fill(day, with: .color(NightPalette.dayLand.opacity(0.12)))
            var grid = Path()
            for lon in stride(from: -150.0, through: 150, by: 30) {
                grid.move(to: point(lon, -90)); grid.addLine(to: point(lon, 90))
            }
            for lat in stride(from: -60.0, through: 60, by: 30) {
                grid.move(to: point(-180, lat)); grid.addLine(to: point(180, lat))
            }
            context.stroke(grid, with: .color(NightPalette.muted.opacity(0.20)), lineWidth: stroke)
            context.fill(outline, with: .color(NightPalette.nightLand), style: FillStyle(eoFill: true))
            var land = context
            land.clip(to: outline, style: FillStyle(eoFill: true))
            if twilight { land.fill(dusk, with: .color(NightPalette.twilightLand)) }
            land.fill(day, with: .color(NightPalette.dayLand))
            context.stroke(outline, with: .color(NightPalette.muted.opacity(0.66)), lineWidth: stroke)

            for city in cities {
                let p = point(city.longitude, city.latitude)
                let r: CGFloat = compact ? 1.6 : 3.2
                context.fill(Path(ellipseIn: CGRect(x: p.x-r, y: p.y-r, width: 2*r, height: 2*r)),
                             with: .color(NightPalette.bright))
                if !compact {
                    context.stroke(Path(ellipseIn: CGRect(x: p.x-r*1.9, y: p.y-r*1.9, width: r*3.8, height: r*3.8)),
                                   with: .color(NightPalette.bright.opacity(0.5)), lineWidth: 0.8)
                }
            }
        }
        .aspectRatio(2, contentMode: .fit)
        .accessibilityLabel("World map showing daylight, civil twilight and night")
        .accessibilityValue("Sun directly overhead near latitude \(Int(SolarPosition(date: date).declination)) degrees")
    }
}

struct LocalClock: View {
    let date: Date
    let twelveHour: Bool
    var body: some View {
        Text(formatted)
            .font(.system(size: 66, weight: .light, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.35)
            .foregroundStyle(NightPalette.ink)
            .accessibilityLabel("Local time \(formatted)")
    }
    private var formatted: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = twelveHour ? "h:mm a" : "HH:mm"
        return formatter.string(from: date)
    }
}
