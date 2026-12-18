import Foundation
import SwiftData

@Model
final class QuestOccurrence {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var occurrenceKey: String
    var templateID: UUID
    var localDay: String
    var timeZoneID: String
    var title: String
    var detailText: String
    var difficultyRaw: String
    var priority: Int
    var createdAt: Date
    var completedAt: Date?
    var isCompleted: Bool
    var completionNumber: Int
    var lastRewardKey: String?

    var difficulty: QuestDifficulty { QuestDifficulty(rawValue: difficultyRaw) ?? .normal }

    init(template: QuestTemplate, localDay: String, timeZoneID: String, now: Date) {
        self.id = UUID()
        self.occurrenceKey = "repeat:\(template.id.uuidString):\(localDay)"
        self.templateID = template.id
        self.localDay = localDay
        self.timeZoneID = timeZoneID
        self.title = template.title
        self.detailText = template.detailText
        self.difficultyRaw = template.difficultyRaw
        self.priority = template.priority
        self.createdAt = now
        self.completedAt = nil
        self.isCompleted = false
        self.completionNumber = 0
        self.lastRewardKey = nil
    }
}
