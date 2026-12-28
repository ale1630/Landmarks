/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A button that acts as a favorites indicator.
 */

import SwiftUI

struct FavoriteButton: View {
    @Binding var isSet: Bool
    
    var body: some View {
        Button {
            isSet.toggle()
        } label: {
            Label(isSet ? "Togli dai preferiti" : "Aggiungi ai preferiti", systemImage: isSet ? "star.fill" : "star")
                .labelStyle(.iconOnly)
                .foregroundStyle(isSet ? Color.accentColor : Color.inkMuted)
        }
    }
}

/// Segna un luogo come visitato.
struct VisitedButton: View {
    @Binding var isSet: Bool

    var body: some View {
        Button {
            isSet.toggle()
        } label: {
            Label(
                isSet ? "Visitato" : "Segna come visitato",
                systemImage: isSet ? "checkmark.circle.fill" : "circle"
            )
            .font(.subheadline)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .tint(isSet ? Color.green : Color.ink)
        .sensoryFeedback(.success, trigger: isSet) { _, isSet in isSet }
    }
}

#Preview {
    FavoriteButton(isSet: .constant(true))
}
