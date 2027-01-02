import Foundation

/// Snapshot requests, not a guarantee of actual WidgetKit refresh cadence.
public enum WidgetSnapshotSchedule {
    public static func dates(from now: Date, intervalMinutes: Int, count: Int) -> [Date] {
        guard intervalMinutes > 0, count > 0 else { return [now] }
        let interval = Double(intervalMinutes) * 60
        let boundary = floor(now.timeIntervalSince1970 / interval) * interval
        return [now] + (1...count).map {
            Date(timeIntervalSince1970: boundary + Double($0) * interval)
        }
    }
}

public extension City {
    /// Preserve ordering, omit unknown/none entries, and show each city once.
    static func widgetSelection(ids: [String]) -> [City] {
        var seen = Set<String>()
        return ids.compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            return catalog.first { $0.id == id }
        }
    }

    static func clockWidgetSelection(ids: [String], showLocalClock: Bool) -> [City] {
        widgetSelection(ids: Array(ids.prefix(showLocalClock ? 3 : 4)))
    }
}

/// Widget modes are intentionally separate from foreground app settings.
public enum WidgetPaletteMode: String, CaseIterable, Sendable {
    case automatic, red, white, amber, cyan

    /// Automatic uses device local time, with configurable start hours (07:00–19:00 by default).
    /// WidgetKit may render snapshots later than requested.
    public func resolved(at date: Date, dayStartHour: Int = 7, nightStartHour: Int = 19,
                         calendar: Calendar = .current) -> WidgetPaletteMode {
        guard self == .automatic else { return self }
        let hour = calendar.component(.hour, from: date)
        let start = min(23, max(0, dayStartHour))
        let end = min(23, max(0, nightStartHour))
        guard start != end else { return .red }
        let day = start < end ? (hour >= start && hour < end) : (hour >= start || hour < end)
        return day ? .white : .red
    }
}

public enum WidgetIntensityLevel: String, CaseIterable, Sendable {
    case full, high, medium, low, minimum

    public var opacity: Double {
        switch self {
        case .full: return 1
        case .high: return 0.75
        case .medium: return 0.5
        case .low: return 0.25
        case .minimum: return 0.1
        }
    }
}
