//
//  CategoryHome.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI

struct CategoryHome: View {
    @Environment(ModelData.self) var modelData
    @State private var showingProfile = false
    @State private var selectedFeature: Landmark?

    var body: some View {
        // Una sola colonna: su iPad e iPhone Duo aperto la pagina usa tutta la larghezza.
        NavigationStack {
            List {
                if modelData.isLoading {
                    ProgressView("Caricamento dei luoghi…")
                        .tint(.accentColor)
                        .foregroundStyle(.inkMuted)
                        .frame(maxWidth: .infinity, minHeight: 200)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.paper)
                } else if modelData.landmarks.isEmpty {
                    ContentUnavailableView(
                        "Nessun luogo da mostrare",
                        systemImage: "map",
                        description: Text("Controlla la connessione e riprova")
                    )
                    .frame(maxWidth: .infinity, minHeight: 200)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.paper)
                } else {
                    // Le pagine vivono in controller UIKit separati, dove NavigationLink
                    // non vede la navigazione: il tocco passa quindi da selectedFeature.
                    PageView(pages: modelData.features.map { landmark in
                        Button {
                            selectedFeature = landmark
                        } label: {
                            FeatureCard(landmark: landmark)
                        }
                        .buttonStyle(.plain)
                    })
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.paper)

                    if !modelData.availableItineraries.isEmpty {
                        ItineraryRow()
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.paper)
                    }

                    ForEach(modelData.categories.keys.sorted(), id: \.self) { key in
                        CategoryRow(categoryName: key, items: modelData.categories[key]!)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.paper)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .navigationDestination(item: $selectedFeature) { landmark in
                LandmarkDetail(landmark: landmark)
            }
            .navigationTitle("In Primo Piano")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("In Primo Piano")
                        .font(.atlas(17))
                        .foregroundStyle(.ink)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingProfile.toggle()
                    } label: {
                        Label("Profilo Utente", systemImage: "person.crop.circle")
                    }
                    .tint(.ink)
                }
            }
            .sheet(isPresented: $showingProfile) {
                ProfileHost()
                    .environment(modelData)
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
}

#Preview {
    CategoryHome()
        .environment(ModelData())
}
