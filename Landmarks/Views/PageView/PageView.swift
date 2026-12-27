//
//  PageView.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI

struct PageView<Page: View>: View {
    var pages: [Page]
    @State private var currentPage = 0
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Dove c'è molta larghezza o poca altezza la foto è più bassa,
    /// così sotto si vedono ancora le categorie.
    private var pageRatio: CGFloat {
        horizontalSizeClass == .regular || verticalSizeClass == .compact ? 21 / 9 : 3 / 2
    }
    
    
    var body: some View {
        VStack(spacing: 0) {
            PageViewController(pages: pages, currentPage: $currentPage)
                .aspectRatio(pageRatio, contentMode: .fit)
            PageControl(numberOfPages: pages.count, currentPage: $currentPage)
                .frame(height: 28)
        }
        .onChange(of: pages.count) { _, count in
            currentPage = min(currentPage, max(count - 1, 0))
        }
    }
}


#Preview {
    PageView(pages: ModelData().features.map { FeatureCard(landmark: $0) })
}
