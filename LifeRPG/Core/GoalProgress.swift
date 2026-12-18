import Foundation

struct GoalProgress {
    let completed: Int
    let total: Int

    init(goalID: UUID, milestones: [Milestone]) {
        let active = milestones.filter { $0.goalID == goalID && !$0.isArchived }
        self.completed = active.filter(\.isCompleted).count
        self.total = active.count
    }

    var fraction: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }
}
