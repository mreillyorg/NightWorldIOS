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
