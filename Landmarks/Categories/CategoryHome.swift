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
                // 1. Controllo di sicurezza per Firebase
                if modelData.features.isEmpty {
                    // Mostra la rotellina finché l'array è vuoto
                    ProgressView("Caricamento da Firebase...")
                        .frame(maxWidth: .infinity, minHeight: 200)
                        .listRowInsets(EdgeInsets())
                } else {
                    // Quando i dati arrivano, mostra il PageView
                    PageView(pages: modelData.features.map { FeatureCard(landmark: $0) })
                        .aspectRatio(3 / 2, contentMode: .fit)
                        .listRowInsets(EdgeInsets())
                }
                
                // Le categorie sotto (se non ci sono ancora dati, semplicemente non mostrerà nulla)
                ForEach(modelData.categories.keys.sorted(), id: \.self) { key in
                    CategoryRow(categoryName: key, items: modelData.categories[key]!)
                }
                .listRowInsets(EdgeInsets())
            }
            .listStyle(.inset)
            .navigationTitle("In Primo Piano")
            .toolbar {
                Button {
                    showingProfile.toggle()
                } label: {
                    Label("Profilo Utente", systemImage: "person.crop.circle")
                }
            }
            .sheet(isPresented: $showingProfile) {
                ProfileHost()
                    .environment(modelData)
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
