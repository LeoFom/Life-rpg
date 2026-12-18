import SwiftUI
import SwiftData

struct OnboardingView: View {
    let profile: LocalProfile?
    @Environment(\.modelContext) private var context
    @State private var step: Int
    @State private var name: String
    @State private var vision: String
    @State private var firstQuest = ""
    @State private var errorText = ""
    @State private var showError = false
    @FocusState private var isEditing: Bool

    init(profile: LocalProfile?) {
        self.profile = profile
        _step = State(initialValue: profile?.onboardingStep ?? 0)
        _name = State(initialValue: profile?.name ?? "")
        _vision = State(initialValue: profile?.visionText ?? "")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("\(min(step + 1, 5)) / 5")
                    .font(.subheadline)
                    .foregroundStyle(LifeTheme.textSecondary)
                switch step {
                case 0: introduction
                case 1: heroName
                case 2: summit
                case 3: firstAction
                default: welcome
                }
            }
            .padding(20)
            .frame(maxWidth: LifeLayout.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if isEditing {
                    Button { isEditing = false } label: {
                        Text("common.done")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                actionArea
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: LifeLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
            .background(LifeTheme.background)
        }
        .lifeScreen()
        .alert("common.error", isPresented: $showError) {
            Button("common.ok", role: .cancel) { }
        } message: { Text(errorText) }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "mountain.2.fill")
                .font(.system(size: 70))
                .foregroundStyle(LifeTheme.gold)
                .accessibilityHidden(true)
            Text("onboarding.intro.title")
                .font(.largeTitle.bold())
            Text("onboarding.intro.body")
                .font(.body)
                .foregroundStyle(LifeTheme.textSecondary)
        }
    }

    private var heroName: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("onboarding.hero.title").font(.largeTitle.bold())
            Text("onboarding.hero.body").foregroundStyle(LifeTheme.textSecondary)
            TextField("onboarding.hero.placeholder", text: $name)
                .textContentType(.nickname)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .focused($isEditing)
                .onSubmit { isEditing = false }
                .padding(16)
                .frame(minHeight: 52)
                .background(LifeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
    }

    private var summit: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("onboarding.summit.title").font(.largeTitle.bold())
            Text("onboarding.summit.body").foregroundStyle(LifeTheme.textSecondary)
            TextEditor(text: $vision)
                .scrollContentBackground(.hidden)
                .focused($isEditing)
                .frame(minHeight: 160)
                .padding(12)
                .background(LifeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
            Text("onboarding.summit.optional")
                .font(.footnote)
                .foregroundStyle(LifeTheme.textSecondary)
        }
    }

    private var firstAction: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("onboarding.quest.title").font(.largeTitle.bold())
            Text("onboarding.quest.body").foregroundStyle(LifeTheme.textSecondary)
            TextField("onboarding.quest.placeholder", text: $firstQuest)
                .submitLabel(.done)
                .focused($isEditing)
                .onSubmit { isEditing = false }
                .padding(16)
                .frame(minHeight: 52)
                .background(LifeTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "sparkle")
                .font(.system(size: 60))
                .foregroundStyle(LifeTheme.gold)
                .accessibilityHidden(true)
            Text("onboarding.ready.title").font(.largeTitle.bold())
            Text("onboarding.ready.body").foregroundStyle(LifeTheme.textSecondary)
            Text("+50 EXP · +5 Gold")
                .font(.title2.bold().monospacedDigit())
                .foregroundStyle(LifeTheme.gold)
        }
    }

    @ViewBuilder
    private var actionArea: some View {
        switch step {
        case 0:
            PrimaryAction(title: "onboarding.start") { step = 1 }
        case 1:
            PrimaryAction(title: "common.continue") { perform { try LocalStore(context: context).createProfile(name: name); step = 2 } }
        case 2:
            PrimaryAction(title: "common.continue") {
                perform {
                    guard let profile else { throw StoreFailure.missingProfile }
                    try LocalStore(context: context).saveVision(vision, for: profile)
                    step = 3
                }
            }
        case 3:
            PrimaryAction(title: "common.continue") {
                perform {
                    guard let profile else { throw StoreFailure.missingProfile }
                    try LocalStore(context: context).saveFirstQuest(firstQuest, for: profile)
                    step = 4
                }
            }
        default:
            PrimaryAction(title: "onboarding.enter") {
                perform {
                    guard let profile else { throw StoreFailure.missingProfile }
                    try LocalStore(context: context).finishOnboarding(profile: profile)
                }
            }
        }
    }

    @MainActor
    private func perform(_ work: @MainActor () throws -> Void) {
        do {
            try work()
            isEditing = false
        }
        catch {
            errorText = error.localizedDescription
            showError = true
        }
    }
}
