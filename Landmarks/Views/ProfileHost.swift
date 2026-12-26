//
//  ProfileHost.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI


struct ProfileHost: View {
    @Environment(ModelData.self) var modelData
    @State private var isEditing = false
    @State private var draftProfile = Profile.default
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                if isEditing {
                    Button("Annulla", role: .cancel) {
                        withAnimation { isEditing = false }
                    }
                    .tint(.inkMuted)
                }
                Spacer()
                Button(isEditing ? "Fine" : "Modifica") {
                    if isEditing {
                        modelData.saveProfile(draftProfile)
                    } else {
                        draftProfile = modelData.profile
                    }
                    withAnimation { isEditing.toggle() }
                }
                .tint(.accentColor)
            }

            HairlineRule()

            if isEditing {
                ProfileEditor(profile: $draftProfile)
            } else {
                ProfileSummary(profile: modelData.profile)
            }
        }
        .padding()
        .background(Color.paper)
        // Durante la modifica si esce solo con "Annulla" o "Fine".
        .interactiveDismissDisabled(isEditing)
    }
}


#Preview {
    ProfileHost()
        .environment(ModelData())
}
