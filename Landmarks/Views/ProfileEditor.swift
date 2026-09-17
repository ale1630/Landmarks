//
//  ProfileEditor.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI


struct ProfileEditor: View {
    @Binding var profile: Profile
    
    var dateRange: ClosedRange<Date> {
        
        let minDate = Calendar.current.date(byAdding: .year, value: -100, to: Date())!
        let maxDate = Date()
        
        return minDate...maxDate
    }
    
    var body: some View {
        List {
            HStack {
                Text("Nome Utente")
                    .foregroundStyle(.ink)
                Spacer()
                TextField("Nome Utente", text: $profile.username)
                    .foregroundStyle(.inkMuted)
                    .multilineTextAlignment(.trailing)
            }
            .listRowBackground(Color.paper)

            Toggle(isOn: $profile.prefersNotifications) {
                Text("Abilita Notifiche")
                    .foregroundStyle(.ink)
            }
            .tint(.accentColor)
            .listRowBackground(Color.paper)

            Picker("Foto Stagionale", selection: $profile.seasonalPhoto) {
                ForEach(Profile.Season.allCases) { season in
                    Text(season.rawValue).tag(season)
                }
            }
            .foregroundStyle(.ink)
            .listRowBackground(Color.paper)

            DatePicker(selection: $profile.goalDate, in: dateRange, displayedComponents: .date){
                Text("Data di nascita")
                    .foregroundStyle(.ink)
            }
            .tint(.accentColor)
            .listRowBackground(Color.paper)
        }
        .listStyle(.plain)
        .listRowSeparatorTint(.hairline)
        .scrollContentBackground(.hidden)
        .background(Color.paper)
    }
}


#Preview {
    ProfileEditor(profile: .constant(.default))
}
