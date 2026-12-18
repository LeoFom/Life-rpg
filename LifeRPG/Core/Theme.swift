import SwiftUI

enum LifeLayout {
    static let contentMaxWidth: CGFloat = 600
}

enum LifeTheme {
    static let background = Color(red: 16/255, green: 20/255, blue: 24/255)
    static let surface = Color(red: 23/255, green: 29/255, blue: 35/255)
    static let surfaceRaised = Color(red: 34/255, green: 42/255, blue: 50/255)
    static let border = Color(red: 53/255, green: 67/255, blue: 79/255)
    static let textPrimary = Color(red: 241/255, green: 244/255, blue: 246/255)
    static let textSecondary = Color(red: 185/255, green: 196/255, blue: 205/255)
    static let accent = Color(red: 82/255, green: 214/255, blue: 160/255)
    static let onAccent = Color(red: 11/255, green: 33/255, blue: 24/255)
    static let gold = Color(red: 229/255, green: 188/255, blue: 104/255)
}

struct LifeCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(LifeTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct PrimaryAction: View {
    let title: LocalizedStringKey
    let action: @MainActor () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 52)
                .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .foregroundStyle(LifeTheme.onAccent)
        .background(LifeTheme.accent, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct ScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(LifeTheme.background.ignoresSafeArea())
            .foregroundStyle(LifeTheme.textPrimary)
            .preferredColorScheme(.dark)
    }
}

extension View {
    func lifeScreen() -> some View { modifier(ScreenBackground()) }
}
