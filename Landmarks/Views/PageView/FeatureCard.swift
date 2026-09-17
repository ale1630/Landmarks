//
//  FeatureCard.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI


struct FeatureCard: View {
    var landmark: Landmark
    
    
    var body: some View {
        landmark.featureImage?
            .resizable()
            .overlay {
                TextOverlay(landmark: landmark)
            }
            .hairlineBorder(cornerRadius: 0)
    }
}


struct TextOverlay: View {
    var landmark: Landmark
    
    
    var gradient: LinearGradient {
        .linearGradient(
            Gradient(colors: [.black.opacity(0.7), .black.opacity(0)]),
            startPoint: .bottom,
            endPoint: .center)
    }


    var body: some View {
        ZStack(alignment: .bottomLeading) {
            gradient
            VStack(alignment: .leading, spacing: 2) {
                Text(landmark.name)
                    .font(.atlas(24))
                Text(landmark.park)
                    .font(.subheadline)
                    .opacity(0.85)
            }
            .padding()
        }
        .foregroundStyle(.white)
    }
}


#Preview {
    FeatureCard(landmark: ModelData().features[0])
        .aspectRatio(3 / 2, contentMode: .fit)
}
