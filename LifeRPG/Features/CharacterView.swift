import SwiftUI
import SwiftData

struct CharacterView: View {
    let profile: LocalProfile
    @Query private var events: [RewardEvent]
    @Query private var quests: [Quest]
    @Query private var occurrences: [QuestOccurrence]

    private var wallet: Wallet { Wallet(events: events) }
    private var progress: LevelProgress {
        LevelCurve.progress(totalXP: wallet.totalXP, summitConfirmed: profile.summitConfirmedAt != nil)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                LifeCard {
                    HStack(spacing: 16) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.system(size: 72))
                            .foregroundStyle(LifeTheme.accent)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.name).font(.title2.bold())
                            Text(LocalizedStringKey(LevelCurve.rankKey(for: progress.level)))
                                .foregroundStyle(LifeTheme.textSecondary)
                            Text("LVL \(progress.level)")
                                .font(.headline.monospacedDigit())
                        }
                    }
                }
                LifeCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("character.progress").font(.headline)
                        ProgressView(value: progress.fraction).tint(LifeTheme.accent)
                        Text("\(progress.currentXP) / \(progress.requiredXP) EXP")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(LifeTheme.textSecondary)
                        HStack {
                            Label("\(wallet.totalXP) EXP", systemImage: "sparkle")
                            Spacer()
                            Label("\(wallet.gold) Gold", systemImage: "circle.fill")
                                .foregroundStyle(LifeTheme.gold)
                        }
                        .font(.subheadline.monospacedDigit())
                    }
                }
                LifeCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("character.journey").font(.headline)
                        (Text("character.completed") + Text(" \(quests.filter(\.isCompleted).count + occurrences.filter(\.isCompleted).count)"))
                            .foregroundStyle(LifeTheme.textSecondary)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("tab.character")
        .lifeScreen()
    }
}
