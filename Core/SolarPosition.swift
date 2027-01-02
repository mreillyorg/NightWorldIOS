import Foundation

/// Approximate apparent geocentric solar position using Julian centuries
/// and the NOAA/Meeus solar-coordinate equations (degrees, UTC).
public struct SolarPosition: Equatable, Sendable {
    public let declination: Double
    public let subsolarLongitude: Double

    public init(declination: Double, subsolarLongitude: Double) {
        self.declination = declination
        self.subsolarLongitude = Self.wrap180(subsolarLongitude)
    }

    public init(date: Date) {
        let jd = date.timeIntervalSince1970 / 86400 + 2440587.5
        let t = (jd - 2451545.0) / 36525
        let l = Self.wrap360(280.46646 + t * (36000.76983 + 0.0003032 * t))
        let m = Self.wrap360(357.52911 + t * (35999.05029 - 0.0001537 * t))
        let e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
        let mr = Self.rad(m)
        let c = sin(mr) * (1.914602 - t * (0.004817 + 0.000014 * t))
            + sin(2 * mr) * (0.019993 - 0.000101 * t) + sin(3 * mr) * 0.000289
        let omega = Self.rad(125.04 - 1934.136 * t)
        let lambda = Self.rad(l + c - 0.00569 - 0.00478 * sin(omega))
        let seconds = 21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))
        let eps = Self.rad(23 + (26 + seconds / 60) / 60 + 0.00256 * cos(omega))
        let y = pow(tan(eps / 2), 2)
        let lr = Self.rad(l)
        let equation = 4 * Self.deg(
            y * sin(2 * lr) - 2 * e * sin(mr)
            + 4 * e * y * sin(mr) * cos(2 * lr)
            - 0.5 * y * y * sin(4 * lr) - 1.25 * e * e * sin(2 * mr)
        )
        let utcMinutes = (date.timeIntervalSince1970.truncatingRemainder(dividingBy: 86400) + 86400)
            .truncatingRemainder(dividingBy: 86400) / 60
        declination = Self.deg(asin(sin(eps) * sin(lambda)))
        subsolarLongitude = Self.wrap180(180 - (utcMinutes + equation) / 4)
    }

    public func altitude(latitude: Double, longitude: Double) -> Double {
        let p = Self.rad(latitude), d = Self.rad(declination)
        let h = Self.rad(longitude - subsolarLongitude)
        let dot = sin(p) * sin(d) + cos(p) * cos(d) * cos(h)
        return Self.deg(asin(max(-1, min(1, dot))))
    }

    /// Longitude intervals where solar altitude >= threshold, clipped at the antimeridian.
    public func illuminatedIntervals(latitude: Double, threshold: Double = 0) -> [ClosedRange<Double>] {
        let p = Self.rad(latitude), d = Self.rad(declination)
        let a = sin(p) * sin(d), b = cos(p) * cos(d), target = sin(Self.rad(threshold))
        if abs(b) < 1e-12 { return a >= target ? [-180...180] : [] }
        let x = (target - a) / b
        if x <= -1 { return [-180...180] }
        if x >= 1 { return [] }
        let width = Self.deg(acos(x))
        let lo = subsolarLongitude - width, hi = subsolarLongitude + width
        return [-360.0, 0.0, 360.0].compactMap { offset in
            let start = max(-180, lo + offset), end = min(180, hi + offset)
            return start < end ? start...end : nil
        }.sorted { $0.lowerBound < $1.lowerBound }
    }

    public static func wrap180(_ degrees: Double) -> Double { wrap360(degrees + 180) - 180 }
    static func wrap360(_ degrees: Double) -> Double {
        (degrees.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }
    static func rad(_ degrees: Double) -> Double { degrees * .pi / 180 }
    static func deg(_ radians: Double) -> Double { radians * 180 / .pi }
}
