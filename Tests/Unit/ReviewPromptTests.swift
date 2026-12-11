import XCTest
@testable import marble

final class ReviewPromptTests: XCTestCase {
    func testReviewRequiresSuccessOnAnotherDayAndRespectsCooldown() {
        let now = Date(timeIntervalSince1970: 1_787_000_000)
        XCTAssertFalse(ReviewPrompt.shouldRequest(firstSuccess: nil, lastRequestAt: nil, now: now))
        XCTAssertFalse(ReviewPrompt.shouldRequest(firstSuccess: now, lastRequestAt: nil, now: now))
        let later = now.addingTimeInterval(86_400)
        XCTAssertTrue(ReviewPrompt.shouldRequest(firstSuccess: now, lastRequestAt: nil, now: later))
        XCTAssertFalse(ReviewPrompt.shouldRequest(firstSuccess: now, lastRequestAt: now, now: later))
        XCTAssertTrue(ReviewPrompt.shouldRequest(firstSuccess: now, lastRequestAt: now, now: now.addingTimeInterval(ReviewPrompt.cooldown)))
    }
}
