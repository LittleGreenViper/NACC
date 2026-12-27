/*
 © Copyright 2012-2026, Little Green Viper Software Development LLC
 
 LICENSE:
 
 MIT License
 
 Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation
 files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy,
 modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
 Software is furnished to do so, subject to the following conditions:
 
 The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
 
 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES
 OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
 IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF
 CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

import Foundation

/* ################################################################################################################################## */
// MARK: NACC_DeepLink
/* ################################################################################################################################## */
/**
 Parses incoming cleandate links and creates temporary Universal Links for sharing.
 */
struct NACC_DeepLink {
    /* ################################################################## */
    /**
     The cleandate to display in the recipient's local time zone.
     */
    let date: Date

    /* ################################################################## */
    /**
     The requested recognition tab, or `nil` for the main screen.
     */
    let tabIndex: Int?

    /* ################################################################## */
    /**
     Whether opening the link should preserve the recipient's saved cleandate.
     */
    let isTemporary: Bool

    /* ################################################################## */
    /**
     Uses the same calendar date format for incoming and outgoing links, regardless of device language.
     */
    private static var _dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter
    }

    /* ################################################################## */
    /**
     Builds a temporary link so sharing a report never replaces the recipient's saved cleandate.

     - parameters:
       - date: The cleandate displayed in the report.
       - tabIndex: The recognition tab to open, or `nil` for the main screen.
       - format: The Universal Link template with a single placeholder for the date.
     - returns: The shareable URL, or `nil` if the formatted string is invalid.
     */
    static func shareURL(for date: Date, tabIndex: Int? = nil, format: String) -> URL? {
        let dateURL = String(format: format, Self._dateFormatter.string(from: date))
        let tab = tabIndex.map { "/\($0)" } ?? ""
        return URL(string: "\(dateURL)\(tab)&temp")
    }

    /* ################################################################## */
    /**
     Reads a cleandate, optional tab index and optional temporary flag from an incoming link.

     - parameter url: The custom scheme or Universal Link to parse.
     - returns: A parsed link, or `nil` if the first query item is not a valid cleandate.
     */
    init?(url: URL) {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let dateItem = items.first,
              nil == dateItem.value
        else { return nil }

        let components = dateItem.name.split(separator: "/", omittingEmptySubsequences: false)
        let dateString = String(components[0])
        let formatter = Self._dateFormatter
        guard let date = formatter.date(from: dateString),
              formatter.string(from: date) == dateString
        else { return nil }

        self.date = date
        self.tabIndex = 1 < components.count ? Int(components[1]) : nil
        self.isTemporary = items.dropFirst().contains { "temp" == $0.name }
    }
}

/* ###################################################################################################################################### */
// MARK: - Cleandate Session -
/* ###################################################################################################################################### */
/**
 Keeps the displayed date separate from preferences for the entire foreground session.
 Only `dateToSave` may be persisted; temporary dates and edits never leave this value type.
 */
struct NACC_CleandateSession {
    private(set) var selectedDate: Date
    private(set) var isTemporary = false

    var dateToSave: Date? { self.isTemporary ? nil : self.selectedDate }

    init(savedDate: Date) {
        self.selectedDate = savedDate
    }

    mutating func open(_ inLink: NACC_DeepLink) {
        self.isTemporary = inLink.isTemporary
        self.selectedDate = inLink.date
    }

    mutating func selectDate(_ inDate: Date) {
        self.selectedDate = inDate
    }

    mutating func receiveSavedDate(_ inDate: Date) {
        if !self.isTemporary {
            self.selectedDate = inDate
        }
    }

    mutating func endTemporarySession(savedDate inSavedDate: Date) {
        guard self.isTemporary else { return }
        self.isTemporary = false
        self.selectedDate = inSavedDate
    }
}

/** The month and year choices for a cleandate, including the partial first and last years. */
struct NACC_CleandateRange {
    let dates: ClosedRange<Date>
    let calendar: Calendar

    var years: ClosedRange<Int> {
        calendar.component(.year, from: dates.lowerBound)...calendar.component(.year, from: dates.upperBound)
    }

    func months(in year: Int) -> ClosedRange<Int> {
        let first = year == years.lowerBound ? calendar.component(.month, from: dates.lowerBound) : 1
        let last = year == years.upperBound ? calendar.component(.month, from: dates.upperBound) : calendar.standaloneMonthSymbols.count
        return first...last
    }

    func date(_ date: Date, setting component: Calendar.Component, to value: Int) -> Date {
        // Calendar arithmetic keeps the day when possible and shortens it for February and 30-day months.
        let offset = value - calendar.component(component, from: date)
        let adjusted = calendar.date(byAdding: component, value: offset, to: date) ?? date
        return min(max(adjusted, dates.lowerBound), dates.upperBound)
    }
}
