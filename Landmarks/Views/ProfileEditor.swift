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
                Spacer()
                TextField("Nome Utente", text: $profile.username)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
            
            Toggle(isOn: $profile.prefersNotifications) {
                Text("Abilita Notifiche")
            }
            
            Picker("Foto Stagionale", selection: $profile.seasonalPhoto) {
                ForEach(Profile.Season.allCases) { season in
                    Text(season.rawValue).tag(season)
                }
            }
            
            DatePicker(selection: $profile.goalDate, in: dateRange, displayedComponents: .date){
                Text("Data di nascita")
            }
            
            
        }
    }
}


#Preview {
    ProfileEditor(profile: .constant(.default))
}
