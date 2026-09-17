/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing the list of landmarks.
 */

import SwiftUI


struct ContentView: View {
    @State private var selection: Tab = .featured
    
    
    enum Tab {
        case featured
        case list
    }
    
    
    var body: some View {
        TabView(selection: $selection) {
            CategoryHome()
                .tabItem {
                    Label("In Primo Piano", systemImage: "map")
                }
                .tag(Tab.featured)
            
            
            LandmarkList()
                .tabItem {
                    Label("Elenco", systemImage: "list.bullet")
                }
                .tag(Tab.list)
        }
        .tint(.accentColor)
        .toolbarBackground(Color.paper, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}


#Preview {
    ContentView()
        .environment(ModelData())
}
