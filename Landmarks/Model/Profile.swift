//
//  Profile.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import Foundation

struct Profile: Codable {
    var username: String
    var prefersNotifications = true
    var seasonalPhoto = Season.winter
    var goalDate = Date()

    static let `default` = Profile(username: "Alessandro Chiesa")

    enum Season: String, CaseIterable, Identifiable, Codable {
        case spring = "🌷"
        case summer = "🌞"
        case autumn = "🍂"
        case winter = "☃️"
        
        
        var id: String { rawValue }
    }
}
