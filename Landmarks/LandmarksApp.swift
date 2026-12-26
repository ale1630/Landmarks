import SwiftUI
import FirebaseCore

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}

@main
struct LandmarksApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var modelData = ModelData()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(modelData)
                // Aggiungi questo blocco .task qui!
                .task {
                    // Firebase è acceso: scarichiamo landmarks, profilo e preferiti in sicurezza
                    modelData.fetchLandmarks()
                    modelData.connectUser()

                    // SCOMMENTA LA RIGA SOTTO SOLO AL PRIMO AVVIO PER CARICARE I DATI, POI RICOMMENTALA
                    //modelData.uploadJSONToFirestore()
                }
        }
    }
}
