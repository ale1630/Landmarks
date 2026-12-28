//
//  CategoryRow.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI

struct CategoryRow: View {
    var categoryName: String
    var items: [Landmark]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(categoryName)
                    .font(.atlas(19))
                    .italic()
                    .foregroundStyle(.ink)
                HairlineRule()
            }
            .padding(.leading, 16)
            .padding(.trailing, 16)
            .padding(.top, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(items) { landmark in
                        NavigationLink {
                            LandmarkDetail(landmark: landmark)
                        } label: {
                            CategoryItem(landmark: landmark)
                        }
                    }
                }
                .padding(.bottom, 12)
            }
        }
    }
}

#Preview {
    let modelData = ModelData()
    if let landmark = modelData.landmarks.first {
        NavigationStack {
            CategoryRow(
                categoryName: landmark.category.rawValue,
                items: Array(modelData.landmarks.prefix(4))
            )
        }
        .environment(modelData)
    }
}
