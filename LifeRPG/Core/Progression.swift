import Foundation

struct LevelProgress {
    let level: Int
    let currentXP: Int
    let requiredXP: Int
    let readyForSummit: Bool
    let overflowXP: Int

    var fraction: Double {
        guard requiredXP > 0 else { return 1 }
        return min(1, Double(currentXP) / Double(requiredXP))
    }
}

enum LevelCurve {
    static func requiredXP(for level: Int) -> Int {
        guard (1...99).contains(level) else { return 0 }
        let raw = 500 + 20 * pow(Double(level - 1), 1.5)
        return Int((raw / 10).rounded(.toNearestOrAwayFromZero)) * 10
    }

    static let summitThreshold: Int = (1...99).reduce(0) { $0 + requiredXP(for: $1) }

    static func progress(totalXP: Int, summitConfirmed: Bool) -> LevelProgress {
        let xp = max(0, totalXP)
        var spent = 0
        for level in 1...99 {
            let threshold = requiredXP(for: level)
            if xp < spent + threshold {
                return LevelProgress(level: level, currentXP: xp - spent, requiredXP: threshold, readyForSummit: false, overflowXP: 0)
            }
            if level == 99 && !summitConfirmed {
                return LevelProgress(level: 99, currentXP: threshold, requiredXP: threshold, readyForSummit: true, overflowXP: xp - summitThreshold)
            }
            spent += threshold
        }
        return LevelProgress(level: 100, currentXP: 0, requiredXP: 0, readyForSummit: false, overflowXP: xp - summitThreshold)
    }

    static func rankKey(for level: Int) -> String {
        switch level {
        case ..<10: "rank.novice"
        case ..<20: "rank.seeker"
        case ..<30: "rank.student"
        case ..<40: "rank.warrior"
        case ..<50: "rank.strategist"
        case ..<60: "rank.master"
        case ..<70: "rank.veteran"
        case ..<80: "rank.champion"
        case ..<90: "rank.hero"
        case ..<100: "rank.legend"
        default: "rank.summit"
        }
    }
}

enum RewardPolicyV1 {
    static let version = 1
    static let dailyQuestCap = 200

    static func questXP(_ difficulty: QuestDifficulty) -> Int {
        switch difficulty {
        case .easy: 10
        case .normal: 25
        case .hard: 50
        }
    }

    static func gold(forAwardedXP xp: Int) -> Int { max(0, xp) / 10 }
}

struct Wallet {
    let totalXP: Int
    let gold: Int

    init(events: [RewardEvent]) {
        totalXP = max(0, events.reduce(0) { $0 + $1.xpDelta })
        gold = events.reduce(0) { $0 + $1.goldDelta }
    }
}

enum LocalDay {
    static func key(for date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
