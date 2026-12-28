//
//  CategoryItem.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI


struct CategoryItem: View {
    var landmark: Landmark
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LandmarkPhoto(landmark: landmark)
                .frame(width: 150, height: 150)
                .hairlineBorder(cornerRadius: 2)

            Text(landmark.name)
                .font(.atlas(15, weight: .medium))
                .foregroundStyle(.ink)
            Text(landmark.state)
                .font(.caption)
                .foregroundStyle(.inkMuted)
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
    }
}


#Preview {
    if let landmark = ModelData().landmarks.first {
        CategoryItem(landmark: landmark)
    }
}
