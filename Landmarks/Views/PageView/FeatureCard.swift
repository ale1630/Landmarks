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
        // La foto riempie la scheda mantenendo le proporzioni; l'eccesso viene tagliato.
        Color.paper
            .overlay {
                landmark.featureImage?
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay(alignment: .bottom) {
                PlateCaption(landmark: landmark)
            }
            .hairlineBorder(cornerRadius: 0)
    }
}


/// Didascalia su carta appoggiata al bordo inferiore della foto,
/// come l'etichetta di una tavola d'atlante.
struct PlateCaption: View {
    var landmark: Landmark

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(landmark.name)
                    .font(.atlas(22))
                    .foregroundStyle(.ink)
                Text(landmark.park)
                    .font(.subheadline)
                    .foregroundStyle(.inkMuted)
            }
            Spacer(minLength: 12)
            Text(landmark.coordinateLabel)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.inkMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.paper)
        .overlay(alignment: .top) { HairlineRule() }
    }
}


#Preview {
    if let landmark = ModelData().features.first {
        FeatureCard(landmark: landmark)
            .aspectRatio(3 / 2, contentMode: .fit)
    }
}
