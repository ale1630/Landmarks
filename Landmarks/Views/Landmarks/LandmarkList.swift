/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing a list of landmarks.
 */

import SwiftUI

struct LandmarkList: View {
    @Environment(ModelData.self) var modelData
    @State private var showFavoritesOnly = false
    
    var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { landmark in
            (!showFavoritesOnly || modelData.isFavorite(landmark))
        }
    }
    
    var body: some View {
        NavigationSplitView {
            List {
                Toggle(isOn: $showFavoritesOnly) {
                    HStack(spacing: 8) {
                        Image(systemName: "star.fill").foregroundStyle(Color.accentColor)
                        Text("Preferiti")
                            .foregroundStyle(.ink)
                    }
                }
                .listRowBackground(Color.paper)

                ForEach(filteredLandmarks) { landmark in
                    NavigationLink {
                        LandmarkDetail(landmark: landmark)
                    } label: {
                        LandmarkRow(landmark: landmark, isFavorite: modelData.isFavorite(landmark))
                    }
                    .listRowBackground(Color.paper)
                }
            }
            .listStyle(.plain)
            .listRowSeparatorTint(.hairline)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .animation(.default, value: filteredLandmarks)
            .navigationTitle("Punti di Interesse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Punti di Interesse")
                        .font(.atlas(17))
                        .foregroundStyle(.ink)
                }
            }
        } detail: {
            Text("Seleziona un punto di interesse")
                .font(.atlas(17))
                .foregroundStyle(.inkMuted)
        }
    }
}

#Preview {
    LandmarkList()
        .environment(ModelData())
}
