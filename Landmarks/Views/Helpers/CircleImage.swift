/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view that clips an image to a circle and adds a stroke and shadow.
 */

import SwiftUI

struct CircleImage: View {
    var landmark: Landmark
    
    var body: some View {
        LandmarkPhoto(landmark: landmark)
            .frame(width: 250, height: 250)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(.paper, lineWidth: 4)
            }
            .shadow(color: .ink.opacity(0.25), radius: 8, y: 4)
    }
}

/// La foto del luogo, che riempie lo spazio disponibile; se manca,
/// il simbolo della categoria su carta.
struct LandmarkPhoto: View {
    var landmark: Landmark

    var body: some View {
        Color.paper
            .overlay {
                if let image = landmark.image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder
                }
            }
            .clipped()
    }

    private var placeholder: some View {
        GeometryReader { geometry in
            ZStack {
                Color.ink.opacity(0.08)
                Image(systemName: landmark.category.symbolName)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.inkMuted)
                    .frame(width: geometry.size.width * 0.4, height: geometry.size.height * 0.4)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    if let landmark = ModelData().landmarks.first {
        CircleImage(landmark: landmark)
    }
}
