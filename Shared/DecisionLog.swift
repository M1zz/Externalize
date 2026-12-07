import Foundation

/// How a thought ended.
enum Outcome: String, Codable, Sendable {
    case done
    case dropped
}

/// A thought that got its ending. Kept so you can look back at what you settled.
struct DecisionRecord: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var text: String
    var outcome: Outcome
    var decidedAt: Date
    var createdAt: Date
    var postponeCount: Int

    /// The thought as it was, waiting for a decision again.
    var memo: Memo {
        Memo(id: id, text: text, createdAt: createdAt, postponeCount: postponeCount)
    }
}

/// Endings, newest first, in the same App Group store as the memos
/// (so the backup vault carries them too). Only the latest `limit` are kept.
struct DecisionLog: Sendable {
    static let shared = DecisionLog()
    static let limit = 500

    private let storageKey = "decisions.v1"

    func load() -> [DecisionRecord] {
        guard let data = AppGroup.defaults.data(forKey: storageKey) else { return [] }
        // 못 읽으면 빈 기록으로 본다 — 기록은 덤이고, 생각 목록을 막을 이유가 못 된다
        return (try? JSONDecoder().decode([DecisionRecord].self, from: data)) ?? []
    }

    func record(_ memo: Memo, outcome: Outcome, at date: Date = .now) {
        let entry = DecisionRecord(id: memo.id, text: memo.text, outcome: outcome, decidedAt: date,
                                   createdAt: memo.createdAt, postponeCount: memo.postponeCount)
        write([entry] + load().filter { $0.id != memo.id })
    }

    func remove(id: UUID) {
        write(load().filter { $0.id != id })
    }

    private func write(_ records: [DecisionRecord]) {
        guard let data = try? JSONEncoder().encode(Array(records.prefix(Self.limit))) else { return }
        AppGroup.defaults.set(data, forKey: storageKey)
    }
}

/// The last seven days of endings, counted.
struct WeekInsight: Equatable {
    struct Day: Identifiable, Equatable {
        let date: Date
        let done: Int
        let dropped: Int
        var id: Date { date }
    }

    /// Seven days, oldest first, ending today.
    let days: [Day]
    /// Days in a row with at least one ending. Today still counts as open until it ends.
    let streak: Int
    /// Typical time from writing it down to deciding, this week. `nil` with nothing decided.
    let medianHoursToDecide: Double?

    var done: Int { days.reduce(0) { $0 + $1.done } }
    var dropped: Int { days.reduce(0) { $0 + $1.dropped } }
    var total: Int { done + dropped }

    init(records: [DecisionRecord], now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today) ?? today }
        let byDay = Dictionary(grouping: records) { calendar.startOfDay(for: $0.decidedAt) }

        days = (-6...0).map { offset in
            let entries = byDay[day(offset)] ?? []
            return Day(date: day(offset),
                       done: entries.filter { $0.outcome == .done }.count,
                       dropped: entries.filter { $0.outcome == .dropped }.count)
        }

        // 오늘 아직 아무것도 안 끝냈어도 어제까지 이어 왔으면 끊긴 것이 아니다
        var count = 0
        var offset = byDay[today] == nil ? -1 : 0
        while byDay[day(offset)] != nil {
            count += 1
            offset -= 1
        }
        streak = count

        let weekStart = day(-6)
        let hours = records
            .filter { $0.decidedAt >= weekStart }
            .map { $0.decidedAt.timeIntervalSince($0.createdAt) / 3_600 }
            .sorted()
        medianHoursToDecide = hours.isEmpty ? nil : hours[hours.count / 2]
    }
}
