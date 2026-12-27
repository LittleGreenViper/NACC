import Foundation
import XCTest

final class CleandateSessionTests: XCTestCase {
    private func link(_ string: String) throws -> NACC_DeepLink {
        try XCTUnwrap(NACC_DeepLink(url: XCTUnwrap(URL(string: string))))
    }

    func testExistingDeepAndUniversalLinks() throws {
        for prefix in ["nacc://?", "https://nacc.littlegreenviper.com/?"] {
            for tab in [nil, 0, 1, 2] as [Int?] {
                let suffix = tab.map { "/\($0)" } ?? ""
                let parsed = try link(prefix + "2020-03-17" + suffix)
                XCTAssertEqual(parsed.tabIndex, tab)
                XCTAssertFalse(parsed.isTemporary)
                XCTAssertEqual(Calendar.current.component(.day, from: parsed.date), 17)
            }
        }
    }

    /* ################################################################## */
    /**
     Checks that each exported link preserves its destination and opens as a temporary report.

     - throws: An XCTest failure if the sample date or a shared link cannot be created or parsed.
     */
    func testSharedLinksAlwaysOpenTemporarily() throws {
        let date = try link("nacc://?2020-03-17").date
        let format = "https://nacc.littlegreenviper.com/?%@"
        let destinations: [(Int?, String)] = [
            (nil, "2020-03-17&temp"),
            (0, "2020-03-17/0&temp"),
            (1, "2020-03-17/1&temp"),
            (2, "2020-03-17/2&temp")
        ]

        for (tabIndex, query) in destinations {
            let url = try XCTUnwrap(NACC_DeepLink.shareURL(for: date, tabIndex: tabIndex, format: format))
            XCTAssertEqual(url.absoluteString, "https://nacc.littlegreenviper.com/?\(query)")
            let parsed = try XCTUnwrap(NACC_DeepLink(url: url))
            XCTAssertEqual(parsed.date, date)
            XCTAssertEqual(parsed.tabIndex, tabIndex)
            XCTAssertTrue(parsed.isTemporary)
        }
    }

    func testTemporaryDeepAndUniversalLinksWithEveryTab() throws {
        for prefix in ["nacc://?", "https://nacc.littlegreenviper.com/?"] {
            for tab in [nil, 0, 1, 2] as [Int?] {
                let suffix = tab.map { "/\($0)" } ?? ""
                let parsed = try link(prefix + "2020-03-17" + suffix + "&temp")
                XCTAssertTrue(parsed.isTemporary)
                XCTAssertEqual(parsed.tabIndex, tab)
            }
        }
        XCTAssertTrue(try link("nacc://?2020-03-17%2F1&temp=").isTemporary)
        XCTAssertTrue(try link("nacc://?2020-03-17/1&other=value&temp").isTemporary)
    }

    func testInvalidAndDatelessLinksAreIgnored() {
        for value in ["nacc://", "nacc://?", "nacc://?&temp", "nacc://?temp",
                      "nacc://?not-a-date&temp", "nacc://?2020-02-30&temp",
                      "nacc://?2020-3-17&temp", "nacc://?2020-03-17=value&temp"] {
            XCTAssertNil(NACC_DeepLink(url: URL(string: value)!), value)
        }
    }

    func testOnlySeparateTempArgumentEnablesTemporaryMode() throws {
        for suffix in ["&attempt", "&other=temp", "&temporary", "&Temp"] {
            XCTAssertFalse(try link("nacc://?2020-03-17/1" + suffix).isTemporary)
        }
    }

    func testNormalDateEditsRemainPersistent() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        let newDate = try link("nacc://?1990-05-06").date
        var session = NACC_CleandateSession(savedDate: ownDate)
        XCTAssertEqual(session.dateToSave, ownDate)
        session.selectDate(newDate)
        XCTAssertEqual(session.selectedDate, newDate)
        XCTAssertEqual(session.dateToSave, newDate)
    }

    func testTemporaryDateAndPickerEditsNeverBecomePersistent() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        let temporary = try link("nacc://?2020-03-17/1&temp")
        var session = NACC_CleandateSession(savedDate: ownDate)
        session.open(temporary)
        XCTAssertEqual(session.selectedDate, temporary.date)
        XCTAssertNil(session.dateToSave)
        session.selectDate(try link("nacc://?2021-04-18").date)
        XCTAssertTrue(session.isTemporary)
        XCTAssertNil(session.dateToSave)
        session.selectDate(ownDate)
        XCTAssertTrue(session.isTemporary)
        XCTAssertNil(session.dateToSave)
    }

    func testBackgroundRestoresSavedDateAndAllowsNormalEdits() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        var session = NACC_CleandateSession(savedDate: ownDate)
        session.open(try link("nacc://?2020-03-17&temp"))
        session.endTemporarySession(savedDate: ownDate)
        XCTAssertFalse(session.isTemporary)
        XCTAssertEqual(session.selectedDate, ownDate)
        let edit = try link("nacc://?1990-05-06").date
        session.selectDate(edit)
        XCTAssertEqual(session.dateToSave, edit)
    }

    func testSecondTemporaryLinkAndRelaunchPreserveOwnDate() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        var savedDate = ownDate
        var session = NACC_CleandateSession(savedDate: savedDate)
        for url in ["nacc://?2020-03-17/0&temp", "nacc://?2021-04-18/2&temp"] {
            let temporary = try link(url)
            session.open(temporary)
            if let permanentDate = session.dateToSave { savedDate = permanentDate }
            XCTAssertEqual(session.selectedDate, temporary.date)
            XCTAssertEqual(savedDate, ownDate)
        }
        let relaunched = NACC_CleandateSession(savedDate: savedDate)
        XCTAssertFalse(relaunched.isTemporary)
        XCTAssertEqual(relaunched.selectedDate, ownDate)
    }

    func testPermanentLinkEndsTemporaryModeEvenForSameDate() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        var session = NACC_CleandateSession(savedDate: ownDate)
        session.open(try link("nacc://?2020-03-17/1&temp"))
        let permanent = try link("nacc://?2020-03-17/1")
        session.open(permanent)
        XCTAssertFalse(session.isTemporary)
        XCTAssertEqual(session.dateToSave, permanent.date)
    }

    private func pickerRange() throws -> NACC_CleandateRange {
        let earliest = try link("nacc://?1953-10-05").date
        let today = try link("nacc://?2026-03-17").date
        return NACC_CleandateRange(dates: earliest...today, calendar: Calendar(identifier: .gregorian))
    }

    func testJumpToMonthAndYearKeepsDay() throws {
        let range = try pickerRange()
        let march = range.date(range.dates.upperBound, setting: .year, to: 1980)
        let september = range.date(march, setting: .month, to: 9)
        XCTAssertEqual(september, try link("nacc://?1980-09-17").date)
    }

    func testShortMonthAndLeapDayStayInRequestedMonth() throws {
        let range = try pickerRange()
        let january = try link("nacc://?1980-01-31").date
        let leapDay = range.date(january, setting: .month, to: 2)
        XCTAssertEqual(leapDay, try link("nacc://?1980-02-29").date)
        XCTAssertEqual(range.date(leapDay, setting: .year, to: 1981), try link("nacc://?1981-02-28").date)
        XCTAssertEqual(range.date(january, setting: .month, to: 4), try link("nacc://?1980-04-30").date)
    }

    func testPickerLimitsPartialYearsAndMonths() throws {
        let range = try pickerRange()
        XCTAssertEqual(range.years, 1953...2026)
        XCTAssertEqual(range.months(in: 1953), 10...12)
        XCTAssertEqual(range.months(in: 1980), 1...12)
        XCTAssertEqual(range.months(in: 2026), 1...3)
        let september = try link("nacc://?1980-09-01").date
        XCTAssertEqual(range.date(september, setting: .year, to: 1953), range.dates.lowerBound)
        XCTAssertEqual(range.date(september, setting: .year, to: 2026), range.dates.upperBound)
        let november = try link("nacc://?1953-11-01").date
        XCTAssertEqual(range.date(november, setting: .month, to: 10), range.dates.lowerBound)
        let january = try link("nacc://?2026-01-31").date
        XCTAssertEqual(range.date(january, setting: .month, to: 3), range.dates.upperBound)
    }

    func testWatchUpdatesStaySeparateFromTemporaryReport() throws {
        let ownDate = try link("nacc://?1980-09-01").date
        let watchDate = try link("nacc://?1990-05-06").date
        let temporary = try link("nacc://?2020-03-17&temp")
        var session = NACC_CleandateSession(savedDate: ownDate)
        session.open(temporary)
        session.receiveSavedDate(watchDate)
        XCTAssertEqual(session.selectedDate, temporary.date)
        XCTAssertNil(session.dateToSave)
        session.endTemporarySession(savedDate: watchDate)
        XCTAssertEqual(session.selectedDate, watchDate)
        session.receiveSavedDate(ownDate)
        XCTAssertEqual(session.selectedDate, ownDate)
    }
}

let suite = CleandateSessionTests.defaultTestSuite
suite.run()
guard let result = suite.testRun, 0 < result.executionCount, result.hasSucceeded else {
    exit(1)
}
