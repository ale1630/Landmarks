/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing the details for a landmark.
 */

import SwiftUI

struct LandmarkDetail: View {
    @Environment(ModelData.self) var modelData
    var landmark: Landmark
    
    /// Lo stato aggiornato del luogo; se un refresh lo ha rimosso dall'elenco,
    /// resta mostrata l'ultima versione ricevuta invece di crashare.
    private var current: Landmark {
        modelData.landmarks.first(where: { $0.id == landmark.id }) ?? landmark
    }

    private var isFavorite: Binding<Bool> {
        Binding(
            get: { current.isFavorite },
            set: { modelData.setFavorite($0, for: landmark.id) }
        )
    }

    var body: some View {
        ScrollView {
            MapView(coordinate: landmark.locationCoordinate, title: landmark.name)
                .frame(height: 300)
            
            CircleImage(image: landmark.image)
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

#Preview {
    let modelData = ModelData()
    return LandmarkDetail(landmark: modelData.landmarks[0])
        .environment(modelData)
}
