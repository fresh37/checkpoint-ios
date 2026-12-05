//
//  ProgressGraphControls.swift
//  Checkpoint
//
//  Readout header and range presets for ProgressGraphView.
//

import SwiftUI

struct GraphReadout {
    let value: String
    let accent: String
    let detail: String
}

struct GraphReadoutView: View {
    let readout: GraphReadout
    let showsReset: Bool
    let onReset: () -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(readout.value)
                    .font(.system(size: 40, weight: .light))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .contentTransition(.numericText())
                HStack(spacing: 4) {
                    if !readout.accent.isEmpty {
                        Text(readout.accent)
                            .fontWeight(.medium)
                            .foregroundColor(theme.accent)
                    }
                    Text(readout.detail)
                        .foregroundColor(.white.opacity(0.55))
                }
                .font(.system(size: 14))
                .lineLimit(1)
                .frame(height: 20, alignment: .leading)
            }
            Spacer(minLength: 12)
            if showsReset {
                Button("Reset", action: onReset)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(theme.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showsReset)
    }
}

/// 1W / 1M / 3M / 6M / All selector. `selection == nil` means a custom
/// (pinched or panned) range, so no segment is highlighted.
struct GraphPresetPicker: View {
    let selection: GraphRange?
    let onSelect: (GraphRange) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(GraphRange.allCases) { range in
                let isOn = selection == range
                Button {
                    onSelect(range)
                } label: {
                    Text(range.rawValue)
                        .font(.system(size: 14, weight: isOn ? .semibold : .regular))
                        .foregroundColor(.white.opacity(isOn ? 0.95 : 0.6))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 9)
                                .fill(.white.opacity(isOn ? 0.14 : 0))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(range.accessibilityName)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.white.opacity(0.06))
        )
    }
}
