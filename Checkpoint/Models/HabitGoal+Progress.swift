//
//  HabitGoal+Progress.swift
//  Checkpoint
//
//  Time-series helpers for the progress graph. Includes completions from
//  archived habits so deleted habits keep counting toward the goal.
//

import Foundation

/// Running goal total at the end of one calendar day.
struct DailyTotal: Identifiable {
    let day: Date
    let cents: Int
    let earnedCents: Int

    var id: Date { day }
}

/// One habit's earnings within a date range.
struct HabitContribution: Identifiable {
    let id: UUID
    let name: String
    let cents: Int
    let isArchived: Bool
}

extension HabitGoal {
    /// One entry per day from the goal's creation through `end`, inclusive.
    func dailyTotals(through end: Date = .now, calendar: Calendar = .current) -> [DailyTotal] {
        let firstDay = calendar.startOfDay(for: createdAt)
        let lastDay = max(firstDay, calendar.startOfDay(for: end))
        let earnedByDay = Dictionary(grouping: habits.flatMap(\.completions)) {
            calendar.startOfDay(for: $0.completedAt)
        }
        .mapValues { $0.reduce(0) { $0 + $1.amountCents } }

        var running = earnedByDay.filter { $0.key < firstDay }.values.reduce(0, +)
        var totals: [DailyTotal] = []
        var day = firstDay
        while day <= lastDay {
            let earned = earnedByDay[day] ?? 0
            running += earned
            totals.append(DailyTotal(day: day, cents: running, earnedCents: earned))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return totals
    }

    /// Earnings per habit for completions in `start..<end`, largest first.
    func contributions(from start: Date, to end: Date) -> [HabitContribution] {
        habits
            .compactMap { habit -> HabitContribution? in
                let cents = habit.completions
                    .filter { $0.completedAt >= start && $0.completedAt < end }
                    .reduce(0) { $0 + $1.amountCents }
                guard cents > 0 else { return nil }
                return HabitContribution(id: habit.id, name: habit.name, cents: cents, isArchived: habit.isArchived)
            }
            .sorted { $0.cents > $1.cents }
    }

    /// Names of habits completed on the given day, in completion order.
    func habitNames(completedOn day: Date, calendar: Calendar = .current) -> [String] {
        var seen = Set<String>()
        return habits
            .flatMap(\.completions)
            .filter { calendar.isDate($0.completedAt, inSameDayAs: day) }
            .sorted { $0.completedAt < $1.completedAt }
            .compactMap(\.habit?.name)
            .filter { seen.insert($0).inserted }
    }
}
