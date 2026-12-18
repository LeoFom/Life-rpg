import SwiftUI

struct RecurringQuestRow: View {
    let occurrence: QuestOccurrence
    var showDate = false
    let onToggle: @MainActor () -> Void

    var body: some View {
        Button {
            onToggle()
        } label: {
            LifeCard {
                HStack(spacing: 12) {
                    Image(systemName: occurrence.isCompleted ? "checkmark.circle.fill" : "arrow.triangle.2.circlepath")
                        .font(.system(size: 28))
                        .foregroundStyle(LifeTheme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(occurrence.title).font(.headline)
                        Text(showDate ? occurrence.localDay : String(localized: "quest.recurring"))
                            .font(.subheadline)
                            .foregroundStyle(LifeTheme.textSecondary)
                        if !occurrence.detailText.isEmpty {
                            Text(occurrence.detailText)
                                .font(.subheadline)
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 4)
                    Text("+\(RewardPolicyV1.questXP(occurrence.difficulty))")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(LifeTheme.accent)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(occurrence.title) + Text(", ")
            + Text(LocalizedStringKey(occurrence.isCompleted ? "quest.undo" : "quest.complete")))
    }
}
