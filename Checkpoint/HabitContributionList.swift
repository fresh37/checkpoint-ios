//
//  HabitContributionList.swift
//  Checkpoint
//
//  "By habit" breakdown under the progress graph. Archived habits are
//  labelled "Removed" with a neutral bar.
//

import SwiftUI

struct HabitContributionList: View {
    let contributions: [HabitContribution]

    @Environment(\.appTheme) private var theme

    private var maxCents: Int { max(contributions.first?.cents ?? 1, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("BY HABIT")
                .font(.system(size: 12, weight: .medium))
                .tracking(0.4)
                .foregroundColor(.white.opacity(0.55))

            if contributions.isEmpty {
                Text("Nothing earned in this range.")
                    .font(.system(size: 15, weight: .light))
                    .foregroundColor(.white.opacity(0.5))
            }

            ForEach(contributions) { contribution in
                row(contribution)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ contribution: HabitContribution) -> some View {
        VStack(spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(contribution.name)
                    .font(.system(size: 15))
                    .foregroundColor(.white.opacity(0.85))
                if contribution.isArchived {
                    Text("Removed")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                }
                Spacer()
                Text((Double(contribution.cents) / 100).formatted(.currency(code: "USD")))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white.opacity(0.75))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.06))
                    Capsule()
                        .fill(contribution.isArchived ? Color.white.opacity(0.3) : theme.accent)
                        .frame(width: geo.size.width * CGFloat(contribution.cents) / CGFloat(maxCents))
                }
            }
            .frame(height: 3)
        }
        .accessibilityElement(children: .combine)
    }
}
