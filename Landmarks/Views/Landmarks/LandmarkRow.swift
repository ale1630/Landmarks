/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A single row to be displayed in a list of landmarks.
 */

import SwiftUI

struct LandmarkRow: View {
    var landmark: Landmark
    var isFavorite = false
    var isVisited = false
    /// Distanza in metri, se nota.
    var distance: Double?
    
    private var subtitle: String {
        guard let distance else { return landmark.state }
        let formatted = Measurement(value: distance, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
        return "\(landmark.state) · \(formatted)"
    }

    var body: some View {
        HStack(spacing: 14) {
            LandmarkPhoto(landmark: landmark)
                .frame(width: 44, height: 44)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(landmark.name)
                    .font(.atlas(17))
                    .foregroundStyle(.ink)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.inkMuted)
            }

            Spacer()

            if isVisited {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                    .font(.caption)
                    .accessibilityLabel("Visitato")
            }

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
    return LandmarkRow(landmark: landmarks[1], isFavorite: true, isVisited: true)
}
