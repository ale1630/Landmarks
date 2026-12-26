/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing a list of landmarks.
 */

import SwiftUI

struct LandmarkList: View {
    @Environment(ModelData.self) var modelData
    @State private var showFavoritesOnly = false
    @State private var category: Landmark.Category?
    @State private var searchText = ""
    
    var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { landmark in
            (!showFavoritesOnly || modelData.isFavorite(landmark))
                && (category == nil || landmark.category == category)
                && landmark.matches(searchText)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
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

                Picker("Categoria", selection: $category) {
                    Text("Tutte").tag(Landmark.Category?.none)
                    ForEach(Landmark.Category.allCases, id: \.self) { category in
                        Label(category.rawValue, systemImage: category.symbolName)
                            .tag(Landmark.Category?.some(category))
                    }
                }
                .foregroundStyle(.ink)
                .listRowBackground(Color.paper)

                if filteredLandmarks.isEmpty {
                    ContentUnavailableView(
                        "Nessun luogo trovato",
                        systemImage: "magnifyingglass",
                        description: Text("Prova a cambiare la ricerca o i filtri")
                    )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.paper)
                }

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
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Cerca un luogo o una regione"
            )
            .autocorrectionDisabled()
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
