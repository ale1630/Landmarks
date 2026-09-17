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

    var body: some View {
        NavigationSplitView {
            List {
                if modelData.isLoading {
                    ProgressView("Caricamento da Firebase...")
                        .tint(.accentColor)
                        .foregroundStyle(.inkMuted)
                        .frame(maxWidth: .infinity, minHeight: 200)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.paper)
                } else if modelData.landmarks.isEmpty {
                    ContentUnavailableView(
                        "Nessun dato disponibile",
                        systemImage: "map.fill",
                        description: Text("Riprova tra qualche istante")
                    )
                    .frame(maxWidth: .infinity, minHeight: 200)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.paper)
                } else {
                    PageView(pages: modelData.features.map { FeatureCard(landmark: $0) })
                        .aspectRatio(3 / 2, contentMode: .fit)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.paper)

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
            .navigationTitle("In Primo Piano")
            .toolbar {
                Button {
                    showingProfile.toggle()
                } label: {
                    Label("Profilo Utente", systemImage: "person.crop.circle")
                }
                .tint(.ink)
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
        } detail: {
            Text("Seleziona un punto di interesse")
        }
    }
}

#Preview {
    CategoryHome()
        .environment(ModelData())
}
