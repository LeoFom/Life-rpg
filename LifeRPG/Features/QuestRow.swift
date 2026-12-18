import SwiftUI

struct QuestRow: View {
    let quest: Quest
    let onToggle: @MainActor () -> Void

    var body: some View {
        Button {
            onToggle()
        } label: {
            LifeCard {
                HStack(spacing: 12) {
                    Image(systemName: quest.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .foregroundStyle(LifeTheme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title).font(.headline)
                        if !quest.detailText.isEmpty {
                            Text(quest.detailText)
                                .font(.subheadline)
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                        if let due = quest.dueAt {
                            Text(due, style: .date)
                                .font(.caption)
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 4)
                    Text("+\(RewardPolicyV1.questXP(quest.difficulty))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(LifeTheme.accent)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(quest.title) + Text(", ")
            + Text(LocalizedStringKey(quest.isCompleted ? "quest.undo" : "quest.complete")))
    }
}
