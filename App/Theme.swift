import SwiftUI

enum Theme {
    static let paper = Color(red: 0.96, green: 0.94, blue: 0.89)
    static let paperRaised = Color(red: 0.99, green: 0.98, blue: 0.95)
    static let ink = Color(red: 0.13, green: 0.18, blue: 0.17)
    static let secondaryInk = Color(red: 0.36, green: 0.39, blue: 0.36)
    static let accent = Color(red: 0.70, green: 0.29, blue: 0.12)
    static let sage = Color(red: 0.34, green: 0.48, blue: 0.40)
    static let warning = Color(red: 0.78, green: 0.55, blue: 0.16)
}

struct PaperBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundColor(Theme.ink)
            .background(Theme.paper.ignoresSafeArea())
    }
}

extension View {
    func paperBackground() -> some View { modifier(PaperBackground()) }

    func paperCard() -> some View {
        padding(16)
            .background(Theme.paperRaised)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.black.opacity(0.06)))
    }
}
