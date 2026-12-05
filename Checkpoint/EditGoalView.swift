//
//  EditGoalView.swift
//  Checkpoint
//
//  Sheet form for editing the active goal's name and target amount.
//  Lowering the target to or below the amount saved completes the goal.
//

import SwiftData
import SwiftUI

struct EditGoalView: View {
    let goal: HabitGoal

    @Environment(\.dismiss)  private var dismiss
    @Environment(\.appTheme) private var theme

    @State private var name: String
    @State private var amountText: String

    init(goal: HabitGoal) {
        self.goal = goal
        _name = State(initialValue: goal.name)
        let dollars = Double(goal.targetCents) / 100.0
        _amountText = State(initialValue: String(format: "%.2f", dollars))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        goalSection
                        amountSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("Edit Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.accent)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveEdits() }
                        .foregroundStyle(isValid ? theme.accent : theme.textMuted)
                        .disabled(!isValid)
                }
            }
        }
        .colorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(theme.background)
    }

    // MARK: - Sections

    private var goalSection: some View {
        SettingsGroup(label: "What are you saving for?") {
            TextField("e.g. New running shoes", text: $name)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
        }
    }

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SettingsGroup(label: "Goal Amount") {
                HStack {
                    Text("$")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(theme.textMuted)
                    TextField("0.00", text: $amountText)
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(theme.textPrimary)
                        .keyboardType(.decimalPad)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
            }
            if willComplete {
                Text("You've already saved \(goal.formattedCurrent). Saving will complete this goal.")
                    .font(.system(size: 13))
                    .foregroundStyle(theme.textMuted)
                    .padding(.horizontal, 4)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: willComplete)
    }

    // MARK: - Validation & save

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)
    }

    private var isValid: Bool {
        !trimmedName.isEmpty && amountCents != nil
    }

    private var amountCents: Int? {
        guard let value = Double(amountText), value > 0 else { return nil }
        return Int((value * 100).rounded())
    }

    private var willComplete: Bool {
        guard let cents = amountCents else { return false }
        return cents <= goal.currentCents
    }

    private func saveEdits() {
        guard let cents = amountCents, !trimmedName.isEmpty else { return }
        goal.name = trimmedName
        goal.targetCents = cents
        if cents <= goal.currentCents {
            withAnimation(.easeInOut(duration: 0.55)) {
                goal.isCompleted = true
                goal.completedAt = Date()
            }
        }
        dismiss()
    }
}
