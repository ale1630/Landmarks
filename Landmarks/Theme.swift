import SwiftUI

extension Color {
    static let paper = Color("Paper")
    static let ink = Color("Ink")
    static let inkMuted = Color.ink.opacity(0.55)
    static let hairline = Color.ink.opacity(0.16)
}

// Enables leading-dot syntax (".paper", ".ink", …) in `some ShapeStyle`
// parameters such as `foregroundStyle(_:)` and `stroke(_:lineWidth:)`.
extension ShapeStyle where Self == Color {
    static var paper: Color { .paper }
    static var ink: Color { .ink }
    static var inkMuted: Color { .inkMuted }
    static var hairline: Color { .hairline }
}

extension Font {
    static func atlas(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

/// A single hairline rule, the atlas-style stand-in for card shadows and dividers.
struct HairlineRule: View {
    var body: some View {
        Rectangle()
            .fill(Color.hairline)
            .frame(height: 0.5)
    }
}

struct HairlineBorder: ViewModifier {
    var cornerRadius: CGFloat = 2

    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.hairline, lineWidth: 0.5)
            )
    }
}

extension View {
    func hairlineBorder(cornerRadius: CGFloat = 2) -> some View {
        modifier(HairlineBorder(cornerRadius: cornerRadius))
    }
}
