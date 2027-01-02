import XCTest
@testable import Externalize

/// 저장소를 비우고 시작해, 끝나면 있던 것을 되돌려 놓는다.
class StoreTestCase: XCTestCase {
    private static let keys = ["thoughts.v1", "memos.v1", "decisions.v1", "resolved.count", "resolved.day", "resolved.total"]
    private var saved: [String: Any] = [:]
    let store = MemoRepository.shared

    override func setUp() {
        for key in Self.keys {
            saved[key] = AppGroup.defaults.object(forKey: key)
            AppGroup.defaults.removeObject(forKey: key)
        }
    }

    override func tearDown() {
        for key in Self.keys { AppGroup.defaults.set(saved[key], forKey: key) }
    }
}

final class CaptureTests: StoreTestCase {
    @MainActor
    func testWhatIsWrittenIsThereAfterReopening() {
        MemoModel().capture("  치과 예약  ")
        XCTAssertEqual(MemoModel().open.map(\.text), ["치과 예약"])
    }

    @MainActor
    func testBlankIsNotKept() {
        MemoModel().capture("   ")
        XCTAssertTrue(store.load().isEmpty)
    }

    func testTheOldestWaitsFirst() {
        store.add(Memo(text: "나중", createdAt: .now))
        store.add(Memo(text: "먼저", createdAt: .now.addingTimeInterval(-60)))
        XCTAssertEqual(store.open().map(\.text), ["먼저", "나중"])
    }
}

final class SettleTests: StoreTestCase {
    @MainActor
    func testDoneAndDroppedLeaveTheListAndStayInTheLog() {
        let model = MemoModel()
        model.capture("하나"); model.capture("둘")
        model.complete(model.open[0])
        model.drop(model.open[0])

        XCTAssertTrue(MemoModel().open.isEmpty)
        XCTAssertEqual(DecisionLog.shared.load().map(\.outcome), [.dropped, .done])
        XCTAssertEqual(model.resolvedToday, 2)
    }

    @MainActor
    func testABroughtBackThoughtWaitsAgain() throws {
        let model = MemoModel()
        model.capture("되살릴 것")
        model.drop(model.open[0])
        model.bringBack(try XCTUnwrap(DecisionLog.shared.load().first))

        XCTAssertEqual(MemoModel().open.map(\.text), ["되살릴 것"])
        XCTAssertTrue(DecisionLog.shared.load().isEmpty)
    }
}

final class ScheduleTests: StoreTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }
    private func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour))!
    }

    @MainActor
    func testAScheduledThoughtStepsAsideAndComesBack() {
        let model = MemoModel()
        model.capture("미룰 것")
        model.schedule(model.open[0], at: .now.addingTimeInterval(3_600))
        XCTAssertTrue(model.open.isEmpty)
        XCTAssertEqual(model.scheduled.first?.postponeCount, 1)

        model.refresh(now: .now.addingTimeInterval(3_700))
        XCTAssertEqual(model.open.map(\.text), ["미룰 것"])
    }

    func testReadyMadeTimes() {
        // 2027-01-02 은 토요일
        XCTAssertEqual(ScheduleOption.tomorrowMorning.date(from: date(2, 12), calendar: calendar), date(3, 9))
        XCTAssertEqual(ScheduleOption.nextWeek.date(from: date(2, 12), calendar: calendar), date(4, 9))
        XCTAssertEqual(ScheduleOption.thisWeekend.date(from: date(2, 12), calendar: calendar), date(9, 10))
        XCTAssertNil(ScheduleOption.tonight.date(from: date(2, 23), calendar: calendar))
    }

    func testEveningReminderIsOnceADayFromTheNextOne() {
        let time = ReviewSettings.time
        defer { ReviewSettings.time = time }
        ReviewSettings.time = DateComponents(hour: 21, minute: 0)

        XCTAssertEqual(ReminderScheduler.reviewDates(from: date(2, 20), calendar: calendar).first, date(2, 21))
        let late = ReminderScheduler.reviewDates(from: date(2, 22), calendar: calendar)
        XCTAssertEqual(late.first, date(3, 21))
        XCTAssertEqual(late.count, 7)
    }
}
