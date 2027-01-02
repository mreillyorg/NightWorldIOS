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
}

/// Widget modes are intentionally separate from foreground app settings.
public enum WidgetPaletteMode: String, CaseIterable, Sendable {
    case automatic, red, white, amber, cyan

    /// Automatic uses device local time: white from 07:00 up to 19:00, red otherwise.
    /// WidgetKit may render snapshots later than requested.
    public func resolved(at date: Date, calendar: Calendar = .current) -> WidgetPaletteMode {
        guard self == .automatic else { return self }
        let hour = calendar.component(.hour, from: date)
        return (7..<19).contains(hour) ? .white : .red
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
