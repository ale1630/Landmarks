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

            VStack(alignment: .leading, spacing: 10) {
                HairlineRule()
                    .padding(.vertical, 6)

                VStack(alignment: .leading) {
                    Text("Badge Vinti")
                        .font(.atlas(17))
                        .foregroundStyle(.ink)

                    ScrollView(.horizontal) {
                        HStack {
                            HikeBadge(name: "Prima Escursione")
                            HikeBadge(name: "Giorno della Terra")
                                .hueRotation(Angle(degrees: 90))
                            HikeBadge(name: "Decima Escursione")
                                .grayscale(0.5)
                                .hueRotation(Angle(degrees: 45))
                        }
                        .padding(.bottom)
                    }
                }
            }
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

#Preview {
    ProfileSummary(profile: Profile.default)
        .environment(ModelData())
}
