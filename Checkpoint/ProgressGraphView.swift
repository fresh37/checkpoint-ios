//
//  ProgressGraphView.swift
//  Checkpoint
//
//  Sheet charting how the active goal's savings grew over time.
//  Presets pick a window; pinch zooms, one-finger drag pans, press-and-hold
//  then drag reads a day's value, double-tap returns to the last preset.
//

import Charts
import SwiftUI

struct ProgressGraphView: View {
    let goal: HabitGoal
    private let model: ProgressGraphModel

    @Environment(\.appTheme) private var theme
    @Environment(\.dismiss)  private var dismiss

    @State private var preset: GraphRange? = .month
    @State private var lastPreset: GraphRange = .month
    @State private var visibleDays: Double
    @State private var scrollPosition: Date
    @State private var selectedDate: Date?
    @State private var pinchStartDays: Double?
    @State private var pinchCenter: Date?

    private static let secondsPerDay = ProgressGraphModel.secondsPerDay

    init(goal: HabitGoal) {
        self.goal = goal
        let model = ProgressGraphModel(totals: goal.dailyTotals(), targetCents: goal.targetCents)
        self.model = model
        _visibleDays = State(initialValue: model.span(for: .month))
        _scrollPosition = State(initialValue: model.presetStart(for: .month))
    }

    private var totals: [DailyTotal] { model.totals }

    private var currentWindow: GraphWindow {
        model.window(scrollPosition: scrollPosition, visibleDays: visibleDays)
    }

    var body: some View {
        ZStack {
            theme.background
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                header
                GraphReadoutView(readout: currentReadout, showsReset: preset == nil) { apply(lastPreset) }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                chart
                    .frame(height: 250)
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                GraphPresetPicker(selection: preset) { apply($0) }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                ScrollView {
                    HabitContributionList(contributions: windowContributions)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)
                }
                .padding(.top, 26)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("Progress")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.white)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(8)
                    .background(.white.opacity(0.08))
                    .clipShape(Circle())
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 8)
    }

    // MARK: - Readout

    private var currentReadout: GraphReadout {
        guard !totals.isEmpty else { return GraphReadout(value: money(0), accent: "", detail: "No activity yet") }
        if let selected = selectedTotal {
            let names = goal.habitNames(completedOn: selected.day)
            let date = selected.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            let earned = selected.earnedCents > 0 ? "+\(money(selected.earnedCents))" : ""
            let detail = names.isEmpty ? "\(date) · Nothing earned" : "\(date) · \(names.joined(separator: ", "))"
            return GraphReadout(value: money(selected.cents), accent: earned, detail: detail)
        }
        let window = currentWindow
        let endCents = totals[window.end].cents
        if preset == .all {
            let ratio = goal.targetCents > 0 ? Double(endCents) / Double(goal.targetCents) : 0
            return GraphReadout(value: money(endCents), accent: "\(Int((ratio * 100).rounded()))%",
                           detail: "of \(goal.formattedTarget)")
        }
        let start = totals[window.start].day.formatted(.dateTime.month(.abbreviated).day())
        let end = totals[window.end].day.formatted(.dateTime.month(.abbreviated).day())
        let change = endCents - model.centsBefore(window.start)
        return GraphReadout(value: money(endCents), accent: "+\(money(change))", detail: "\(start) – \(end)")
    }

    // MARK: - Chart

    private var chart: some View {
        let axis = model.axis(for: currentWindow, showsAll: preset == .all)
        let goalDollars = Double(goal.targetCents) / 100
        return Chart {
            ForEach(model.chartPoints) { point in
                AreaMark(
                    x: .value("Day", point.date),
                    yStart: .value("Base", axis.domain.lowerBound),
                    yEnd: .value("Saved", point.dollars)
                )
                .interpolationMethod(.stepEnd)
                .foregroundStyle(theme.accent.opacity(0.1))

                LineMark(x: .value("Day", point.date), y: .value("Saved", point.dollars))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineJoin: .round))
            }

            if axis.domain.contains(goalDollars) {
                RuleMark(y: .value("Goal", goalDollars))
                    .foregroundStyle(theme.accentLight.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .annotation(position: .top, alignment: .leading) {
                        Text("Goal")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(theme.accentLight)
                    }
            }

            if let selected = selectedTotal {
                let midday = selected.day.addingTimeInterval(Self.secondsPerDay / 2)
                RuleMark(x: .value("Selected", midday))
                    .foregroundStyle(.white.opacity(0.3))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                PointMark(x: .value("Selected", midday), y: .value("Saved", Double(selected.cents) / 100))
                    .foregroundStyle(theme.accent)
                    .symbolSize(70)
            }
        }
        .chartXScale(domain: model.domainStart...model.domainEnd)
        .chartYScale(domain: axis.domain)
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: visibleDays * Self.secondsPerDay)
        .chartScrollPosition(x: $scrollPosition)
        .chartXSelection(value: $selectedDate)
        .chartYAxis {
            AxisMarks(position: .trailing, values: axis.ticks) { value in
                AxisGridLine()
                    .foregroundStyle(.white.opacity(0.07))
                AxisValueLabel {
                    if let dollars = value.as(Double.self) {
                        Text(dollars, format: .currency(code: "USD").precision(.fractionLength(0)))
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.55))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel(format: xLabelFormat)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .sensoryFeedback(.selection, trigger: selectedIndex) { _, newIndex in
            guard let newIndex else { return false }
            return totals[newIndex].earnedCents > 0
        }
        .simultaneousGesture(pinchGesture)
        .simultaneousGesture(TapGesture(count: 2).onEnded { apply(lastPreset) })
        .onChange(of: scrollPosition) { _, newPosition in
            guard let current = preset else { return }
            let expected = model.presetStart(for: current)
            if abs(newPosition.timeIntervalSince(expected)) > Self.secondsPerDay / 2 {
                preset = nil
            }
        }
    }

    private var pinchGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if pinchStartDays == nil {
                    pinchStartDays = visibleDays
                    pinchCenter = scrollPosition.addingTimeInterval(visibleDays * Self.secondsPerDay / 2)
                }
                guard let startDays = pinchStartDays, let center = pinchCenter else { return }
                let newDays = min(max(startDays / value.magnification, model.minDays), model.maxDays)
                guard abs(newDays - visibleDays) > 0.01 else { return }
                visibleDays = newDays
                let start = center.addingTimeInterval(-newDays * Self.secondsPerDay / 2)
                scrollPosition = model.clampedStart(start, visibleDays: newDays)
                preset = nil
            }
            .onEnded { _ in
                pinchStartDays = nil
                pinchCenter = nil
            }
    }

    private var xLabelFormat: Date.FormatStyle {
        if visibleDays <= 8 { return .dateTime.weekday(.abbreviated) }
        if visibleDays <= 45 { return .dateTime.month(.abbreviated).day() }
        return .dateTime.month(.abbreviated)
    }

    // MARK: - Presets

    private func apply(_ range: GraphRange) {
        withAnimation(.easeInOut(duration: 0.35)) {
            preset = range
            lastPreset = range
            selectedDate = nil
            visibleDays = model.span(for: range)
            scrollPosition = model.presetStart(for: range)
        }
    }

    // MARK: - Helpers

    private var selectedIndex: Int? {
        guard let selectedDate, !totals.isEmpty else { return nil }
        return model.index(for: selectedDate)
    }

    private var selectedTotal: DailyTotal? {
        selectedIndex.map { totals[$0] }
    }

    private var windowContributions: [HabitContribution] {
        guard !totals.isEmpty else { return [] }
        let window = currentWindow
        return goal.contributions(from: totals[window.start].day, to: model.endDate(of: window))
    }

    private func money(_ cents: Int) -> String {
        (Double(cents) / 100).formatted(.currency(code: "USD"))
    }
}
