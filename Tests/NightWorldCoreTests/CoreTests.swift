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

    func testAutomaticDayNightProfile() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Brisbane")!
        let morning = date("2027-01-01T21:00:00Z") // 07:00 AEST
        let evening = date("2027-01-02T09:00:00Z") // 19:00 AEST
        XCTAssertTrue(DisplayMode.automatic.usesDayPalette(at: morning, calendar: calendar))
        XCTAssertFalse(DisplayMode.automatic.usesDayPalette(at: evening, calendar: calendar))
        XCTAssertFalse(DisplayMode.automatic.usesDayPalette(at: morning.addingTimeInterval(-1), calendar: calendar))
        XCTAssertTrue(DisplayMode.automatic.usesDayPalette(at: evening.addingTimeInterval(-1), calendar: calendar))
        XCTAssertTrue(DisplayMode.day.usesDayPalette(at: evening, calendar: calendar))
        XCTAssertFalse(DisplayMode.night.usesDayPalette(at: morning, calendar: calendar))
        XCTAssertTrue(DisplayMode.isDay(hour: 23, dayStartHour: 20, nightStartHour: 6))
        XCTAssertTrue(DisplayMode.isDay(hour: 4, dayStartHour: 20, nightStartHour: 6))
        XCTAssertFalse(DisplayMode.isDay(hour: 6, dayStartHour: 20, nightStartHour: 6))
        XCTAssertFalse(DisplayMode.isDay(hour: 12, dayStartHour: 20, nightStartHour: 6))
        XCTAssertFalse(DisplayMode.isDay(hour: 7, dayStartHour: 7, nightStartHour: 7))
    }

    func testPixelShiftIsSmallAndPeriodic() {
        let start = Date(timeIntervalSince1970: 0)
        let initial = DisplayShift.at(start)
        XCTAssertEqual(initial, DisplayShift.at(start.addingTimeInterval(299)))
        XCTAssertNotEqual(initial, DisplayShift.at(start.addingTimeInterval(300)))
        XCTAssertEqual(initial, DisplayShift.at(start.addingTimeInterval(9 * 300)))
        for slot in -9...18 {
            let shift = DisplayShift.at(start.addingTimeInterval(Double(slot * 300)))
            XCTAssertLessThanOrEqual(abs(shift.x), 3)
            XCTAssertLessThanOrEqual(abs(shift.y), 3)
        }
    }

    func testWidgetSnapshotSchedule() {
        let now = date("2027-01-02T05:20:42Z")
        let clockDates = WidgetSnapshotSchedule.dates(from: now, intervalMinutes: 1, count: 120)
        XCTAssertEqual(clockDates.count, 121)
        XCTAssertEqual(clockDates.first, now)
        XCTAssertEqual(clockDates[1], date("2027-01-02T05:21:00Z"))
        XCTAssertEqual(clockDates.last, date("2027-01-02T07:20:00Z"))
        let mapDates = WidgetSnapshotSchedule.dates(from: now, intervalMinutes: 10, count: 36)
        XCTAssertEqual(mapDates.count, 37)
        XCTAssertEqual(mapDates[1], date("2027-01-02T05:30:00Z"))
        XCTAssertEqual(mapDates.last, date("2027-01-02T11:20:00Z"))
        XCTAssertEqual(WidgetSnapshotSchedule.dates(from: now, intervalMinutes: 0, count: 1), [now])
        XCTAssertEqual(WidgetSnapshotSchedule.dates(from: now, intervalMinutes: 1, count: 0), [now])
    }

    func testWidgetCitySelection() {
        XCTAssertEqual(City.widgetSelection(ids: ["london", "none", "new-york", "london", "unknown"]).map(\.id),
                       ["london", "new-york"])
        XCTAssertTrue(City.widgetSelection(ids: ["none"]).isEmpty)
    }

    func testWidgetAutomaticPaletteUsesLocalTime() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Brisbane")!
        let morning = date("2027-01-01T21:00:00Z")
        let evening = date("2027-01-02T09:00:00Z")
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: morning, calendar: calendar), .white)
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: morning.addingTimeInterval(-1), calendar: calendar), .red)
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: evening, calendar: calendar), .red)
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: evening.addingTimeInterval(-1), calendar: calendar), .white)
        for choice in [WidgetPaletteMode.red, .white, .amber, .cyan] {
            XCTAssertEqual(choice.resolved(at: morning, calendar: calendar), choice)
            XCTAssertEqual(choice.resolved(at: evening, calendar: calendar), choice)
        }
    }

    func testWidgetIntensityLevels() {
        XCTAssertEqual(WidgetIntensityLevel.allCases.map(\.opacity), [1, 0.75, 0.5, 0.25, 0.1])
    }

    func testWidgetMarkerSelectionSupportsFourCities() {
        let markers = City.widgetSelection(ids: ["brisbane", "london", "new-york", "los-angeles"])
        XCTAssertEqual(markers.map(\.id), ["brisbane", "london", "new-york", "los-angeles"])
        XCTAssertEqual(City.widgetSelection(ids: ["brisbane", "brisbane", "none", "tokyo"]).map(\.id),
                       ["brisbane", "tokyo"])
    }

    func testExpandedCityCatalogueAndSeasonalOffsets() {
        XCTAssertEqual(City.catalog.count, 20)
        XCTAssertEqual(Set(City.catalog.map(\.id)).count, City.catalog.count)
        XCTAssertEqual(City.defaults.map(\.id), ["brisbane", "london", "new-york", "los-angeles"])
        let january = date("2027-01-15T12:00:00Z")
        let july = date("2027-07-15T12:00:00Z")
        let expected: [(String, String, String, String)] = [
            ("melbourne", "Australia/Melbourne", "23:00", "22:00"),
            ("athens", "Europe/Athens", "14:00", "15:00"),
            ("rome", "Europe/Rome", "13:00", "14:00"),
            ("paris", "Europe/Paris", "13:00", "14:00"),
            ("miami", "America/New_York", "07:00", "08:00"),
            ("denver", "America/Denver", "05:00", "06:00"),
            ("singapore", "Asia/Singapore", "20:00", "20:00"),
            ("chicago", "America/Chicago", "06:00", "07:00"),
            ("san-diego", "America/Los_Angeles", "04:00", "05:00")
        ]
        for (id, zone, winter, summer) in expected {
            guard let city = City.catalog.first(where: { $0.id == id }) else {
                XCTFail("Missing city \(id)")
                continue
            }
            XCTAssertEqual(city.zoneID, zone)
            XCTAssertEqual(city.clock(at: january), winter)
            XCTAssertEqual(city.clock(at: july), summer)
        }
    }

    func testClockSecondsAndTimeDifference() {
        let brisbane = City.catalog.first { $0.id == "brisbane" }!
        let melbourne = City.catalog.first { $0.id == "melbourne" }!
        let mumbai = City.catalog.first { $0.id == "mumbai" }!
        let january = date("2027-01-15T12:00:42Z")
        let july = date("2027-07-15T12:00:42Z")
        XCTAssertEqual(brisbane.clock(at: january, showSeconds: true), "22:00:42")
        XCTAssertEqual(brisbane.clock(at: january, twelveHour: true, showSeconds: true), "10:00:42 PM")
        XCTAssertEqual(melbourne.timeDifferenceLabel(at: january, relativeTo: brisbane.zone), "+1h")
        XCTAssertEqual(melbourne.timeDifferenceLabel(at: july, relativeTo: brisbane.zone), "0h")
        XCTAssertEqual(mumbai.timeDifferenceMinutes(at: january, relativeTo: brisbane.zone), -270)
        XCTAssertEqual(mumbai.timeDifferenceLabel(at: january, relativeTo: brisbane.zone), "−4h30m")
        XCTAssertEqual(brisbane.timeDifferenceLabel(at: january, relativeTo: mumbai.zone), "+4h30m")
    }

    func testSolarPhaseBoundaries() {
        XCTAssertEqual(CitySolarPhase(altitude: 0), .day)
        XCTAssertEqual(CitySolarPhase(altitude: -0.01), .twilight)
        XCTAssertEqual(CitySolarPhase(altitude: -6), .twilight)
        XCTAssertEqual(CitySolarPhase(altitude: -6.01), .night)
    }

    func testSunEventsUseCityLocalDateAndHorizon() throws {
        let brisbane = City.catalog.first { $0.id == "brisbane" }!
        let instant = date("2027-01-14T20:00:00Z") // January 15 in Brisbane
        let events = DailySunEvents.calculate(for: instant, city: brisbane)
        XCTAssertEqual(events.state, .normal)
        let rise = try XCTUnwrap(events.sunrise)
        let set = try XCTUnwrap(events.sunset)
        XCTAssertLessThan(rise, set)
        let referenceDay = brisbane.localCalendar.startOfDay(for: instant)
        XCTAssertEqual(brisbane.localCalendar.startOfDay(for: rise), referenceDay)
        XCTAssertEqual(brisbane.localCalendar.startOfDay(for: set), referenceDay)
        XCTAssertEqual(SolarPosition(date: rise).altitude(latitude: brisbane.latitude, longitude: brisbane.longitude),
                       -0.833, accuracy: 0.005)
        XCTAssertEqual(SolarPosition(date: set).altitude(latitude: brisbane.latitude, longitude: brisbane.longitude),
                       -0.833, accuracy: 0.005)
        XCTAssertEqual(DailySunEvents.calculate(for: set, city: brisbane), events)
        let riseHour = brisbane.localCalendar.component(.hour, from: rise)
        let setHour = brisbane.localCalendar.component(.hour, from: set)
        XCTAssertTrue((4...5).contains(riseHour))
        XCTAssertTrue((18...19).contains(setHour))
    }

    func testPolarAndDSTSunEvents() throws {
        let tromso = City(id: "tromso", name: "Tromsø", latitude: 69.65, longitude: 18.96, zoneID: "Europe/Oslo")
        let summer = DailySunEvents.calculate(for: date("2027-06-21T12:00:00Z"), city: tromso)
        let winter = DailySunEvents.calculate(for: date("2027-12-21T12:00:00Z"), city: tromso)
        XCTAssertEqual(summer.state, .alwaysAbove)
        XCTAssertNil(summer.sunrise)
        XCTAssertNil(summer.sunset)
        XCTAssertEqual(winter.state, .alwaysBelow)
        XCTAssertNil(winter.sunrise)
        XCTAssertNil(winter.sunset)
        let denver = City.catalog.first { $0.id == "denver" }!
        for (stamp, hours) in [("2027-03-14T12:00:00Z", 23), ("2027-11-07T12:00:00Z", 25)] {
            let at = date(stamp)
            let interval = try XCTUnwrap(denver.localCalendar.dateInterval(of: .day, for: at))
            XCTAssertEqual(interval.duration, Double(hours * 3600))
            let events = DailySunEvents.calculate(for: at, city: denver)
            XCTAssertEqual(events.state, .normal)
            XCTAssertTrue(interval.contains(try XCTUnwrap(events.sunrise)))
            XCTAssertTrue(interval.contains(try XCTUnwrap(events.sunset)))
        }
    }

    func testWidgetCustomScheduleAndFourthCity() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Brisbane")!
        let at = date("2027-01-02T09:00:00Z") // 19:00 local
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: at, dayStartHour: 18, nightStartHour: 6,
                                                           calendar: calendar), .white)
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: at, dayStartHour: 6, nightStartHour: 18,
                                                           calendar: calendar), .red)
        XCTAssertEqual(WidgetPaletteMode.automatic.resolved(at: at, dayStartHour: 19, nightStartHour: 19,
                                                           calendar: calendar), .red)
        XCTAssertEqual(WidgetPaletteMode.cyan.resolved(at: at, dayStartHour: 19, nightStartHour: 19,
                                                      calendar: calendar), .cyan)
        let ids = ["london", "new-york", "los-angeles", "brisbane"]
        XCTAssertEqual(City.clockWidgetSelection(ids: ids, showLocalClock: true).map(\.id), Array(ids.prefix(3)))
        XCTAssertEqual(City.clockWidgetSelection(ids: ids, showLocalClock: false).map(\.id), ids)
        XCTAssertEqual(City.clockWidgetSelection(ids: ["london","london","none","tokyo"], showLocalClock: false).map(\.id),
                       ["london","tokyo"])
    }
}
