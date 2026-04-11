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
                Text(profile.username)
                    .bold()
                    .font(.title)
                
                
                Text("Notifiche: \(profile.prefersNotifications ? "On": "Off" )")
                Text("Foto Stagionale: \(profile.seasonalPhoto.rawValue)")
                
                Text("Data di nascita: ") + Text(profile.goalDate, style: .date)
                
                
                Divider()
                
                
                VStack(alignment: .leading) {
                    Text("Badge Vinti")
                        .font(.headline)
                    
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


#Preview {
    ProfileSummary(profile: Profile.default)
        .environment(ModelData())
}
