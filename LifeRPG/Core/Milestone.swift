import Foundation
import SwiftData

@Model
final class Milestone {
    @Attribute(.unique) var id: UUID
    var goalID: UUID
    var title: String
    var isCompleted: Bool
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date
    var completedAt: Date?

    init(goalID: UUID, title: String, now: Date = .now) {
        self.id = UUID()
        self.goalID = goalID
        self.title = title
        self.isCompleted = false
        self.isArchived = false
        self.createdAt = now
        self.updatedAt = now
        self.completedAt = nil
    }
}
