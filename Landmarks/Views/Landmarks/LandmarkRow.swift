/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A single row to be displayed in a list of landmarks.
 */

import SwiftUI

struct LandmarkRow: View {
    var landmark: Landmark
    var isFavorite = false
    
    var body: some View {
        HStack(spacing: 14) {
            landmark.image
                .resizable()
                .scaledToFill()
                .frame(width: 44, height: 44)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(landmark.name)
                    .font(.atlas(17))
                    .foregroundStyle(.ink)
                Text(landmark.state)
                    .font(.caption)
                    .foregroundStyle(.inkMuted)
            }

            Spacer()

            if isFavorite {
                Image(systemName: "star.fill")
                    .foregroundStyle(Color.accentColor)
                    .font(.caption)
            }
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    let landmarks = ModelData().landmarks
    return LandmarkRow(landmark: landmarks[0])
}

#Preview {
    let landmarks = ModelData().landmarks
    return LandmarkRow(landmark: landmarks[1], isFavorite: true)
}
