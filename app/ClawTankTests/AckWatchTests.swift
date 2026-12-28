// The "client isn't showing the video" warning: once, only when nothing is acknowledged.

import XCTest
@testable import ClawTank

final class AckWatchTests: XCTestCase {
    func testWarnsOnceAfterFiveSecondsWithoutAnyAcknowledgement() {
        var watch = AckWatch()
        XCTAssertFalse(watch.tick(sent: 0, acknowledged: 0), "nothing sent yet")
        let ticks = (1...8).map { _ in watch.tick(sent: 3, acknowledged: 0) }
        XCTAssertEqual(ticks.firstIndex(of: true), 4)
        XCTAssertEqual(ticks.filter { $0 }.count, 1)
    }

    func testWarnsWhenEveryFrameIsRefused() {
        var watch = AckWatch()
        XCTAssertTrue((1...5).map { _ in watch.tick(sent: 0, acknowledged: 0, refused: 5) }.last == true)
    }

    func testStaysQuietWhenTheClientAcknowledges() {
        var watch = AckWatch()
        XCTAssertFalse((1...10).contains { _ in watch.tick(sent: 30, acknowledged: 29) })
    }
}
