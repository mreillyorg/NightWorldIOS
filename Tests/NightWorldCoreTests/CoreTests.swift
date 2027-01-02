import Foundation
import XCTest
@testable import NightWorldCore

final class CoreTests: XCTestCase {
    private func date(_ value: String) -> Date { ISO8601DateFormatter().date(from: value)! }

    func testEquinoxAndSolstices() {
        let equinox = SolarPosition(date: date("2025-03-20T09:01:00Z"))
        XCTAssertEqual(equinox.declination, 0, accuracy: 0.1)
        let june = SolarPosition(date: date("2025-06-21T02:42:00Z"))
        XCTAssertEqual(june.declination, 23.44, accuracy: 0.1)
        let december = SolarPosition(date: date("2025-12-21T15:03:00Z"))
        XCTAssertEqual(december.declination, -23.44, accuracy: 0.1)
        XCTAssertGreaterThan(june.altitude(latitude: 90, longitude: 0), 23)
        XCTAssertLessThan(june.altitude(latitude: -90, longitude: 0), -23)
    }

    func testSubsolarAndAntipodal() {
        let solar = SolarPosition(date: date("2025-03-20T12:00:00Z"))
        XCTAssertEqual(solar.subsolarLongitude, 1.85, accuracy: 0.25)
        XCTAssertEqual(solar.altitude(latitude: solar.declination, longitude: solar.subsolarLongitude), 90, accuracy: 0.0001)
        XCTAssertEqual(solar.altitude(latitude: -solar.declination, longitude: solar.subsolarLongitude + 180), -90, accuracy: 0.0001)
    }

    func testAntimeridianAndPolarDay() {
        let sun = SolarPosition(declination: 23.44, subsolarLongitude: 175)
        let bands = sun.illuminatedIntervals(latitude: 0)
        XCTAssertEqual(bands, [-180 ... -95, 85 ... 180])
        XCTAssertEqual(sun.illuminatedIntervals(latitude: 85), [-180...180])
        XCTAssertTrue(sun.illuminatedIntervals(latitude: -85).isEmpty)
    }

    func testIntervalsAgreeWithAltitude() {
        for d in [-23.44, 0, 23.44] {
            let sun = SolarPosition(declination: d, subsolarLongitude: -165)
            for lat in stride(from: -90.0, through: 90, by: 5) {
                for threshold in [-6.0, 0] {
                    let bands = sun.illuminatedIntervals(latitude: lat, threshold: threshold)
                    for lon in stride(from: -179.0, through: 179, by: 7) {
                        let alt = sun.altitude(latitude: lat, longitude: lon)
                        if abs(alt - threshold) > 0.0001 {
                            XCTAssertEqual(bands.contains { $0.contains(lon) }, alt >= threshold)
                        }
                    }
                }
            }
        }
    }

    func testTimeZonesAndDateOffset() {
        let b = City.catalog.first { $0.id == "brisbane" }!
        let l = City.catalog.first { $0.id == "london" }!
        let january = date("2025-01-15T16:30:00Z")
        let july = date("2025-07-15T16:30:00Z")
        XCTAssertEqual(b.clock(at: january), "02:30")
        XCTAssertEqual(b.clock(at: july), "02:30")
        XCTAssertEqual(l.clock(at: january), "16:30")
        XCTAssertEqual(l.clock(at: july), "17:30")
        XCTAssertEqual(b.dayOffset(at: january, relativeTo: l.zone), 1)
        XCTAssertEqual(l.dayOffset(at: january, relativeTo: b.zone), -1)
        XCTAssertTrue(City.catalog.allSatisfy { TimeZone(identifier: $0.zoneID) != nil })
    }
}
