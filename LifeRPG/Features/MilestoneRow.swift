import SwiftUI

struct MilestoneRow: View {
    let milestone: Milestone
    let onToggle: @MainActor () -> Void
    let onEdit: @MainActor () -> Void
    let onArchive: @MainActor () -> Void

    var body: some View {
        LifeCard {
            HStack(spacing: 8) {
                Button {
                    onToggle()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: milestone.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 28))
                            .foregroundStyle(LifeTheme.accent)
                            .frame(minWidth: 44, minHeight: 44)
                            .accessibilityHidden(true)
                        Text(milestone.title)
                            .foregroundStyle(LifeTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(milestone.title) + Text(", ")
                    + Text(LocalizedStringKey(milestone.isCompleted ? "path.undoMilestone" : "path.completeMilestone")))

                Menu("path.milestoneOptions", systemImage: "ellipsis") {
                    Button("path.editMilestone", action: onEdit)
                    Button("path.archiveMilestone", role: .destructive, action: onArchive)
                }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
            }
        }
    }
}
