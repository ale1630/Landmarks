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
    @State private var order = Order.name
    @State private var locationProvider = LocationProvider()

    private enum Order: String, CaseIterable {
        case name = "Nome"
        case distance = "Distanza"
    }

    // Tenere qui la selezione fa restare aperto il luogo quando
    // l'iPhone Duo si apre o si chiude e le colonne cambiano.
    @State private var selectedID: Landmark.ID?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var selectedLandmark: Landmark? {
        modelData.landmarks.first { $0.id == selectedID }
    }

    private func isHighlighted(_ landmark: Landmark) -> Bool {
        horizontalSizeClass == .regular && landmark.id == selectedID
    }
    
    private var locationMessage: String? {
        switch locationProvider.status {
        case .idle: nil
        case .searching: "Cerco la tua posizione…"
        case .denied: "Per vedere le distanze consenti la posizione in Impostazioni > Privacy e sicurezza > Localizzazione."
        case .failed: "Posizione non disponibile. Riprova tra poco."
        }
    }

    var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { landmark in
            (!showFavoritesOnly || modelData.isFavorite(landmark))
                && (category == nil || landmark.category == category)
                && landmark.matches(searchText)
        }
        .sorted { first, second in
            if order == .distance,
               let firstDistance = locationProvider.distance(to: first),
               let secondDistance = locationProvider.distance(to: second) {
                return firstDistance < secondDistance
            }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
    }
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selectedID) {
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

                Picker("Ordina per", selection: $order) {
                    ForEach(Order.allCases, id: \.self) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
                .foregroundStyle(.ink)
                .listRowBackground(Color.paper)

                if order == .distance, let locationMessage {
                    Text(locationMessage)
                        .font(.caption)
                        .foregroundStyle(.inkMuted)
                        .listRowBackground(Color.paper)
                }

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
                    NavigationLink(value: landmark.id) {
                        LandmarkRow(
                            landmark: landmark,
                            isFavorite: modelData.isFavorite(landmark),
                            isVisited: modelData.isVisited(landmark),
                            distance: order == .distance ? locationProvider.distance(to: landmark) : nil
                        )
                    }
                    .listRowBackground(isHighlighted(landmark) ? Color.ink.opacity(0.08) : Color.paper)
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
            .onChange(of: order) {
                if order == .distance { locationProvider.requestLocation() }
            }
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
            if let selectedLandmark {
                LandmarkDetail(landmark: selectedLandmark)
                    .id(selectedLandmark.id)
            } else {
                Text("Seleziona un punto di interesse")
                    .font(.atlas(17))
                    .foregroundStyle(.inkMuted)
            }
        }
    }
}

#Preview {
    LandmarkList()
        .environment(ModelData())
}
