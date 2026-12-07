import SwiftUI

enum ZNPalette {
    static let ink = Color(red: 0.22, green: 0.20, blue: 0.24)
    static let inkMuted = Color(red: 0.45, green: 0.43, blue: 0.47)
    static let amber = Color(red: 0.76, green: 0.52, blue: 0.34)
    static let amberDeep = Color(red: 0.62, green: 0.40, blue: 0.26)
    static let amberSoft = Color(red: 0.97, green: 0.93, blue: 0.88)
    static let pageWash = Color(red: 0.97, green: 0.96, blue: 0.94)
    static let card = Color.white.opacity(0.94)
    static let cardStroke = Color.black.opacity(0.06)
    static let fieldFill = Color(red: 0.96, green: 0.95, blue: 0.93)
    static let destructive = Color(red: 0.78, green: 0.36, blue: 0.32)
}

struct ZNPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ZNPalette.amberDeep.opacity(configuration.isPressed ? 0.88 : 1))
            )
    }
}

struct ZNSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(ZNPalette.amberDeep)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ZNPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(ZNPalette.cardStroke, lineWidth: 1)
                    )
            )
            .opacity(configuration.isPressed ? 0.92 : 1)
    }
}

struct ZNCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ZNPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ZNPalette.cardStroke, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func znCard() -> some View { modifier(ZNCardModifier()) }
}
