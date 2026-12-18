import Foundation

enum TodayQuest: Identifiable {
    case oneOff(Quest)
    case recurring(QuestOccurrence)

    var id: String {
        switch self {
        case .oneOff(let quest): "one-off:\(quest.id.uuidString)"
        case .recurring(let occurrence): "recurring:\(occurrence.id.uuidString)"
        }
    }

    var priority: Int {
        switch self {
        case .oneOff(let quest): quest.priority
        case .recurring(let occurrence): occurrence.priority
        }
    }

    var sortDate: Date {
        switch self {
        case .oneOff(let quest): quest.dueAt ?? .distantFuture
        case .recurring: .distantPast
        }
    }
}
