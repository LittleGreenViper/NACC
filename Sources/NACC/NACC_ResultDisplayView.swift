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
import UIKit
import LGV_Cleantime
import LGV_UICleantime
import RVS_Generic_Swift_Toolbox

/* ################################################################################################################################## */
// MARK: NACC_ResultDisplayView
/* ################################################################################################################################## */
/**
 Displays and shares the earned keytags and medallions for the selected date.
 */
struct NACC_ResultDisplayView: View {
    /* ################################################################## */
    /**
     Each tab retains its own rendered image, so sharing always uses the selected tab.
     */
    @State private var _renderedImages: [NACC_TabIndexes: UIImage] = [:]

    #if !targetEnvironment(macCatalyst)
    /* ################################################################## */
    /**
     This is set to true, when we want to show the action sheet.
     */
    @State private var _showingShareSheet = false
    #endif
    
    /* ################################################################## */
    /**
     The currently selected tab.
     */
    @Binding var selectedTab: NACC_TabIndexes

    /* ################################################################## */
    /**
     The active session date, which may differ from the user's saved date.
     */
    let selectedDate: Date
    
    /* ################################################################## */
    /**
     Shares the selected tab's image with a temporary link that opens the same tab.
     */
    private var _myActivityItems: [Any] {
        guard let image = self._renderedImages[self.selectedTab],
              let url = NACC_DeepLink.shareURL(for: self.selectedDate,
                                              tabIndex: self.selectedTab.rawValue,
                                              format: "SLUG-URL-STRING".localizedVariant)
        else { return [] }
        return [image, url]
    }

    /* ################################################################## */
    /**
     Keeps the pages and the Mac toolbar in sync. Medallions become available at the first anniversary.
     */
    private var _availableTabs: [NACC_TabIndexes] {
        LGV_CleantimeDateCalc(startDate: self.selectedDate).cleanTime.isOneYearOrMore
            ? [.keytagArray, .keytagStrip, .medallionArray] : [.keytagArray, .keytagStrip]
    }

    /* ################################################################## */
    /**
     Builds a page with the same image binding used for sharing.

     - parameter tab: An available type of recognition.
     - returns: The corresponding page, or an empty view if no tab is selected.
     */
    @ViewBuilder private func _page(for tab: NACC_TabIndexes) -> some View {
        let image = self.$_renderedImages[tab]
        switch tab {
        case .keytagArray:
            NACC_KeytagArrayTabView(selectedDate: self.selectedDate, image: image)
        case .keytagStrip:
            NACC_KeytagStripTabView(selectedDate: self.selectedDate, image: image)
        case .medallionArray:
            NACC_MedallionTabView(selectedDate: self.selectedDate, image: image)
        case .undefined:
            EmptyView()
        }
    }

    /* ################################################################## */
    /**
     Combines the recognition pages with sharing and accessible navigation.
     */
    var body: some View {
        TabView(selection: self.$selectedTab) {
            ForEach(self._availableTabs, id: \.self) { tab in
                self._page(for: tab)
                    .tabItem {
                        Label(tab.navigationTitle, image: tab.imageName)
                            .accessibilityLabel(tab.navigationTitle)
                            .accessibilityHint(tab.accessibilityHint)
                    }
                    .tag(tab)
                    #if targetEnvironment(macCatalyst)
                    // Catalyst drops per-tab hints when it creates the native segmented control.
                    .toolbar(.hidden, for: .tabBar)
                    #endif
            }
        }
        .navigationTitle("SLUG-RESULTS-TITLE".localizedVariant)
        .navigationBarTitleDisplayMode(.inline)
        .modifier(NACC_PlainBackButton())
        .toolbar {
            #if targetEnvironment(macCatalyst)
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 0) {
                    ForEach(self._availableTabs, id: \.self) { tab in
                        Button {
                            self.selectedTab = tab
                        } label: {
                            Text(tab.navigationTitle)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 28)
                                .contentShape(Capsule())
                                .background(self.selectedTab == tab ? Color.primary.opacity(0.17) : Color.clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tab.navigationTitle)
                        .accessibilityHint(tab.accessibilityHint)
                        .accessibilityAddTraits(self.selectedTab == tab ? .isSelected : [])
                    }
                }
                .padding(3)
                .background(.regularMaterial, in: Capsule())
                .fixedSize()
            }
            .naccWithoutSharedBackground()
            #endif
            // The "Action" button
            ToolbarItem(placement: .navigationBarTrailing) {
                #if targetEnvironment(macCatalyst)
                NACC_CatalystActionButton(label: "SLUG-ACC-SHARE-IMAGE-LABEL".localizedVariant,
                                          hint: "SLUG-ACC-TABS-ACTION-BUTTON".localizedVariant) { button in
                    button.share(self._myActivityItems)
                }
                .disabled(nil == self._renderedImages[self.selectedTab])
                #else
                Button {
                    self._showingShareSheet = true
                } label: {
                    NACC_ActionIcon()
                }
                .disabled(nil == self._renderedImages[self.selectedTab])
                .accessibilityLabel("SLUG-ACC-SHARE-IMAGE-LABEL".localizedVariant)
                .accessibilityHint("SLUG-ACC-TABS-ACTION-BUTTON".localizedVariant)
                #endif
            }
            .naccWithoutSharedBackground()
        }
        #if !targetEnvironment(macCatalyst)
        .sheet(isPresented: self.$_showingShareSheet) {
            NACC_ActivityView(activityItems: self._myActivityItems)
        }
        #endif
    }
}

/* ###################################################################################################################################### */
// MARK: - Tab Index Enum -
/* ###################################################################################################################################### */
/**
 This provides numerical indexes for each of the image display tabs.
 */
enum NACC_TabIndexes: Int {
    /* ################################################################## */
    /**
     Undefined (no tab selected).
     */
    case undefined = -1
    
    /* ################################################################## */
    /**
     Shows a horizontally-arrayed image of all earned keytags.
     */
    case keytagArray
    
    /* ################################################################## */
    /**
     Shows a scrollable vertical strip of all earned keytags.
     */
    case keytagStrip
    
    /* ################################################################## */
    /**
     Shows a horizontally-arrayed image of all the earned medallions.
     */
    case medallionArray
}

/* ###################################################################################################################################### */
// MARK: - Extension To Add NavBar Names -
/* ###################################################################################################################################### */
extension NACC_TabIndexes {
    /* ################################################################## */
    /**
     Describes the layout opened by each tab. An undefined selection has no visible control.
     */
    var accessibilityHint: String {
        switch self {
        case .keytagArray: "SLUG-ACC-Keytag-Array".localizedVariant
        case .keytagStrip: "SLUG-ACC-Keytag-Strip".localizedVariant
        case .medallionArray: "SLUG-ACC-Medallions".localizedVariant
        case .undefined: ""
        }
    }

    /* ################################################################## */
    /**
     This returns a string, containing a name to use for the tab.
     */
    var navigationTitle: String {
        switch self {
        case .undefined:
            return "ERROR"
        case .keytagArray:
            return NACC_KeytagArrayTabView.tabName
        case .keytagStrip:
            return NACC_KeytagStripTabView.tabName
        case .medallionArray:
            return NACC_MedallionTabView.tabName
        }
    }
    /* ################################################################## */
    /**
     This returns a string, containing a name to use for the image.
     */
    var imageName: String {
        switch self {
        case .undefined:
            return "ERROR"
        case .keytagArray:
            return NACC_KeytagArrayTabView.tabImageName
        case .keytagStrip:
            return NACC_KeytagStripTabView.tabImageName
        case .medallionArray:
            return NACC_MedallionTabView.tabImageName
        }
    }
}

/* ###################################################################################################################################### */
// MARK: - Common Base Protocol For All Views -
/* ###################################################################################################################################### */
/**
 */
fileprivate protocol NACC_TabViewProtocol {
    /* ################################################################## */
    /**
     The name for this TabView
     */
    static var tabName: String { get }

    /* ################################################################## */
    /**
     The name for this TabView's icon image.
     */
    static var tabImageName: String { get }
}

/* ################################################################################################################################## */
// MARK: NACC_CleantimeRenderedImageView
/* ################################################################################################################################## */
/**
 Renders the selected recognition for sharing and displays a zoomable preview when the image is ready.
 */
fileprivate struct NACC_CleantimeRenderedImageView: View {
    /* ################################################################## */
    /**
     The underlying UIKit cleantime view that does the actual drawing.
     */
    private let cleantimeView: LGV_UICleantimeImageViewBase

    /* ################################################################## */
    /**
     The image displayed here and shared by the containing results tab.
     */
    @Binding var image: UIImage?

    /* ################################################################## */
    /**
     The active session date used for rendering.
     */
    let selectedDate: Date

    /* ################################################################## */
    /**
     The localized name of the recognition displayed by this view.
     */
    let accessibilityLabel: String

    /* ################################################################## */
    /**
     Creates the renderer for a recognition tab.

     - parameter selectedDate: The cleandate used for the artwork and its spoken description.
     - parameter image: The tab's cached image, also used for sharing.
     - parameter accessibilityLabel: The localized name of this tab's recognition.
     - parameter makeCleantimeView: Builds the renderer for the selected type of recognition.
     */
    init(selectedDate: Date, image: Binding<UIImage?>, accessibilityLabel: String, makeCleantimeView: () -> LGV_UICleantimeImageViewBase) {
        self.selectedDate = selectedDate
        self.accessibilityLabel = accessibilityLabel
        self._image = image
        self.cleantimeView = makeCleantimeView()
    }

    /* ################################################################## */
    /**
     Shows the zoomable image once the renderer finishes, with a spinner while waiting.
     */
    var body: some View {
        AppBackground(alignment: nil == self.image ? .center : .top) {
            Group {
                if let image = self.image {
                    NACC_ZoomableCleantimeImage(image: image,
                                                label: self.accessibilityLabel,
                                                report: LGV_UICleantimeDateReportString().naCleantimeText(beginDate: self.selectedDate) ?? "SLUG-REPORT-UNAVAILABLE".localizedVariant)
                } else {
                    ProgressView()
                        .progressViewStyle(.circular)
                }
            }
        }
        .onAppear {
            if nil == self.image {
                self._prepareRenderer()
            }
        }
    }

    /* ################################################################## */
    /**
     Renders the earned awards and saves the complete image in the tab's binding on the main queue.
     */
    private func _prepareRenderer() {
        let calculator = LGV_CleantimeDateCalc(startDate: self.selectedDate).cleanTime
        cleantimeView.totalDays = calculator.totalDays
        cleantimeView.totalMonths = calculator.totalMonths
        cleantimeView.renderingCallback = { inImage in
            guard let image = inImage else { return }
            DispatchQueue.main.async {
                self.image = image
            }
        }

        cleantimeView.layoutSubviews()
    }
}

/* ################################################################################################################################## */
// MARK: NACC_ZoomableCleantimeImage
/* ################################################################################################################################## */
/**
 Gives each recognition tab its own pinch and pan state while keeping the original image available for sharing.
 */
fileprivate struct NACC_ZoomableCleantimeImage: UIViewRepresentable {
    /* ################################################################## */
    /**
     The complete keytag or medallion image rendered for this tab.
     */
    let image: UIImage

    /* ################################################################## */
    /**
     The localized name of the recognition for VoiceOver.
     */
    let label: String

    /* ################################################################## */
    /**
     The cleantime described by the image, read aloud with its label.
     */
    let report: String

    /* ################################################################## */
    /**
     Configures pinch and pan gestures and lets users double-tap anywhere in the viewing area to restore the opening view.

     - parameter context: The SwiftUI environment for this tab.
     - returns: A scroll view that stops at twice the opening size, even during a pinch.
     */
    func makeUIView(context: Context) -> ZoomScrollView {
        let scrollView = ZoomScrollView()
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.maximumZoomScale = 2
        scrollView.bouncesZoom = false
        scrollView.delegate = scrollView
        scrollView.addSubview(scrollView.imageView)
        // Long strips can shrink to a small fraction of their original height.
        scrollView.imageView.layer.minificationFilter = .trilinear

        // A fully zoomed-out keytag strip can be just a few points wide. Include the space beside it.
        let doubleTap = UITapGestureRecognizer(target: scrollView, action: #selector(ZoomScrollView.resetZoom))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)

        // VoiceOver uses double-tap for activation, so offer the same reset in its Actions menu.
        scrollView.imageView.isAccessibilityElement = true
        scrollView.imageView.accessibilityCustomActions = [
            UIAccessibilityCustomAction(name: "SLUG-ACC-RESET-ZOOM".localizedVariant) { [weak scrollView] _ in
                guard let scrollView else { return false }
                scrollView.resetZoom()
                return true
            }
        ]
        return scrollView
    }

    /* ################################################################## */
    /**
     Updates the accessible description without resetting the user's view on unrelated SwiftUI updates.

     - parameter scrollView: The scroll view belonging to this tab.
     - parameter context: The current SwiftUI environment.
     */
    func updateUIView(_ scrollView: ZoomScrollView, context: Context) {
        scrollView.accessibilityLabel = self.label
        scrollView.accessibilityHint = "SLUG-ACC-RECOGNITION-ZOOM-HINT".localizedVariant
        scrollView.imageView.accessibilityLabel = self.label
        scrollView.imageView.accessibilityValue = self.report
        scrollView.imageView.accessibilityHint = scrollView.accessibilityHint
        scrollView.display(self.image)
    }

    /* ################################################################################################################################## */
    // MARK: ZoomScrollView
    /* ################################################################################################################################## */
    /**
     Sizes the recognition against the current viewport, including after rotation or a window resize.
     */
    final class ZoomScrollView: UIScrollView, UIScrollViewDelegate {
        /* ################################################################## */
        /**
         The only view scaled by a pinch. Its untransformed bounds define 100% zoom.
         */
        let imageView = UIImageView()

        /* ################################################################## */
        /**
         The horizontal margin on each side of a full-width image at 100%.
         */
        private static let _sideInset = CGFloat(20)

        /* ################################################################## */
        /**
         The viewport used for the opening position. SwiftUI may supply several sizes as the tab appears.
         A normal pan changes the bounds origin only and must never move the image back to the end.
         */
        private var _viewportSize: CGSize = .zero

        /* ################################################################## */
        /**
         The final award is at the bottom of the artwork. Keep shorter images at the top.
         */
        private var _openingOffset: CGPoint {
            CGPoint(x: 0, y: max(0, self.contentSize.height - self.bounds.height))
        }

        /* ################################################################## */
        /**
         Schedules the initial scroll after UIKit has sized the new image and its viewport.

         - parameter image: The complete artwork, which can be passed again during unrelated SwiftUI updates.
         */
        func display(_ image: UIImage) {
            guard self.imageView.image !== image else { return }
            self.imageView.image = image
            self._viewportSize = .zero
            self.zoomScale = 1
            self.setNeedsLayout()
        }

        /* ################################################################## */
        /**
         Restores the original scale and reveals the final award, even after a pan at 100%.
         */
        @objc func resetZoom() {
            UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.25,
                           delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.zoomScale = 1
                self.layoutIfNeeded()
                self.contentOffset = self._openingOffset
            }
        }

        /* ################################################################## */
        /**
         Keeps the original width and pixel limit at 100%. Only images taller than the visible area
         need a smaller minimum scale. Preserve a fully zoomed-out view when the available space changes.
         */
        override func layoutSubviews() {
            super.layoutSubviews()
            let availableWidth = self.bounds.width - 2 * Self._sideInset
            guard let image = self.imageView.image, image.size.width > 0, image.size.height > 0,
                  availableWidth > 0, self.bounds.height > 0 else { return }

            let pixelLimitedWidth = image.size.width * min(1, image.scale / self.traitCollection.displayScale)
            let width = min(availableWidth, pixelLimitedWidth)
            let size = CGSize(width: width, height: width * image.size.height / image.size.width)
            let fitScale = min(1, self.bounds.height / size.height)
            if self.imageView.bounds.size != size || self.minimumZoomScale != fitScale {
                let wasFitted = self.zoomScale < 1 && self.zoomScale == self.minimumZoomScale
                self.imageView.bounds.size = size
                self.minimumZoomScale = fitScale
                if wasFitted || self.zoomScale < fitScale {
                    self.zoomScale = fitScale
                }
                self.contentSize = self.imageView.frame.size
            }

            // Keep narrow strips centered horizontally without changing the vertical scroll position.
            self.imageView.center = CGPoint(x: max(self.bounds.width, self.contentSize.width) / 2,
                                            y: self.contentSize.height / 2)
            if self._viewportSize != self.bounds.size {
                self._viewportSize = self.bounds.size
                if self.zoomScale == 1 {
                    self.contentOffset = self._openingOffset
                }
            }
        }

        #if !targetEnvironment(macCatalyst)
        /* ################################################################## */
        /**
         SwiftUI takes the title and image from a tab label but drops its hint. Set the hints on
         UIKit's tab items once the page is in its own tab controller, including the iPad tab bar.
         */
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard self.window != nil else { return }

            // Use the owning controller so a second window never changes this window's tabs.
            let responders = sequence(first: self as UIResponder, next: { $0.next })
            guard let controller = responders.first(where: { $0 is UITabBarController }) as? UITabBarController else { return }
            for (index, item) in (controller.tabBar.items ?? []).enumerated() {
                guard let tab = NACC_TabIndexes(rawValue: index) else { continue }
                item.accessibilityLabel = tab.navigationTitle
                item.accessibilityHint = tab.accessibilityHint
            }
            if #available(iOS 18.0, *) {
                for (index, item) in controller.tabs.enumerated() {
                    guard let tab = NACC_TabIndexes(rawValue: index) else { continue }
                    item.accessibilityLabel = tab.navigationTitle
                    item.accessibilityHint = tab.accessibilityHint
                }
            }
        }
        #endif

        /* ################################################################## */
        /**
         Selects the rendered artwork for UIKit's pinch gesture.

         - parameter scrollView: The scroll view requesting its zoom target.
         - returns: The image view that can be scaled and panned.
         */
        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            self.imageView
        }
    }
}

/* ###################################################################################################################################### */
// MARK: - Keytag Array View -
/* ###################################################################################################################################### */
/**
 Displays a horizontally-oriented array of earned keytags
 */
fileprivate struct NACC_KeytagArrayTabView: View, NACC_TabViewProtocol {
    /* ################################################################## */
    /**
     The active session date and this tab's rendered image.
     */
    let selectedDate: Date
    @Binding var image: UIImage?

    /* ################################################################## */
    /**
     The tab name.
     */
    static var tabName = "SLUG-TAB-0".localizedVariant

    /* ################################################################## */
    /**
     The name of the image to show for the tab icon.
     */
    static var tabImageName = "KeytagArray"

    /* ################################################################## */
    /**
     Returns the image in a scroller, or a progress view, if still rendering.
     */
    var body: some View {
        NACC_CleantimeRenderedImageView(selectedDate: self.selectedDate, image: self.$image, accessibilityLabel: Self.tabName) {
            let view = LGV_UIMultipleCleantimeKeytagImageView()
            view.keytagsAreAVerticalStrip = false
            return view
        }
    }
}

/* ###################################################################################################################################### */
// MARK: - Keytag Strip View -
/* ###################################################################################################################################### */
/**
 Displays a vertically-oriented strip of earned keytags
 */
fileprivate struct NACC_KeytagStripTabView: View, NACC_TabViewProtocol {
    /* ################################################################## */
    /**
     The active session date and this tab's rendered image.
     */
    let selectedDate: Date
    @Binding var image: UIImage?

    /* ################################################################## */
    /**
     The tab name.
     */
    static var tabName = "SLUG-TAB-1".localizedVariant

    /* ################################################################## */
    /**
     The name of the image to show for the tab icon.
     */
    static var tabImageName = "SingleKeytag"

    /* ################################################################## */
    /**
     Returns the image in a scroller, or a progress view, if still rendering.
     */
    var body: some View {
        NACC_CleantimeRenderedImageView(selectedDate: self.selectedDate, image: self.$image, accessibilityLabel: Self.tabName) {
            let view = LGV_UIMultipleCleantimeKeytagImageView()
            view.keytagsAreAVerticalStrip = true
            return view
        }
    }
}

/* ###################################################################################################################################### */
// MARK: - Medallion Array View -
/* ###################################################################################################################################### */
/**
 Displays a horizontally-oriented array of earned medallions
 */
fileprivate struct NACC_MedallionTabView: View, NACC_TabViewProtocol {
    /* ################################################################## */
    /**
     The active session date and this tab's rendered image.
     */
    let selectedDate: Date
    @Binding var image: UIImage?

    /* ################################################################## */
    /**
     The tab name.
     */
    static var tabName = "SLUG-TAB-2".localizedVariant

    /* ################################################################## */
    /**
     The name of the image to show for the tab icon.
     */
    static var tabImageName = "Medallion"

    /* ################################################################## */
    /**
     Returns the image in a scroller, or a progress view, if still rendering.
     */
    var body: some View {
        NACC_CleantimeRenderedImageView(selectedDate: self.selectedDate, image: self.$image, accessibilityLabel: Self.tabName) { LGV_UICleantimeMultipleMedallionsImageView() }
    }
}
