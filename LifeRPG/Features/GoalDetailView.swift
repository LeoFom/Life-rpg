import SwiftUI
import SwiftData

struct GoalDetailView: View {
    let goal: Goal
    @Environment(\.modelContext) private var context
    @Query private var allMilestones: [Milestone]
    @State private var showingNewMilestone = false
    @State private var showingGoalEditor = false
    @State private var editingMilestone: Milestone?
    @State private var confirmingArchive = false
    @State private var errorText = ""
    @State private var showError = false

    private var activeMilestones: [Milestone] {
        allMilestones.filter { $0.goalID == goal.id && !$0.isArchived }
            .sorted { $0.createdAt < $1.createdAt }
    }

    private var archivedMilestones: [Milestone] {
        allMilestones.filter { $0.goalID == goal.id && $0.isArchived }
            .sorted { $0.createdAt < $1.createdAt }
    }

    private var progress: GoalProgress {
        GoalProgress(goalID: goal.id, milestones: allMilestones)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                LifeCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(goal.title).font(.title2.bold())
                        if !goal.motivation.isEmpty {
                            Text(goal.motivation).foregroundStyle(LifeTheme.textSecondary)
                        }
                        if !goal.outcome.isEmpty {
                            Text(goal.outcome).foregroundStyle(LifeTheme.textSecondary)
                        }
                        if progress.total > 0 {
                            ProgressView(value: progress.fraction)
                                .tint(LifeTheme.accent)
                                .accessibilityLabel(Text("path.goalProgress"))
                                .accessibilityValue("\(progress.completed) / \(progress.total)")
                            Text("\(progress.completed) / \(progress.total)")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(LifeTheme.textSecondary)
                        } else {
                            Text("path.noMilestones")
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    }
                }

                if goal.isArchived {
                    Text("path.archivedGoalNotice")
                        .foregroundStyle(LifeTheme.textSecondary)
                    Button("path.restoreGoal", action: restoreGoal)
                        .frame(minHeight: 44)
                } else {
                    PrimaryAction(title: "path.addMilestone") { showingNewMilestone = true }
                }

                if !activeMilestones.isEmpty {
                    Text("path.milestones").font(.title3.bold())
                    if goal.isArchived {
                        ForEach(activeMilestones) { milestone in
                            LifeCard { Text(milestone.title) }
                        }
                    } else {
                        ForEach(activeMilestones) { milestone in
                            MilestoneRow(milestone: milestone,
                                onToggle: { toggle(milestone) },
                                onEdit: { editingMilestone = milestone },
                                onArchive: { archive(milestone) })
                        }
                    }
                }

                if !archivedMilestones.isEmpty {
                    Text("path.archivedMilestones").font(.title3.bold())
                    ForEach(archivedMilestones) { milestone in
                        LifeCard {
                            HStack(spacing: 12) {
                                Text(milestone.title)
                                    .foregroundStyle(LifeTheme.textSecondary)
                                Spacer()
                                if !goal.isArchived {
                                    Button("path.restoreMilestone") { restore(milestone) }
                                        .frame(minHeight: 44)
                                        .foregroundStyle(LifeTheme.accent)
                                }
                            }
                        }
                    }
                }

                if !goal.isArchived {
                    Button("path.archiveGoal", role: .destructive) { confirmingArchive = true }
                        .frame(minHeight: 44)
                        .confirmationDialog("path.archiveGoalPrompt", isPresented: $confirmingArchive) {
                            Button("path.archiveGoal", role: .destructive, action: archiveGoal)
                        }
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(goal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !goal.isArchived {
                ToolbarItem(placement: .primaryAction) {
                    Button("path.editGoal", systemImage: "pencil") { showingGoalEditor = true }
                }
            }
        }
        .sheet(isPresented: $showingNewMilestone) { MilestoneForm(goal: goal) }
        .sheet(isPresented: $showingGoalEditor) { GoalForm(goal: goal) }
        .sheet(item: $editingMilestone) { MilestoneForm(goal: goal, milestone: $0) }
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
        .lifeScreen()
    }

    @MainActor
    private func toggle(_ milestone: Milestone) {
        perform { try LocalStore(context: context).toggleMilestone(milestone) }
    }

    @MainActor
    private func archive(_ milestone: Milestone) {
        perform { try LocalStore(context: context).archiveMilestone(milestone) }
    }

    @MainActor
    private func restore(_ milestone: Milestone) {
        perform { try LocalStore(context: context).restoreMilestone(milestone) }
    }

    @MainActor
    private func archiveGoal() {
        perform { try LocalStore(context: context).archiveGoal(goal) }
    }

    @MainActor
    private func restoreGoal() {
        perform { try LocalStore(context: context).restoreGoal(goal) }
    }

    @MainActor
    private func perform(_ work: @MainActor () throws -> Void) {
        do { try work() }
        catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
