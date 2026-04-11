import Foundation
import Observation
import FirebaseFirestore


@Observable
class ModelData {
    // Iniziamo con un array vuoto, verrà riempito appena i dati arrivano da Firebase
    var landmarks: [Landmark] = []
    
    var profile = Profile.default
    
    var features: [Landmark] {
        landmarks.filter { $0.isFeatured }
    }
    
    var categories: [String: [Landmark]] {
        Dictionary(
            grouping: landmarks, by: { $0.category.rawValue }
        )
    }
    
    init() {
    }
    
    // MARK: - Funzione per SCARICARE i dati da Firebase
    func fetchLandmarks() {
        let db = Firestore.firestore()
        
        db.collection("landmarks").getDocuments { snapshot, error in
            if let error = error {
                print("Errore nel download dei dati: \(error.localizedDescription)")
                return
            }
            
            if let documents = snapshot?.documents {
                // Decodifica automatica da Firestore a Landmark
                let fetchedLandmarks = documents.compactMap { document -> Landmark? in
                    try? document.data(as: Landmark.self)
                }
                
                // Aggiorniamo l'array principale, ordinandolo per ID
                self.landmarks = fetchedLandmarks.sorted(by: { $0.id < $1.id })
            }
        }
    }
    
    // MARK: - Funzione temporanea per CARICARE il JSON su Firebase
    func uploadJSONToFirestore() {
        let db = Firestore.firestore()
        // Usiamo la vecchia funzione load per leggere il file locale
        let localLandmarks: [Landmark] = load("landmarkData.json")
        
        for landmark in localLandmarks {
            do {
                // Usiamo l'id del landmark come nome del documento per non avere duplicati
                try db.collection("landmarks").document(String(landmark.id)).setData(from: landmark)
                print("✅ Caricato con successo: \(landmark.name)")
            } catch {
                print("❌ Errore nel caricamento di \(landmark.name): \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Manteniamo la vecchia funzione load()
// Ci serve per far funzionare uploadJSONToFirestore() leggendo il file originale
func load<T: Decodable>(_ filename: String) -> T {
    let data: Data
    
    guard let file = Bundle.main.url(forResource: filename, withExtension: nil)
    else {
        fatalError("Couldn't find \(filename) in main bundle.")
    }
    
    do {
        data = try Data(contentsOf: file)
    } catch {
        fatalError("Couldn't load \(filename) from main bundle:\n\(error)")
    }
    
    do {
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    } catch {
        fatalError("Couldn't parse \(filename) as \(T.self):\n\(error)")
    }
}
