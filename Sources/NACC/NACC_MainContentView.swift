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

import SwiftUI
import LGV_Cleantime
import LGV_UICleantime
import RVS_Generic_Swift_Toolbox
import RVS_UIKit_Toolbox
import EventKit
import EventKitUI

/* ###################################################################################################################################### */
// MARK: - View Extension for the Date Picker -
/* ###################################################################################################################################### */
fileprivate extension View {
    /* ################################################################## */
    /**
     Called to create our custom picker.
     - parameter inIsPresented: True, if we are presenting the date picker sheet/popover
     - parameter inSelectedDate: The date being show/changed
     - returns: The custom date picker view
     */
    func _adaptivePickerPresentation(isPresented inIsPresented: Binding<Bool>, selectedDate inSelectedDate: Binding<Date>) -> some View {
        // This modifies the view to contain our special DatePicker, selected for the platform.
        self.modifier(NACC_AdaptivePickerPresentation(isPresented: inIsPresented,
                                                 selectedDate: inSelectedDate
                                                )
        )
    }
}

/* ###################################################################################################################################### */
// MARK: - Activity (Share) View -
/* ###################################################################################################################################### */
/**
 Simple wrapper around UIActivityViewController so we can use it from SwiftUI.
 */
struct NACC_ActivityView: UIViewControllerRepresentable {
    /* ############################################################## */
    /**
     The activity items that we're giving to the controller.
     */
    let activityItems: [Any]

    /* ############################################################## */
    /**
     The activities that we're giving to the controller.
     */
    var applicationActivities: [UIActivity] = []

    /* ############################################################## */
    /**
     Returns our various activity sheet items.
     - parameter context: ignored.
     - returns: A general-purpose activity controller, with our items.
     */
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems,
                                 applicationActivities: applicationActivities
        )
    }

    /* ############################################################## */
    /**
     No-Op. Satisfies the protocol.
     */
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) { }
}

#if targetEnvironment(macCatalyst)
/** A live toolbar button supplies the source rect for Catalyst's native share and print popovers. */
struct NACC_CatalystActionButton: UIViewRepresentable {
    let label: String
    let hint: String
    let action: (SourceButton) -> Void

    final class SourceButton: UIButton {
        var action: ((SourceButton) -> Void)?

        @objc func activate() { self.action?(self) }

        func presentPopover(_ controller: UIViewController) {
            controller.modalPresentationStyle = .popover
            controller.popoverPresentationController?.sourceView = self
            controller.popoverPresentationController?.sourceRect = .null
            controller.popoverPresentationController?.permittedArrowDirections = .up
            self.window?.rootViewController?.present(controller, animated: true)
        }

        func share(_ items: [Any]) {
            self.presentPopover(UIActivityViewController(activityItems: items, applicationActivities: nil))
        }
    }

    func makeUIView(context: Context) -> SourceButton {
        let button = SourceButton(type: .custom)
        // Match the stroke of the adjacent native Mac toolbar items in this custom UIButton.
        let symbol = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        button.setImage(UIImage(systemName: "square.and.arrow.up", withConfiguration: symbol), for: .normal)
        button.tintColor = .label
        button.addTarget(button, action: #selector(SourceButton.activate), for: .touchUpInside)
        return button
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: SourceButton, context: Context) -> CGSize? {
        CGSize(width: 44, height: 44)
    }

    func updateUIView(_ button: SourceButton, context: Context) {
        button.action = self.action
        button.accessibilityLabel = self.label
        button.accessibilityHint = self.hint
        button.isEnabled = context.environment.isEnabled
    }
}
#else
struct NACC_ActionIcon: View {
    var body: some View {
        Image(systemName: "square.and.arrow.up")
            .fontWeight(.light)
            // The arrow extends above the square. Match the visible height of info.circle.
            .scaleEffect(0.91)
    }
}
#endif

/* ###################################################################################################################################### */
// MARK: - Calendar Event Maker View -
/* ###################################################################################################################################### */
/**
 Ugh. I hate using UIViewControllerRepresentable, but we need it for this.
 
 This is how the Event editor is implemented.
 */
struct NACC_EventEditView: UIViewControllerRepresentable {
    /* ################################################################################################################################## */
    // MARK: This simply controls display of the event add sheet.
    /* ################################################################################################################################## */
    /**
     We need to be able to allow the user to create reminder events, based on the cleandate.
     This handles the wrapped display of the Calendar Entry Edit sheet.
     */
    final class Coordinator: NSObject, EKEventEditViewDelegate {
        /* ############################################################## */
        /**
         The View that contains this wrapper.
         */
        let parent: NACC_EventEditView

        /* ############################################################## */
        /**
         Default initializer. The parent is passed in.
         - parameter inParent: The parent (container) View.
         */
        init(_ inParent: NACC_EventEditView) {
            self.parent = inParent
        }

        /* ############################################################## */
        /**
         The callback, for when the calendar entry edit is complete.
         - parameter inController: The controller for this session.
         - parameter inAction: The action used to complete.
         */
        func eventEditViewController(_ inController: EKEventEditViewController, didCompleteWith inAction: EKEventEditViewAction) {
            inController.dismiss(animated: true) {
                self.parent.onComplete?(inAction)
            }
        }
    }

    /* ################################################################################################################################## */
    // MARK: Identifiable Composition Struct
    /* ################################################################################################################################## */
    /**
     This allows us to treat Event records as identifiable.
     */
    struct EditableEvent: Identifiable {
        /* ############################################################## */
        /**
         This is why we're identifiable.
         */
        let id = UUID()

        /* ############################################################## */
        /**
         The event store that goes with the event.
         We need to hang onto it, because, upon first time called after giving permission, the event store may be different.
         */
        let eventStore: EKEventStore

        /* ############################################################## */
        /**
         The even we want to use as the basis for this calendar entry.
         */
        let event: EKEvent
    }

    /* ################################################################## */
    /**
     The event store that handles the event.
     */
    let eventStore: EKEventStore

    /* ################################################################## */
    /**
     The even we want to make a calendar entry for.
     */
    let event: EKEvent

    /* ################################################################## */
    /**
     The callback, for when we're done.
     */
    var onComplete: ((EKEventEditViewAction) -> Void)?

    /* ################################################################## */
    /**
     This simply instantiates a new coordinator instance
     - returns: A new Coorcinator instance.
     */
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    /* ################################################################## */
    /**
     This creates our controller.
     - parameter context: The context for the controller.
     - returns: An event view controller, ready to be shown.
     */
    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.eventStore = self.eventStore
        controller.event = self.event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    /* ################################################################## */
    /**
     This is a NOP function, here to satisfy the type.
     - parameter _: The event (ignored)
     - parameter context: The context (also ignored)
     */
    func updateUIViewController(_: EKEventEditViewController, context: Context) { }
}

/* ###################################################################################################################################### */
// MARK: - Accessible Action Choices -
/* ###################################################################################################################################### */
/** SwiftUI alert actions discard accessibility hints. A sheet keeps the native button semantics and hints. */
private struct NACC_ChoiceSheet<Actions: View>: View {
    let title: String
    var message: String?
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        AppBackground {
            ScrollView {
                VStack(spacing: 20) {
                    Text(self.title)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    if let message = self.message {
                        Text(message)
                            .multilineTextAlignment(.center)
                    }
                    self.actions()
                }
                .padding(24)
            }
            .accessibilityLabel(self.title)
            .accessibilityHint("SLUG-ACC-OPTIONS-SCROLL-HINT".localizedVariant)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/** The visible title is also the spoken label; hints explain the resulting action. */
private struct NACC_ChoiceButton: View {
    let title: String
    let hint: String
    var role: ButtonRole?
    let action: () -> Void

    var body: some View {
        Button(role: self.role, action: self.action) {
            Text(self.title)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .accessibilityLabel(self.title)
        .accessibilityHint(self.hint)
    }
}

/* ###################################################################################################################################### */
// MARK: - Date Picker View -
/* ###################################################################################################################################### */
#if targetEnvironment(macCatalyst)
/* ################################################################################################################################## */
// MARK: NACC_CatalystDateMenus
/* ################################################################################################################################## */
/**
 Allows direct month and year changes alongside the Mac calendar's previous and next buttons.
 */
private struct NACC_CatalystDateMenus: View {
    /* ################################################################## */
    /**
     The cleandate shared by both menus and the calendar.
     */
    @Binding var selectedDate: Date

    /* ################################################################## */
    /**
     Limits the choices in partial years and months.
     */
    let range: NACC_CleandateRange

    /* ################################################################## */
    /**
     Updates the chosen component, retaining the day when it is valid in the new month.

     - parameter component: The month or year represented by this menu.
     - returns: A selection bound to the permitted cleandate range.
     */
    private func _selection(_ component: Calendar.Component) -> Binding<Int> {
        Binding(get: { self.range.calendar.component(component, from: self.selectedDate) },
                set: { self.selectedDate = self.range.date(self.selectedDate, setting: component, to: $0) })
    }

    /* ################################################################## */
    /**
     Displays the two menus with distinct spoken instructions and their native selection values.
     */
    var body: some View {
        let year = self._selection(.year)
        let names = self.range.calendar.standaloneMonthSymbols

        // Each menu already announces its title and selection. A separate accessibility label replaces the selected value.
        HStack(spacing: 16) {
            Picker("SLUG-CLEANDATE-MONTH".localizedVariant, selection: self._selection(.month)) {
                ForEach(self.range.months(in: year.wrappedValue), id: \.self) { month in
                    Text(names[month - 1])
                }
            }
            .accessibilityHint("SLUG-ACC-MONTH-HINT".localizedVariant)
            Picker("SLUG-CLEANDATE-YEAR".localizedVariant, selection: year) {
                ForEach(self.range.years.reversed(), id: \.self) { year in
                    Text(String(year))
                }
            }
            .accessibilityHint("SLUG-ACC-YEAR-HINT".localizedVariant)
        }
        .pickerStyle(.menu)
        .fixedSize()
        // Catalyst can keep stale pop-up titles after Today, Reset, or a jump into a partial year.
        .id(self.range.calendar.dateComponents([.year, .month], from: self.selectedDate))
    }
}
#endif

/**
 This is a view that we use to allow the user to select a new cleandate.
 
 It shows a standard "graphical" date picker (calendar-style), along with a "DONE" button (dismisses the modal).
 
 It shows a a "Today" button (sets the calendar to today), if the selected day is not today.
 
 If the user has changed the date since invoking the screen, a "Reset" button also appears, allowing the user to discard any changes.
 */
struct NACC_PickerPopoverContent: View {
    /* ################################################################## */
    /**
     This is how much padding is given the sheet title.
     */
    private static let _cleandatePickerTitlePaddingInDisplayUnits = CGFloat(4)

    /* ################################################################## */
    /**
     The spacing to use for VStacks
     */
    private static let _verticalSpacingInDisplayUnits = CGFloat(8)

    /* ################################################################## */
    /**
     The spacing to use for the horizontal axis
     */
    private static let _horizontalSpacingInDisplayUnits = CGFloat(8)

    /* ################################################################## */
    /**
     The minimum width, for popovers.
     */
    private static let _miniumHorizontalWidthInDisplayUnits = CGFloat(400)

    /* ################################################################## */
    /**
     This will have the original date, from when the screen was opened.
     */
    private static var _originalDate: Date?

    /* ################################################################## */
    /**
     We can't start before NA was founded.
     */
    private static let _minimumDate = Calendar.current.date(from: DateComponents(year: 1953, month: 10, day: 5))

    /* ################################################################## */
    /**
     This allows us to dismiss the popover/sheet.
     */
    @Environment(\.dismiss) private var _dismiss

    /* ################################################################## */
    /**
     Binds to the main cleandate storage.
     */
    @Binding var selectedDate: Date

    /* ################################################################## */
    /**
     Set to true, if the screen is being presented in a popover.
     */
    @State var isInPopover: Bool = false
    
    /* ################################################################## */
    /**
     This returns the whole DatePicker screen.
     */
    var body: some View {
        AppBackground {
            if let minimumDate = Self._minimumDate {
                let validDateRange = minimumDate...Date()
                
                VStack(spacing: Self._verticalSpacingInDisplayUnits) {
                    if !self.isInPopover {
                        // Title
                        Text("SLUG-CLEANDATE-PICKER-TITLE".localizedVariant)
                            .font(.largeTitle)
                            .padding(.top, Self._cleandatePickerTitlePaddingInDisplayUnits)
                            .padding(.horizontal, Self._cleandatePickerTitlePaddingInDisplayUnits)
                    }
                    
                    let picker = DatePicker("",
                                            selection: self.$selectedDate,
                                            in: validDateRange,
                                            displayedComponents: [.date]
                    )
                    .labelsHidden()
                    .accessibilityLabel("SLUG-ACC-DATEPICKER-LABEL".localizedVariant)
                    .accessibilityHint("SLUG-ACC-DATEPICKER".localizedVariant)

                    #if targetEnvironment(macCatalyst)
                    NACC_CatalystDateMenus(selectedDate: self.$selectedDate,
                                           range: NACC_CleandateRange(dates: validDateRange, calendar: .current))
                    // Catalyst's Mac idiom doesn't support wheel pickers.
                    picker.datePickerStyle(.graphical)
                    #else
                    if ProcessInfo.processInfo.isiOSAppOnMac {
                        picker.datePickerStyle(.wheel)
                    } else {
                        ViewThatFits(in: .vertical) {
                            picker.datePickerStyle(.graphical)
                            picker.datePickerStyle(.wheel)
                        }
                    }
                    #endif
                    
                    // Buttons
                    HStack {
                        // We only show today, if we are not at today.
                        if !Calendar.current.isDate(selectedDate, inSameDayAs: .now) {
                            Button("SLUG-TODAY".localizedVariant) {
                                self.selectedDate = Date()
                            }
                            .accessibilityLabel("SLUG-TODAY".localizedVariant)
                            .accessibilityHint("SLUG-ACC-TODAY-HINT".localizedVariant)
                            .frame(maxWidth: .infinity)
                        }
                        // We only show reset, if we have changed from the initial date.
                        if let origDate = Self._originalDate,
                           self.selectedDate != origDate {
                            Button("SLUG-RESET".localizedVariant) {
                                self.selectedDate = origDate
                            }
                            .accessibilityLabel("SLUG-RESET".localizedVariant)
                            .accessibilityHint("SLUG-ACC-RESET-HINT".localizedVariant)
                            .frame(maxWidth: .infinity)
                        }
                        // We always show the dismiss button.
                        Button("SLUG-DONE".localizedVariant) {
                            self._dismiss()
                        }
                        .accessibilityLabel("SLUG-DONE".localizedVariant)
                        .accessibilityHint("SLUG-ACC-DONE-HINT".localizedVariant)
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, Self._horizontalSpacingInDisplayUnits)
                    .padding(.bottom, Self._verticalSpacingInDisplayUnits)
                }
            }
        }
        .frame(minWidth: isInPopover ? Self._miniumHorizontalWidthInDisplayUnits : nil)
        .onChange(of: self.selectedDate) { _, inNewValue in
            Self._originalDate = Self._originalDate ?? inNewValue
        }
        .onAppear {
            guard .now > self.selectedDate else {
                Self._originalDate = nil
                return
            }
            Self._originalDate = self.selectedDate
        }
        .onDisappear { Self._originalDate = nil }
    }
}

/* ###################################################################################################################################### */
// MARK: - Special View Modifier for the Date Picker -
/* ###################################################################################################################################### */
/**
 This ViewModifier will present a body containing our special DatePicker.
 */
struct NACC_AdaptivePickerPresentation: ViewModifier {
    /* ################################################################## */
    /**
     This is used to determine whether or not to present the iPhone sheet as "half-height," or "full-height."
     */
    private static let _screenDetentThresholdInDisplayUnits = CGFloat(900)
    
    /* ################################################################## */
    /**
     Set to true, if we are to be showing.
     */
    @Binding var isPresented: Bool
    
    /* ################################################################## */
    /**
     The date that we are reprsenting/changing.
     */
    @Binding var selectedDate: Date
    
    /* ################################################################## */
    /**
     This returns the detents to use for the modal sheet, containing the DatePicker. Thos only applies to portrait mode.
     */
    private var _screenDetents: Set<PresentationDetent> {
        var ret: Set<PresentationDetent> = [.medium]
        if Self._screenDetentThresholdInDisplayUnits > UIScreen.main.bounds.size.height {
            ret = [.large]
        }
        
        return ret
    }

    /* ################################################################## */
    /**
     This returns the appropriate body for the type of device we're on.
     */
    func body(content: Content) -> some View {
        Group {
            #if os(iOS)
                if UIDevice.current.userInterfaceIdiom == .pad {
                    // iPad: Use a popover
                    content
                        .popover(isPresented: $isPresented) {
                            NACC_PickerPopoverContent(selectedDate: $selectedDate, isInPopover: true)
                        }
                } else {
                    content
                        .sheet(isPresented: $isPresented) {
                            NACC_PickerPopoverContent(selectedDate: $selectedDate)
                                #if targetEnvironment(macCatalyst)
                                // Size the Mac sheet to the title, calendar, and buttons from the first presentation.
                                .fixedSize(horizontal: false, vertical: true)
                                #else
                                .presentationDetents(self._screenDetents)
                                .presentationDragIndicator(.visible)
                                #endif
                        }
                }
            #else
                // fallback for other platforms
                content
                    .popover(isPresented: $isPresented) {
                        PickerPopoverContent(selectedDate: $selectedDate)
                    }
            #endif
        }
    }
}

/* ###################################################################################################################################### */
// MARK: - Main App View -
/* ###################################################################################################################################### */
/**
 The initial app container View.
 
 This is the principal view of the app. It is displayed upon startup.
 
 It contains a textual report of the user's set cleantime, and the user can tap the report to change their cleandate.
 
 Below the report, is an image, showing the last keytag (for under a year), or medallion earned by the user, based on their cleandate.
 
 At the top, is the app logo. Tapping on it (or the keytag/medallion logo) will show another screen, with images displaying multiple keytags or medalliuons.
 */
struct NACC_MainContentView: View {
    /* ################################################################## */
    /**
     This denotes the padding around the date display.
     */
    private static let _buttonPaddingInDisplayUnits = 8.0
    
    /* ################################################################## */
    /**
     This denotes the horizontal padding around the text display.
     */
    private static let _horizontalPaddingInDisplayUnits = 20.0
    
    /* ################################################################## */
    /**
     This is how big to make the top icon button.
     */
    private static let _iconSizeInDisplayUnits = 80.0
    
    /* ################################################################## */
    /**
     This is how wide to make the displayed image.
     */
    private static let _mainImageWidthInDisplayUnits = 128.0
    
    /* ################################################################## */
    /**
     This is the string that displays the "cleantime report."
     */
    private let _reportString = LGV_UICleantimeDateReportString()
    
    /* ################################################################## */
    /**
     This shows a date picker in a modal sheet. If the user taps on the date, they get the sheet.
     */
    private var _calendarIsEnabled: Bool { LGV_CleantimeDateCalc(startDate: self.selectedDate).cleanTime.isOneDayOrMore }
    
    /** The report action chosen from the toolbar. */
    private enum _ReportAction {
        case share
        case print
    }

    #if !targetEnvironment(macCatalyst)
    @State private var _showingActions = false
    @State private var _showingShareSheet = false
    @State private var _activityItems: [Any] = []
    @State private var _pendingReportAction: _ReportAction?
    #endif

    /* ################################################################## */
    /**
     This shows a date picker in a modal sheet. If the user taps on the date, they get the sheet.
     */
    @State private var _showingPicker = false

    /* ################################################################## */
    /**
     If true, then the NavigationStack will bring in the info screen.
     */
    @State private var _showInfo = false
    
    /* ################################################################## */
    /**
     If true, then the event edit was denied permission, and we need to inform the user.
     */
    @State private var _showCalendarAccessAlert = false

    /* ################################################################## */
    /**
     When non-nil, we present the calendar event editor for this event.
     */
    @State private var _eventToEdit: NACC_EventEditView.EditableEvent?

    /* ################################################################## */
    /**
     This displays the last keytag or medallion earned.
     */
    @State private var _displayedImage: UIImage?
    
    /* ################################################################## */
    /**
     If true, then the NavigationStack will bring in the results screen.
     */
    @Binding var showResult: Bool

    /* ################################################################## */
    /**
     */
    @Binding var selectedTab: NACC_TabIndexes
    
    /* ################################################################## */
    /**
     This contains the cleandate.
     */
    @Binding var selectedDate: Date

    /* ################################################################## */
    /**
     Allows us to access the openURL capability.
     */
    @Environment(\.openURL) private var openURL
    
    /* ################################################################## */
    /**
     This returns the contents of the textual report.
     */
    private var _report: String {
        let calculator = LGV_CleantimeDateCalc(startDate: self.selectedDate).cleanTime
        
        if calculator.isOneDayOrMore {
            return self._reportString
                .naCleantimeText(beginDate: self.selectedDate,
                                 endDate: .now
                ) ?? "SLUG-REPORT-UNAVAILABLE".localizedVariant
        } else {
            return "SLUG-CLEANDATE-PICKER-TITLE".localizedVariant
        }
    }
    
    /* ################################################################## */
    /**
     Called when the NavBar calendar button is hit.
     We present a custom Calendar Date Entry screen, with a pre-populated state for a yearly repeating all-day event, starting on the cleandate.
     We always use a sheet, becaue it's kind of a "fully modal" screen, and a popover dismisses too easily.
     */
    private func _calendarButtonHit() {
        /* ############################################################## */
        /**
         This creates a new calendar event, based on the event in the stor.
         - parameter inStore: The store for the event we are creating.
         */
        func makeAnniversaryEvent(in inStore: EKEventStore) -> EKEvent? {
            let date = self.selectedDate

            guard let year = Calendar.current.dateComponents([.year], from: date).year else { return nil }

            let event = EKEvent(eventStore: inStore)

            event.startDate = Calendar.current.startOfDay(for: date)
            event.endDate = event.startDate.addingTimeInterval((60 * 60 * 24) - 1) // 23:59:59
            event.title = String(format: "SLUG-CAL-ANNIVERSARY-FORMAT".localizedVariant,
                                 year
            )
            event.isAllDay = true
            event.addRecurrenceRule(
                EKRecurrenceRule(recurrenceWith: .yearly,
                                 interval: 1,
                                 end: nil
                                )
            )
            event.addAlarm(EKAlarm(relativeOffset: 60 * 60 * 9))  // 9 AM

            if let defaultCal = inStore.defaultCalendarForNewEvents {
                event.calendar = defaultCal
            } else if let firstCal = inStore.calendars(for: .event).first {
                event.calendar = firstCal
            } else {
                return nil
            }

            return event
        }

        // Create a fresh store
        let eventStore = EKEventStore()

        eventStore.requestWriteOnlyAccessToEvents { isGranted, inError in
            guard nil == inError,
                  isGranted,
                  let event = makeAnniversaryEvent(in: eventStore)
            else {
                if nil == inError,
                   !isGranted {
                    DispatchQueue.main.async { self._showCalendarAccessAlert = true }
                }
                return
            }

            DispatchQueue.main.async {
                self._eventToEdit = NACC_EventEditView.EditableEvent(eventStore: eventStore,
                                                                event: event
                )
            }
        }
    }
    
    /* ################################################################## */
    /**
     Shares the report with a temporary link to the main screen and the current award image when available.
     */
    private var _reportActivityItems: [Any] {
        var items: [Any] = []

        if let url = NACC_DeepLink.shareURL(for: self.selectedDate, format: "SLUG-URL-STRING".localizedVariant) {
            items.append(url)
        }

        if let image = self._displayedImage {
            items.append(image)
        }

        items.append(self._report)

        return items
    }
    
    /* ################################################################## */
    /**
     Creates the main screen print renderer.
     */
    private func _makePrintRenderer() -> UIPrintPageRenderer? {
        return NACCPagePrintRenderer(report: self._report,
                                     image: self._displayedImage
        )
    }

    #if !targetEnvironment(macCatalyst)
    /** Waits for the choices sheet to close before presenting the share or print controller. */
    private func _performPendingReportAction() {
        let action = self._pendingReportAction
        self._pendingReportAction = nil
        switch action {
        case .share:
            self._showingShareSheet = true
        case .print:
            if let renderer = self._makePrintRenderer() {
                self._print(using: renderer)
            }
        case nil:
            break
        }
    }
    #endif

    /* ################################################################## */
    /**
     Uses a UIPrintPageRenderer to present the standard print UI.
     - parameter inRenderer: The custom renderer we're using.
     */
    private func _print(using inRenderer: UIPrintPageRenderer, from source: UIView? = nil) {
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.outputType = .photo
        printInfo.jobName = "SLUG-ACC-REPORT-LABEL".localizedVariant

        let controller = UIPrintInteractionController.shared
        controller.printInfo = printInfo
        controller.printPageRenderer = inRenderer

        if let source {
            controller.present(from: source.bounds, in: source, animated: true, completionHandler: nil)
        } else {
            controller.present(animated: true, completionHandler: nil)
        }
    }

    private func _reportActions(onSelect: @escaping (_ReportAction?) -> Void) -> some View {
        NACC_ChoiceSheet(title: "SLUG-ACTIONS-TITLE".localizedVariant) {
            NACC_ChoiceButton(title: "SLUG-ACTIONS-SHARE".localizedVariant,
                              hint: "SLUG-ACC-SHARE-HINT".localizedVariant) { onSelect(.share) }
            NACC_ChoiceButton(title: "SLUG-ACTIONS-PRINT".localizedVariant,
                              hint: "SLUG-ACC-PRINT-HINT".localizedVariant) { onSelect(.print) }
            NACC_ChoiceButton(title: "SLUG-CANCEL".localizedVariant,
                              hint: "SLUG-ACC-CANCEL-HINT".localizedVariant,
                              role: .cancel) { onSelect(nil) }
        }
    }

    #if targetEnvironment(macCatalyst)
    private func _showReportActions(from source: NACC_CatalystActionButton.SourceButton) {
        guard let presenter = source.window?.rootViewController else { return }
        let items = self._reportActivityItems
        let choices = self._reportActions { [weak presenter, weak source] action in
            presenter?.dismiss(animated: true) {
                guard let source, source.window != nil else { return }
                switch action {
                case .share: source.share(items)
                case .print:
                    if let renderer = self._makePrintRenderer() {
                        self._print(using: renderer, from: source)
                    }
                case nil: break
                }
            }
        }
        let controller = UIHostingController(rootView: choices.frame(width: 340).fixedSize(horizontal: false, vertical: true))
        controller.sizingOptions = .preferredContentSize
        source.presentPopover(controller)
    }
    #endif
    
    /* ################################################################## */
    /**
     Presents the cleandate picker and describes the actual destination of each earned award.
     */
    var body: some View {
        let cleanTime = LGV_CleantimeDateCalc(startDate: self.selectedDate).cleanTime
        NavigationStack {
            AppBackground(alignment: .center) {
                VStack {
                    Group {
                        // This is the top logo. If the user has thirty days or more, tapping on it will bring in the results screen.
                        if cleanTime.isThirtyDaysOrMore {
                            Button {
                                self.selectedTab = .keytagArray
                                self.showResult = true
                            } label: {
                                Image("LaunchLogo")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: Self._iconSizeInDisplayUnits)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("SLUG-ACC-LOGO-LABEL".localizedVariant)
                            .accessibilityHint("SLUG-ACC-Keytag-Array".localizedVariant)
                        } else {
                            Image("LaunchLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: Self._iconSizeInDisplayUnits)
                                .accessibilityHidden(true)
                        }
                        
                        // If the user has not specified a cleandate, this text item displays a message to that effect.
                        if !cleanTime.isOneDayOrMore {
                            Text("SLUG-NO-CLEANDATE-YET".localizedVariant)
                        }
                        
                        // If there has been a cleandate set, the following displays a text item, with the textual report. If no cleandate, then it prompts the user to set one.
                        // Tapping on the report brings up a date picker, allowing the user to set/change the cleandate.
                        // The text is surrounded by a capsule, indicating that it can be tapped. If no date is set, the color of the text is a button color.
                        Button {
                            self._showingPicker = true
                        } label: {
                            Text(self._report)
                                .padding(Self._buttonPaddingInDisplayUnits)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .foregroundStyle(cleanTime.isOneDayOrMore ? Color.primary : .accentColor)
                                .background(.thickMaterial, in: Capsule())
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("SLUG-COPY-REPORT".localizedVariant, systemImage: "doc.on.doc") {
                                UIPasteboard.general.string = self._report
                            }
                            .accessibilityLabel("SLUG-COPY-REPORT".localizedVariant)
                            .accessibilityHint("SLUG-ACC-COPY-REPORT-HINT".localizedVariant)
                        }
                        ._adaptivePickerPresentation(isPresented: $_showingPicker, selectedDate: $selectedDate)
                        .accessibilityLabel(cleanTime.isOneDayOrMore ? "SLUG-ACC-REPORT-LABEL".localizedVariant : "SLUG-CLEANDATE-PICKER-TITLE".localizedVariant)
                        .accessibilityValue(cleanTime.isOneDayOrMore ? self._report : "")
                        .accessibilityHint("SLUG-ACC-REPORT-BUTTON".localizedVariant)
                        
                        // If the user has set a cleandate, then the following is an image, with the user's last earned keytag (under a year), or medallion.
                        // If the user has thirty days or more, tapping on the image brings in the results screen.
                        if let image = self._displayedImage {
                            if cleanTime.isThirtyDaysOrMore {
                                Button {
                                    self.selectedTab = cleanTime.isOneYearOrMore ? .medallionArray : .keytagStrip
                                    self.showResult = true
                                } label: {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: Self._mainImageWidthInDisplayUnits)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(cleanTime.isOneYearOrMore ? "SLUG-ACC-LATEST-MEDALLION".localizedVariant : "SLUG-ACC-LATEST-KEYTAG".localizedVariant)
                                .accessibilityValue(self._report)
                                .accessibilityHint(cleanTime.isOneYearOrMore ? "SLUG-ACC-Medallions".localizedVariant : "SLUG-ACC-Keytag-Strip".localizedVariant)
                            } else {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: Self._mainImageWidthInDisplayUnits)
                                    .accessibilityLabel("SLUG-ACC-LATEST-KEYTAG".localizedVariant)
                            }
                        }
                    }
                }
                .padding()
                .navigationTitle("SLUG-INITIAL-TITLE".localizedVariant)
                .navigationBarTitleDisplayMode(.inline)
                // Create the various NavBar items.
                .toolbar {
                    // Clear the main-screen actions as soon as results navigation begins.
                    if !self.showResult {
                        // The "Action" button
                        ToolbarItem(placement: .navigationBarLeading) {
                            #if targetEnvironment(macCatalyst)
                            NACC_CatalystActionButton(label: "SLUG-ACC-ACTION-LABEL".localizedVariant,
                                                      hint: "SLUG-ACC-ACTION-BUTTON".localizedVariant,
                                                      action: self._showReportActions)
                            #else
                            Button {
                                self._activityItems = self._reportActivityItems
                                self._showingActions = true
                            } label: {
                                NACC_ActionIcon()
                            }
                            .accessibilityLabel("SLUG-ACC-ACTION-LABEL".localizedVariant)
                            .accessibilityHint("SLUG-ACC-ACTION-BUTTON".localizedVariant)
                            #endif
                        }
                        .naccWithoutSharedBackground()
                        // Plain, explicitly sized buttons preserve the localized labels and hints in the Mac toolbar.
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button {
                                self._calendarButtonHit()
                            } label: {
                                Image(systemName: "calendar")
                                    .fontWeight(.light)
                                    #if targetEnvironment(macCatalyst)
                                    .frame(minWidth: 44, minHeight: 44)
                                    #endif
                            }
                            #if targetEnvironment(macCatalyst)
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.primary)
                            #endif
                            .disabled(!self._calendarIsEnabled)
                            .accessibilityLabel("SLUG-ACC-CALENDAR-LABEL".localizedVariant)
                            .accessibilityHint("SLUG-ACC-CALENDAR-BUTTON".localizedVariant)
                        }
                        .naccWithoutSharedBackground()
                        // The info screen button
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button {
                                self._showInfo = true
                            } label: {
                                Image(systemName: "info.circle")
                                    .fontWeight(.light)
                                    #if targetEnvironment(macCatalyst)
                                    .frame(minWidth: 44, minHeight: 44)
                                    #endif
                            }
                            #if targetEnvironment(macCatalyst)
                            .buttonStyle(.plain)
                            .foregroundStyle(Color.primary)
                            #endif
                            .accessibilityLabel("SLUG-ABOUT".localizedVariant)
                            .accessibilityHint("SLUG-ACC-INFO-BUTTON".localizedVariant)
                        }
                        .naccWithoutSharedBackground()
                    }
                }
                // This presents a modal sheet, with an event add screen. We always use a sheet, because the process is quite modal.
                .sheet(item: self.$_eventToEdit) { inEditableEvent in
                    NACC_EventEditView(
                        eventStore: inEditableEvent.eventStore,
                        event: inEditableEvent.event
                    ) { _ in
                        self._eventToEdit = nil
                    }
                }
                // Called when the Calendar does not have permission to add events.
                .sheet(isPresented: $_showCalendarAccessAlert) {
                    NACC_ChoiceSheet(title: "SLUR-ERR-CALENDAR-DENY-ALERT-TITLE".localizedVariant,
                                     message: "SLUR-ERR-CALENDAR-DENY-ALERT-MESSAGE".localizedVariant) {
                        NACC_ChoiceButton(title: "SLUR-ERR-CALENDAR-DENY-ALERT-SETTINGS".localizedVariant,
                                          hint: "SLUG-ACC-SETTINGS-BUTTON".localizedVariant) {
                            self._showCalendarAccessAlert = false
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                openURL(url)
                            }
                        }
                        NACC_ChoiceButton(title: "SLUR-ERR-CALENDAR-DENY-ALERT-CANCEL".localizedVariant,
                                          hint: "SLUG-ACC-DEFER-CALENDAR-HINT".localizedVariant,
                                          role: .cancel) {
                            self._showCalendarAccessAlert = false
                        }
                    }
                }
                .navigationDestination(isPresented: self.$showResult) {
                    NACC_ResultDisplayView(selectedTab: self.$selectedTab, selectedDate: self.selectedDate)
                        .id(self.selectedDate)
                }
                .navigationDestination(isPresented: self.$_showInfo) { NACC_InfoDisplayView() }
            }
        }
        #if !targetEnvironment(macCatalyst)
        .sheet(isPresented: self.$_showingActions, onDismiss: self._performPendingReportAction) {
            self._reportActions { action in
                self._pendingReportAction = action
                self._showingActions = false
            }
        }
        .sheet(isPresented: self.$_showingShareSheet) {
            NACC_ActivityView(activityItems: self._activityItems)
        }
        #endif
        .onAppear {
            // If we were opened from a URL that specified a tab, then we immediately open the report screen.
            if .undefined != self.selectedTab {
                self.showResult = true
            }
        }
        .onChange(of: self.selectedTab) { _, inNewValue in
            NACCPersistentPrefs().lastSelectedTabIndex = inNewValue.rawValue
        }
        .onChange(of: self.selectedDate, initial: true) { _, inSelectedDate in
            let calculator = LGV_CleantimeDateCalc(startDate: inSelectedDate).cleanTime
            let cleantimeDisplayImage = calculator.isOneYearOrMore ? LGV_UISingleCleantimeMedallionImageView() : LGV_UISingleCleantimeKeytagImageView()
            cleantimeDisplayImage.totalDays = calculator.totalDays
            cleantimeDisplayImage.totalMonths = calculator.totalMonths
            guard calculator.isOneDayOrMore,
                  let generatedImage = cleantimeDisplayImage.generatedImage
            else {
                self._displayedImage = nil
                return
            }
            self._displayedImage = generatedImage
        }
    }
}
