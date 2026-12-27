/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing the details for a landmark.
 */

import SwiftUI

struct LandmarkDetail: View {
    @Environment(ModelData.self) var modelData
    var landmark: Landmark
    
    private var isFavorite: Binding<Bool> {
        Binding(
            get: { modelData.isFavorite(landmark) },
            set: { modelData.setFavorite($0, for: landmark.id) }
        )
    }

    var body: some View {
        ScrollView {
            MapView(coordinate: landmark.locationCoordinate, title: landmark.name)
                .frame(height: 300)
            
            CircleImage(landmark: landmark)
                .offset(y: -130)
                .padding(.bottom, -130)
            
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(landmark.name)
                        .font(.atlas(30))
                        .foregroundStyle(.ink)
                    FavoriteButton(isSet: isFavorite)
                }

                HStack {
                    Text(landmark.park)
                    Spacer()
                    Text(landmark.state)
                }
                .font(.subheadline)
                .foregroundStyle(.inkMuted)

                HStack {
                    Text(landmark.category.rawValue)
                    Spacer()
                    Text(landmark.coordinateLabel)
                        .monospacedDigit()
                }
                .font(.caption)
                .foregroundStyle(.inkMuted)

                HairlineRule()

                Text("Informazioni su \(landmark.name)")
                    .font(.atlas(19))
                    .foregroundStyle(.ink)
                Text(landmark.description)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(5)
                    .foregroundStyle(.ink)

                if landmark.photoCredit != nil || landmark.isFeatured {
                    HairlineRule()
                    VStack(alignment: .leading, spacing: 6) {
                        if let credit = landmark.photoCredit {
                            PhotoCreditLink(label: "Foto", credit: credit)
                        }
                        if landmark.isFeatured, let credit = landmark.featurePhotoCredit {
                            PhotoCreditLink(label: "Foto in evidenza", credit: credit)
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color.paper)
        .navigationTitle(landmark.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(landmark.name)
                    .font(.atlas(17))
                    .foregroundStyle(.ink)
            }
        }
        .alert(
            "Errore",
            isPresented: Binding(
                get: { modelData.errorMessage != nil },
                set: { if !$0 { modelData.errorMessage = nil } }
            )
        ) {
            Button("OK") { modelData.errorMessage = nil }
        } message: {
            Text(modelData.errorMessage ?? "")
        }
    }
}

/// Autore e licenza di una foto, con il link alla pagina originale.
private struct PhotoCreditLink: View {
    var label: String
    var credit: Landmark.PhotoCredit

    private var text: String { "\(label): \(credit.caption)" }

    var body: some View {
        Group {
            if let url = URL(string: credit.source) {
                Link(destination: url) { Text(text) }
            } else {
                Text(text)
            }
        }
        .font(.caption)
        .foregroundStyle(.inkMuted)
        .multilineTextAlignment(.leading)
    }
}

#Preview {
    let modelData = ModelData()
    return LandmarkDetail(landmark: modelData.landmarks[0])
        .environment(modelData)
}
