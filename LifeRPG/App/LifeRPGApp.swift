import SwiftUI
import SwiftData

@main
struct LifeRPGApp: App {
    private let container: ModelContainer?

    init() {
        let schema = Schema(versionedSchema: LifeSchemaV2.self)
        container = try? ModelContainer(for: schema, migrationPlan: LifeMigrationPlan.self, configurations: [])
        container?.mainContext.autosaveEnabled = false
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView()
                    .modelContainer(container)
            } else {
                ContentUnavailableView("store.unavailable", systemImage: "externaldrive.badge.exclamationmark",
                    description: Text("store.unavailable.detail"))
                    .lifeScreen()
            }
        }
    }
}

private struct RootView: View {
    @Query private var profiles: [LocalProfile]

    var body: some View {
        if let profile = profiles.first, profile.onboardingFinished {
            MainTabs(profile: profile)
        } else {
            OnboardingView(profile: profiles.first)
        }
    }
}

private enum MainTab: Hashable {
    case home, quests, character, path
}

private struct MainTabs: View {
    let profile: LocalProfile
    @State private var selection: MainTab = .home

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                HomeView(profile: profile, showQuests: { selection = .quests }, showPath: { selection = .path })
            }
            .tabItem { Label("tab.home", systemImage: "house") }
            .tag(MainTab.home)

            NavigationStack { QuestsView() }
                .tabItem { Label("tab.quests", systemImage: "checklist") }
                .tag(MainTab.quests)

            NavigationStack { CharacterView(profile: profile) }
                .tabItem { Label("tab.character", systemImage: "person.crop.circle") }
                .tag(MainTab.character)

            NavigationStack { PathView(profile: profile) }
                .tabItem { Label("tab.path", systemImage: "mountain.2") }
                .tag(MainTab.path)
        }
        .tint(LifeTheme.accent)
        .lifeScreen()
    }
}
