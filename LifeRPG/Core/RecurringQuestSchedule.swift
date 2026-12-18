import Foundation

enum RecurringQuestSchedule {
    // Calendar weekday values are stable: Sunday = 1, Monday = 2, … Saturday = 7.
    static let orderedWeekdays = [2, 3, 4, 5, 6, 7, 1]
    static let defaultWeekdays: Set<Int> = [2, 3, 4, 5, 6]

    static func mask(for days: Set<Int>) -> Int {
        days.reduce(0) { $0 | (1 << ($1 - 1)) }
    }

    static func days(from mask: Int) -> Set<Int> {
        Set(orderedWeekdays.filter { mask & (1 << ($0 - 1)) != 0 })
    }

    static func matches(_ template: QuestTemplate, on date: Date, in zone: TimeZone) -> Bool {
        let day = LocalDay.key(for: date, in: zone)
        guard !template.isArchived, day >= template.startLocalDay else { return false }
        switch template.repeatRule {
        case .once: return false
        case .daily: return true
        case .weekdays:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = zone
            let weekday = calendar.component(.weekday, from: date)
            return template.weekdaysMask & (1 << (weekday - 1)) != 0
        }
    }

    static func weekdayKey(_ day: Int) -> String {
        switch day {
        case 1: "weekday.sunday"
        case 2: "weekday.monday"
        case 3: "weekday.tuesday"
        case 4: "weekday.wednesday"
        case 5: "weekday.thursday"
        case 6: "weekday.friday"
        default: "weekday.saturday"
        }
    }
}
