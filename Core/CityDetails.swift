import Foundation

/// Match the map's geometric daylight and civil-twilight thresholds.
public enum CitySolarPhase: String, CaseIterable, Equatable, Sendable {
    case day, twilight, night

    public init(altitude: Double) {
        self = altitude >= 0 ? .day : (altitude >= -6 ? .twilight : .night)
    }
}

public extension City {
    func solarPhase(at date: Date) -> CitySolarPhase {
        CitySolarPhase(altitude: SolarPosition(date: date).altitude(latitude: latitude, longitude: longitude))
    }

    /// Difference between actual UTC offsets at the instant, not clock-face subtraction.
    /// This includes daylight saving and fractional hour offsets.
    func timeDifferenceMinutes(at date: Date, relativeTo reference: TimeZone = .current) -> Int {
        (zone.secondsFromGMT(for: date) - reference.secondsFromGMT(for: date)) / 60
    }

    func timeDifferenceLabel(at date: Date, relativeTo reference: TimeZone = .current) -> String {
        let minutes = timeDifferenceMinutes(at: date, relativeTo: reference)
        guard minutes != 0 else { return "0h" }
        let sign = minutes < 0 ? "−" : "+"
        let magnitude = abs(minutes)
        let hours = magnitude / 60
        let remainder = magnitude % 60
        if hours == 0 { return "\(sign)\(remainder)m" }
        return remainder == 0 ? "\(sign)\(hours)h" : "\(sign)\(hours)h\(remainder)m"
    }

    var localCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}

public enum SunEventState: String, Equatable, Sendable {
    case normal, sunriseOnly, sunsetOnly, alwaysAbove, alwaysBelow, unavailable
}

/// Approximate apparent sunrise and sunset for the city's own local calendar day.
/// Uses the -0.833° standard horizon and the existing solar-position model.
/// Actual events depend on terrain, observer height, atmospheric conditions, etc.
public struct DailySunEvents: Equatable, Sendable {
    public let sunrise: Date?
    public let sunset: Date?
    public let state: SunEventState

    public static func calculate(for date: Date, city: City) -> DailySunEvents {
        guard let interval = city.localCalendar.dateInterval(of: .day, for: date) else {
            return DailySunEvents(sunrise: nil, sunset: nil, state: .unavailable)
        }
        let start = interval.start, end = interval.end
        let threshold = -0.833
        func altitude(_ instant: Date) -> Double {
            SolarPosition(date: instant).altitude(latitude: city.latitude, longitude: city.longitude) - threshold
        }
        func refine(_ low: Date, _ high: Date, lowIsAbove: Bool) -> Date {
            var a = low, b = high
            // Bisection of a bracketed crossing; sub-second numerical precision
            // does not imply sub-second observed sunrise accuracy.
            for _ in 0..<20 {
                let midpoint = a.addingTimeInterval(b.timeIntervalSince(a) / 2)
                if (altitude(midpoint) >= 0) == lowIsAbove { a = midpoint } else { b = midpoint }
            }
            return a.addingTimeInterval(b.timeIntervalSince(a) / 2)
        }

        // Step through the actual local-day interval in UTC, so DST 23/25-hour days
        // and half-hour/quarter-hour offsets do not shift the local date boundaries.
        // The 5-minute sampling grid may miss a very brief grazing event at extreme latitudes.
        var rise: Date?, set: Date?
        var previous = start
        var above = altitude(previous) >= 0
        let initiallyAbove = above
        while previous < end {
            let next = min(previous.addingTimeInterval(300), end)
            let nextAbove = altitude(next) >= 0
            if above != nextAbove {
                let crossing = refine(previous, next, lowIsAbove: above)
                if crossing < end {
                    if nextAbove && rise == nil { rise = crossing }
                    if !nextAbove && set == nil { set = crossing }
                }
            }
            previous = next
            above = nextAbove
        }
        let state: SunEventState
        switch (rise, set) {
        case (.some(_), .some(_)): state = .normal
        case (.some(_), nil): state = .sunriseOnly
        case (nil, .some(_)): state = .sunsetOnly
        case (nil, nil): state = initiallyAbove ? .alwaysAbove : .alwaysBelow
        }
        return DailySunEvents(sunrise: rise, sunset: set, state: state)
    }

    public func compactLabel(for city: City, twelveHour: Bool = false) -> String {
        switch state {
        case .alwaysAbove: return "Sun above horizon"
        case .alwaysBelow: return "Sun below horizon"
        case .unavailable: return "Sun times unavailable"
        default:
            let above = sunrise.map { city.clock(at: $0, twelveHour: twelveHour) } ?? "—"
            let below = sunset.map { city.clock(at: $0, twelveHour: twelveHour) } ?? "—"
            return "↑ \(above)  ↓ \(below)"
        }
    }
}
