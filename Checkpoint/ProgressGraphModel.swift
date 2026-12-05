//
//  ProgressGraphModel.swift
//  Checkpoint
//
//  Pure date-window and axis math behind ProgressGraphView.
//

import Foundation

enum GraphRange: String, CaseIterable, Identifiable {
    case week = "1W"
    case month = "1M"
    case threeMonths = "3M"
    case sixMonths = "6M"
    case all = "All"

    var id: String { rawValue }

    /// Window length in days; `nil` means the goal's full history.
    var days: Int? {
        switch self {
        case .week: 7
        case .month: 30
        case .threeMonths: 91
        case .sixMonths: 182
        case .all: nil
        }
    }

    var accessibilityName: String {
        switch self {
        case .week: "1 week"
        case .month: "1 month"
        case .threeMonths: "3 months"
        case .sixMonths: "6 months"
        case .all: "All time"
        }
    }
}

struct ChartPoint: Identifiable {
    let date: Date
    let dollars: Double
    var id: Date { date }
}

struct GraphAxis {
    let domain: ClosedRange<Double>
    let ticks: [Double]
}

struct GraphWindow {
    let start: Int
    let end: Int
}

struct ProgressGraphModel {
    static let secondsPerDay: TimeInterval = 86_400

    let totals: [DailyTotal]
    let targetCents: Int
    var calendar = Calendar.current

    // MARK: - Domain

    var domainStart: Date {
        totals.first?.day ?? calendar.startOfDay(for: .now)
    }

    var domainEnd: Date {
        let lastDay = totals.last?.day ?? calendar.startOfDay(for: .now)
        return lastDay.addingTimeInterval(Self.secondsPerDay)
    }

    var maxDays: Double { Double(max(totals.count, 1)) }

    var minDays: Double { min(3, maxDays) }

    /// Presets longer than the goal's history are capped at its full length.
    func span(for range: GraphRange) -> Double {
        min(Double(range.days ?? totals.count), maxDays)
    }

    func presetStart(for range: GraphRange) -> Date {
        domainEnd.addingTimeInterval(-span(for: range) * Self.secondsPerDay)
    }

    func clampedStart(_ date: Date, visibleDays: Double) -> Date {
        let latest = domainEnd.addingTimeInterval(-visibleDays * Self.secondsPerDay)
        return min(max(date, domainStart), max(latest, domainStart))
    }

    // MARK: - Indices

    func index(for date: Date) -> Int {
        let days = calendar.dateComponents([.day], from: domainStart, to: calendar.startOfDay(for: date)).day ?? 0
        return min(max(days, 0), max(totals.count - 1, 0))
    }

    /// First and last day inside the visible window. A two-hour tolerance
    /// absorbs daylight-saving shifts in the scroll position.
    func window(scrollPosition: Date, visibleDays: Double) -> GraphWindow {
        let tolerance: TimeInterval = 7_200
        let start = index(for: scrollPosition.addingTimeInterval(tolerance))
        let endDate = scrollPosition.addingTimeInterval(visibleDays * Self.secondsPerDay - tolerance)
        return GraphWindow(start: start, end: max(start, index(for: endDate)))
    }

    /// Running total just before the given day began.
    func centsBefore(_ index: Int) -> Int {
        guard index > 0 else { return totals.first.map { $0.cents - $0.earnedCents } ?? 0 }
        return totals[index - 1].cents
    }

    /// Exclusive end date of the window's last day.
    func endDate(of window: GraphWindow) -> Date {
        let lastDay = totals[window.end].day
        return calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay.addingTimeInterval(Self.secondsPerDay)
    }

    // MARK: - Chart data

    /// Daily points plus a trailing point so the last day's step is drawn.
    var chartPoints: [ChartPoint] {
        var points = totals.map { ChartPoint(date: $0.day, dollars: Double($0.cents) / 100) }
        if let last = totals.last {
            points.append(ChartPoint(date: domainEnd, dollars: Double(last.cents) / 100))
        }
        return points
    }

    /// "All" starts at $0 and reaches the goal; shorter windows fit the
    /// visible change so a slow week still reads as movement.
    func axis(for window: GraphWindow, showsAll: Bool) -> GraphAxis {
        var low = 0.0
        var high = Double(targetCents)
        if !totals.isEmpty {
            let before = Double(centsBefore(window.start))
            let end = Double(totals[window.end].cents)
            if showsAll {
                high = max(high, end)
            } else {
                let change = max(end - before, 1_000)
                low = max(0, before - change * 0.2)
                high = end + change * 0.2
            }
        }
        let step = Self.niceStep((high - low) / 3)
        let yMin = (low / step).rounded(.down) * step
        let yMax = max((high / step).rounded(.up) * step, yMin + step)
        let ticks = stride(from: yMin, through: yMax, by: step).map { $0 / 100 }
        return GraphAxis(domain: (yMin / 100)...(yMax / 100), ticks: ticks)
    }

    /// Gridline spacing in cents that yields roughly three round intervals.
    static func niceStep(_ raw: Double) -> Double {
        let steps: [Double] = [100, 200, 500, 1_000, 2_000, 2_500, 5_000, 10_000, 20_000, 25_000, 50_000, 100_000]
        if let step = steps.first(where: { $0 >= raw }) { return step }
        return pow(10, log10(raw).rounded(.up))
    }
}
