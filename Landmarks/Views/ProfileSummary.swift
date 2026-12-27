//
//  ProfileSummary.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI


struct ProfileSummary: View {
    @Environment(ModelData.self) var modelData
    var profile: Profile
    
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(profile.displayName)
                    .font(.atlas(28))
                    .foregroundStyle(.ink)

                Text("Notifiche: \(profile.prefersNotifications ? "On": "Off" )")
                Text("Foto Stagionale: \(profile.seasonalPhoto.rawValue)")

                if let birthDate = profile.goalDate {
                    Text("Data di nascita: ") + Text(birthDate, style: .date)
                } else {
                    Text("Data di nascita: non impostata")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.inkMuted)
            .frame(maxWidth: .infinity, alignment: .leading)

            if !modelData.landmarks.isEmpty {
                VisitedProgress()
            }

            EarnedBadges()

            AccountSection()
        }
    }
}


/// Quanti luoghi sono stati visitati, in totale e regione per regione.
struct VisitedProgress: View {
    @Environment(ModelData.self) private var modelData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HairlineRule()
                .padding(.vertical, 6)

            row(
                "Luoghi visitati",
                visited: modelData.visitedCount,
                total: modelData.landmarks.count,
                font: .atlas(17)
            )

            if modelData.visitedCount == 0 {
                Text("Apri un luogo e tocca \"Segna come visitato\".")
                    .font(.caption)
                    .foregroundStyle(.inkMuted)
            }

            ForEach(modelData.regionProgress) { region in
                row(region.name, visited: region.visited, total: region.total, font: .subheadline)
            }
        }
    }

    private func row(_ name: String, visited: Int, total: Int, font: Font) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(font)
                    .foregroundStyle(.ink)
                Spacer()
                Text("\(visited) su \(total)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.inkMuted)
            }
            ProgressView(value: Double(visited), total: Double(total))
                .tint(visited == total ? Color.green : Color.accentColor)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Badge calcolati dai luoghi visitati; quelli ancora da vincere sono in grigio.
struct EarnedBadges: View {
    @Environment(ModelData.self) private var modelData

    private struct Item: Identifiable {
        var name: String
        var isEarned: Bool
        var hue: Double
        var id: String { name }
    }

    private var items: [Item] {
        let count = modelData.visitedCount
        let regions = modelData.regionProgress
        let volcanoes = modelData.landmarks.filter { $0.category == .vulcano }
        return [
            Item(name: "Primo luogo", isEarned: count >= 1, hue: 0),
            Item(name: "10 luoghi", isEarned: count >= 10, hue: 45),
            Item(
                name: "Regione completa",
                isEarned: regions.contains { $0.visited == $0.total },
                hue: 90
            ),
            Item(
                name: "Tutti i vulcani",
                isEarned: !volcanoes.isEmpty && volcanoes.allSatisfy(modelData.isVisited),
                hue: 150
            ),
            Item(
                name: "Ogni regione",
                isEarned: !regions.isEmpty && regions.allSatisfy { $0.visited > 0 },
                hue: 220
            )
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HairlineRule()
                .padding(.vertical, 6)

            Text("Badge")
                .font(.atlas(17))
                .foregroundStyle(.ink)

            ScrollView(.horizontal) {
                HStack {
                    ForEach(items) { item in
                        HikeBadge(name: item.name)
                            .hueRotation(.degrees(item.hue))
                            .grayscale(item.isEarned ? 0 : 1)
                            .opacity(item.isEarned ? 1 : 0.35)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Badge \(item.name), \(item.isEarned ? "vinto" : "da vincere")")
                    }
                }
                .padding(.bottom)
            }
        }
    }
}

#Preview {
    ProfileSummary(profile: Profile.default)
        .environment(ModelData())
}
