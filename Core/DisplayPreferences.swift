import Foundation

/// Foreground display profile; schedules use the device's local clock, not a selected city.
public enum DisplayMode: String, CaseIterable, Sendable {
    case night, day, automatic

    public func usesDayPalette(at date: Date, dayStartHour: Int = 7,
                               nightStartHour: Int = 19,
                               calendar: Calendar = .current) -> Bool {
        switch self {
        case .night: return false
        case .day: return true
        case .automatic:
            return Self.isDay(hour: calendar.component(.hour, from: date),
                              dayStartHour: dayStartHour, nightStartHour: nightStartHour)
        }
    }

    /// Start hours are inclusive. If they match, prefer the night palette.
    public static func isDay(hour: Int, dayStartHour: Int, nightStartHour: Int) -> Bool {
        let start = min(23, max(0, dayStartHour))
        let end = min(23, max(0, nightStartHour))
        guard start != end else { return false }
        if start < end { return hour >= start && hour < end }
        return hour >= start || hour < end
    }
}

public struct DisplayShift: Equatable, Sendable {
    public let x: Int
    public let y: Int

    /// A small, nonanimated reposition every five minutes. This does not prevent OLED wear.
    public static func at(_ date: Date) -> DisplayShift {
        let positions = [
            DisplayShift(x: 0, y: 0), DisplayShift(x: 3, y: 0),
            DisplayShift(x: 3, y: 3), DisplayShift(x: 0, y: 3),
            DisplayShift(x: -3, y: 3), DisplayShift(x: -3, y: 0),
            DisplayShift(x: -3, y: -3), DisplayShift(x: 0, y: -3),
            DisplayShift(x: 3, y: -3)
        ]
        let slot = Int(floor(date.timeIntervalSince1970 / 300))
        return positions[(slot % positions.count + positions.count) % positions.count]
    }
}
