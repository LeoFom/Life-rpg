import SwiftUI
import SwiftData

struct PathView: View {
    let profile: LocalProfile
    @Query private var goals: [Goal]
    @Query private var milestones: [Milestone]
    @Query private var revisions: [VisionRevision]
    @State private var showingVision = false
    @State private var showingGoal = false

    private var activeGoals: [Goal] {
        goals.filter { !$0.isArchived }.sorted { $0.createdAt < $1.createdAt }
    }

    private var archivedGoals: [Goal] {
        goals.filter(\.isArchived).sorted { $0.createdAt < $1.createdAt }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                Button { showingVision = true } label: {
                    LifeCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("path.summit", systemImage: "mountain.2.fill")
                                .font(.title3.bold())
                                .foregroundStyle(LifeTheme.gold)
                            if profile.visionText.isEmpty {
                                Text("path.noVision")
                                    .foregroundStyle(LifeTheme.textSecondary)
                            } else {
                                Text(profile.visionText)
                                    .foregroundStyle(LifeTheme.textPrimary)
                            }
                            Text("path.editVision")
                                .font(.subheadline)
                                .foregroundStyle(LifeTheme.accent)
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("path.goals").font(.title3.bold())
                        Spacer()
                        Button { showingGoal = true } label: {
                            Text("path.addGoal")
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .foregroundStyle(LifeTheme.accent)
                    }
                    if activeGoals.isEmpty {
                        LifeCard {
                            Text("path.noGoals")
                                .foregroundStyle(LifeTheme.textSecondary)
                        }
                    } else {
                        ForEach(activeGoals) { goal in goalLink(goal) }
                    }
                }

                if !archivedGoals.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("path.archivedGoals").font(.title3.bold())
                        ForEach(archivedGoals) { goal in goalLink(goal) }
                    }
                }

                if !revisions.isEmpty {
                    (Text("path.revisions") + Text(" \(revisions.count)"))
                        .font(.footnote)
                        .foregroundStyle(LifeTheme.textSecondary)
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.path")
        .navigationDestination(for: UUID.self) { goalID in
            if let goal = goals.first(where: { $0.id == goalID }) {
                GoalDetailView(goal: goal)
            } else {
                Text("path.goalUnavailable")
                    .foregroundStyle(LifeTheme.textSecondary)
            }
        }
        .sheet(isPresented: $showingVision) { VisionForm(profile: profile) }
        .sheet(isPresented: $showingGoal) { GoalForm() }
        .lifeScreen()
    }

    private func goalLink(_ goal: Goal) -> some View {
        let progress = GoalProgress(goalID: goal.id, milestones: milestones)
        return NavigationLink(value: goal.id) {
            LifeCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(goal.title).font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(LifeTheme.textSecondary)
                    }
                    if !goal.motivation.isEmpty {
                        Text(goal.motivation).foregroundStyle(LifeTheme.textSecondary)
                    }
                    if !goal.outcome.isEmpty {
                        Text(goal.outcome).font(.subheadline)
                            .foregroundStyle(LifeTheme.textSecondary)
                    }
                    if progress.total > 0 {
                        ProgressView(value: progress.fraction)
                            .tint(LifeTheme.accent)
                            .accessibilityLabel(Text("path.goalProgress"))
                            .accessibilityValue("\(progress.completed) / \(progress.total)")
                        Text("\(progress.completed) / \(progress.total)")
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(LifeTheme.textSecondary)
                    }
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}
