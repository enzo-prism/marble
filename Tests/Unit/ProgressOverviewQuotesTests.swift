import XCTest
import UIKit
import SwiftUI
@testable import marble

@MainActor
final class ProgressOverviewQuotesTests: XCTestCase {
    func testOverviewExcludesEmilyDickinsonAndPreservesOtherQuotesInOrder() {
        let shared = DailyHighlightQuoteLibrary.sessionQuotes
        let overview = ProgressOverviewQuotes.sessionQuotes
        XCTAssertTrue(shared.contains { $0.id == "dickinson-hope-feathers" })
        XCTAssertFalse(overview.contains { $0.author == "Emily Dickinson" })
        XCTAssertEqual(overview, shared.filter { $0.id != "dickinson-hope-feathers" })
    }

    func testFiltersByRenderedWidthAndPreservesSessionOrder() {
        let font = ProgressOverviewQuotes.font(pointSize: 12)
        let short = quote("short", "Keep going.")
        let long = quote("long", "A very long quote that cannot fit within this narrow overview footer.")
        let other = quote("other", "Begin.")
        let result = ProgressOverviewQuotes.fitting([short, long, other], width: 100, font: font)
        XCTAssertEqual(result, [short, other])
    }

    func testRejectsExplicitLineBreaksAndInvalidWidths() {
        let quotes = [quote("one", "Go."), quote("two", "Go.\nNow."), quote("empty", "")]
        let font = ProgressOverviewQuotes.font(pointSize: 12)
        XCTAssertEqual(ProgressOverviewQuotes.fitting(quotes, width: 300, font: font).map(\.id), ["one"])
        for width: CGFloat in [0, -1, .nan, .infinity] {
            XCTAssertTrue(ProgressOverviewQuotes.fitting(quotes, width: width, font: font).isEmpty)
        }
    }

    func testDynamicTypeAndBoldTextOnlyAllowCompleteFittingQuotes() {
        for size: CGFloat in [12, 15, 17, 20, 40, 60] {
            for bold in [false, true] {
                let font = ProgressOverviewQuotes.font(pointSize: size, bold: bold)
                for width: CGFloat in [250, 327, 500] {
                    let result = ProgressOverviewQuotes.fitting(DailyHighlightQuoteLibrary.all, width: width, font: font)
                    for quote in result {
                        XCTAssertLessThanOrEqual(ceil((quote.text as NSString).size(withAttributes: [.font: font]).width) + 2, width)
                    }
                }
            }
        }
        XCTAssertFalse(ProgressOverviewQuotes.fitting(DailyHighlightQuoteLibrary.all, width: 250, font: ProgressOverviewQuotes.font(pointSize: 12)).isEmpty)
        XCTAssertTrue(ProgressOverviewQuotes.fitting(DailyHighlightQuoteLibrary.all, width: 3, font: ProgressOverviewQuotes.font(pointSize: 60)).isEmpty)
    }

    func testQuotesUseTheSystemFamilyAndRespectBoldText() {
        for size: CGFloat in [12, 15, 40] {
            for bold in [false, true] {
                let font = ProgressOverviewQuotes.font(pointSize: size, bold: bold)
                XCTAssertEqual(font.familyName, UIFont.systemFont(ofSize: size).familyName)
                XCTAssertTrue(font.fontDescriptor.symbolicTraits.contains(.traitItalic))
                XCTAssertEqual(font.fontDescriptor.symbolicTraits.contains(.traitBold), bold)
                XCTAssertEqual(font.pointSize, size)
            }
        }
    }

    func testOverviewCanRotateOnANarrowPhone() {
        for bold in [false, true] {
            let font = ProgressOverviewQuotes.font(pointSize: 15, bold: bold)
            let eligible = ProgressOverviewQuotes.fitting(ProgressOverviewQuotes.sessionQuotes, width: 288, font: font)
            XCTAssertGreaterThan(eligible.count, 1)
        }
    }

    func testAll25AthleteQuotesFitANarrowPhoneAtDefaultCaptionSize() {
        // Use rendered glyph widths, not character counts: long wide-letter
        // quotes must not quietly enter a catalog that never displays on a phone.
        XCTAssertEqual(AthleteQuotes.quotes.count, 25)
        for bold in [false, true] {
            let font = ProgressOverviewQuotes.font(pointSize: 12, bold: bold)
            let fitting = ProgressOverviewQuotes.fitting(AthleteQuotes.quotes, width: 250, font: font)
            XCTAssertEqual(fitting.map(\.id), AthleteQuotes.quotes.map(\.id))
        }
    }

    func testNewProgressQuotesFitBothSurfacesOnANarrowPhone() {
        let additions = ProgressQuotes.quotes
        XCTAssertEqual(additions.count, 96)
        XCTAssertTrue(Set(additions.map(\.id)).isSubset(of: Set(DailyHighlightQuoteLibrary.all.map(\.id))))

        for bold in [false, true] {
            for (size, width): (CGFloat, CGFloat) in [(15, 288), (12, 250)] {
                let font = ProgressOverviewQuotes.font(pointSize: size, bold: bold)
                let fitting = ProgressOverviewQuotes.fitting(additions, width: width, font: font)
                let missing = additions.filter { !fitting.contains($0) }
                XCTAssertTrue(missing.isEmpty, "Quotes too wide at \(size) pt, bold \(bold): \(missing.map(\.text))")
            }
        }
    }

    func testTrainingQuotesFitBothSurfacesWithRoomToSpare() {
        let training = TrainingQuotes.quotes
        XCTAssertEqual(training.count, 50)
        XCTAssertEqual(Array(DailyHighlightQuoteLibrary.all.suffix(training.count)), training)

        // Reserve space inside the 288 pt overview, even in Bold Text.
        // Also exercise the larger overview font and the Daily Highlights caption.
        for bold in [false, true] {
            for (size, width): (CGFloat, CGFloat) in [(15, 250), (18, 288), (12, 250)] {
                let font = ProgressOverviewQuotes.font(pointSize: size, bold: bold)
                let fitting = ProgressOverviewQuotes.fitting(training, width: width, font: font)
                let missing = training.filter { !fitting.contains($0) }
                XCTAssertTrue(missing.isEmpty, "Too wide at \(size) pt, bold \(bold): \(missing.map(\.id))")
            }
        }
    }

    func testAthleteQuotesBecomeIneligibleInsteadOfShrinkingWhenTextGrows() {
        let font = ProgressOverviewQuotes.font(pointSize: 40, bold: true)
        let fitting = ProgressOverviewQuotes.fitting(AthleteQuotes.quotes, width: 250, font: font)
        XCTAssertLessThan(fitting.count, AthleteQuotes.quotes.count)
        for quote in fitting {
            XCTAssertLessThanOrEqual(ceil((quote.text as NSString).size(withAttributes: [.font: font]).width) + 2, 250)
        }
        // Widening the layout recovers quotes in their original session order.
        XCTAssertEqual(
            ProgressOverviewQuotes.fitting(AthleteQuotes.quotes, width: 2_000, font: font),
            AthleteQuotes.quotes
        )
    }

    func testBothRotatorStylesHideAPoolThatCannotFit() {
        let tooWide = quote("too-wide", String(repeating: "Wide quote ", count: 20))
        for centered in [false, true] {
            let hidden = UIHostingController(rootView: DailyHighlightQuoteRotator(
                day: Date(timeIntervalSince1970: 0),
                centered: centered,
                quotePool: [tooWide],
                availableWidth: 100
            ))
            let visible = UIHostingController(rootView: DailyHighlightQuoteRotator(
                day: Date(timeIntervalSince1970: 0),
                centered: centered,
                quotePool: [quote("fits", "Go.")],
                availableWidth: 100
            ))
            let proposal = CGSize(width: 100, height: 1_000)
            XCTAssertEqual(hidden.sizeThatFits(in: proposal).height, 0)
            XCTAssertGreaterThanOrEqual(visible.sizeThatFits(in: proposal).height, 44)
        }
    }

    private func quote(_ id: String, _ text: String) -> DailyHighlightQuote {
        DailyHighlightQuote(id: id, text: text, author: "Author", source: "Source", sourceURL: "https://example.com")
    }
}
