import Foundation

public struct City: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let latitude: Double
    public let longitude: Double
    public let zoneID: String
    public var zone: TimeZone { TimeZone(identifier: zoneID) ?? TimeZone(secondsFromGMT: 0)! }

    public func clock(at date: Date, twelveHour: Bool = false, showSeconds: Bool = false) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = twelveHour ? (showSeconds ? "h:mm:ss a" : "h:mm a") : (showSeconds ? "HH:mm:ss" : "HH:mm")
        return formatter.string(from: date)
    }

    public func dayOffset(at date: Date, relativeTo reference: TimeZone = .current) -> Int {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = reference
        var remote = local
        remote.timeZone = zone
        var utc = local
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let a = utc.date(from: local.dateComponents([.year, .month, .day], from: date))!
        let b = utc.date(from: remote.dateComponents([.year, .month, .day], from: date))!
        return utc.dateComponents([.day], from: a, to: b).day ?? 0
    }

    public static let catalog: [City] = [
        .init(id: "brisbane", name: "Brisbane", latitude: -27.47, longitude: 153.03, zoneID: "Australia/Brisbane"),
        .init(id: "london", name: "London", latitude: 51.51, longitude: -0.13, zoneID: "Europe/London"),
        .init(id: "new-york", name: "New York", latitude: 40.71, longitude: -74.01, zoneID: "America/New_York"),
        .init(id: "los-angeles", name: "Los Angeles", latitude: 34.05, longitude: -118.24, zoneID: "America/Los_Angeles"),
        .init(id: "tokyo", name: "Tokyo", latitude: 35.68, longitude: 139.69, zoneID: "Asia/Tokyo"),
        .init(id: "sydney", name: "Sydney", latitude: -33.87, longitude: 151.21, zoneID: "Australia/Sydney"),
        .init(id: "paris", name: "Paris", latitude: 48.86, longitude: 2.35, zoneID: "Europe/Paris"),
        .init(id: "singapore", name: "Singapore", latitude: 1.35, longitude: 103.82, zoneID: "Asia/Singapore"),
        .init(id: "dubai", name: "Dubai", latitude: 25.20, longitude: 55.27, zoneID: "Asia/Dubai"),
        .init(id: "auckland", name: "Auckland", latitude: -36.85, longitude: 174.76, zoneID: "Pacific/Auckland"),
        .init(id: "honolulu", name: "Honolulu", latitude: 21.31, longitude: -157.86, zoneID: "Pacific/Honolulu"),
        .init(id: "mumbai", name: "Mumbai", latitude: 19.08, longitude: 72.88, zoneID: "Asia/Kolkata"),
        .init(id: "cape-town", name: "Cape Town", latitude: -33.92, longitude: 18.42, zoneID: "Africa/Johannesburg"),
        .init(id: "melbourne", name: "Melbourne", latitude: -37.81, longitude: 144.96, zoneID: "Australia/Melbourne"),
        .init(id: "athens", name: "Athens", latitude: 37.98, longitude: 23.73, zoneID: "Europe/Athens"),
        .init(id: "rome", name: "Rome", latitude: 41.90, longitude: 12.50, zoneID: "Europe/Rome"),
        .init(id: "miami", name: "Miami", latitude: 25.76, longitude: -80.19, zoneID: "America/New_York"),
        .init(id: "denver", name: "Denver", latitude: 39.74, longitude: -104.99, zoneID: "America/Denver"),
        .init(id: "chicago", name: "Chicago", latitude: 41.88, longitude: -87.63, zoneID: "America/Chicago"),
        .init(id: "san-diego", name: "San Diego", latitude: 32.72, longitude: -117.16, zoneID: "America/Los_Angeles")
    ]
    public static let defaults = Array(catalog.prefix(4))
}
