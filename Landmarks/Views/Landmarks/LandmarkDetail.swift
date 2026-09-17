/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing the details for a landmark.
 */

import SwiftUI

struct LandmarkDetail: View {
    @Environment(ModelData.self) var modelData
    var landmark: Landmark
    
    var landmarkIndex: Int {
        modelData.landmarks.firstIndex(where: { $0.id == landmark.id })!
    }
    
    var body: some View {
        @Bindable var modelData = modelData
        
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
                    FavoriteButton(isSet: $modelData.landmarks[landmarkIndex].isFavorite)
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
        .onChange(of: modelData.landmarks[landmarkIndex].isFavorite) { _, newValue in
            modelData.updateFavorite(id: landmark.id, isFavorite: newValue)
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
