import Foundation
import Observation
import FirebaseFirestore
import SwiftData

@Observable
class ModelData {
    var landmarks: [Landmark] = []
    var profile = Profile.default
    var isLoading = false
    var errorMessage: String? = nil

    private let container: ModelContainer
    private var context: ModelContext

    var features: [Landmark] {
        landmarks.filter { $0.isFeatured }
    }

    var categories: [String: [Landmark]] {
        Dictionary(grouping: landmarks, by: { $0.category.rawValue })
    }

    init() {
        do {
            container = try ModelContainer(for: LandmarkCache.self, ProfileCache.self)
            context = ModelContext(container)
        } catch {
            fatalError("SwiftData non disponibile: \(error)")
        }
        loadFromCache()
        loadProfileFromCache()
    }

    // MARK: - Cache locale (SwiftData)

    private func loadFromCache() {
        let descriptor = FetchDescriptor<LandmarkCache>()
        do {
            let results: [LandmarkCache] = try context.fetch(descriptor)
            guard let cached = results.first else { return }
            let decoded = try JSONDecoder().decode([Landmark].self, from: cached.data)
            landmarks = decoded
        } catch {
            // Ignore cache errors silently
        }
    }

    private func saveToCache() {
        guard let data = try? JSONEncoder().encode(landmarks) else { return }
        let descriptor = FetchDescriptor<LandmarkCache>()
        do {
            let results: [LandmarkCache] = try context.fetch(descriptor)
            if let existing = results.first {
                existing.data = data
                existing.savedAt = Date()
            } else {
                let newCache = LandmarkCache(data: data)
                context.insert(newCache)
            }
            try context.save()
        } catch {
            // Ignore cache errors silently
        }
    }

    // MARK: - Cache locale profilo (SwiftData)

    private func loadProfileFromCache() {
        let descriptor = FetchDescriptor<ProfileCache>()
        do {
            let results: [ProfileCache] = try context.fetch(descriptor)
            guard let cached = results.first else { return }
            profile = try JSONDecoder().decode(Profile.self, from: cached.data)
        } catch {
            // Ignore cache errors silently
        }
    }

    private func saveProfileToCache() {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        let descriptor = FetchDescriptor<ProfileCache>()
        do {
            let results: [ProfileCache] = try context.fetch(descriptor)
            if let existing = results.first {
                existing.data = data
                existing.savedAt = Date()
            } else {
                context.insert(ProfileCache(data: data))
            }
            try context.save()
        } catch {
            // Ignore cache errors silently
        }
    }

    /// Salva il profilo modificato: aggiorna lo stato, la cache locale e Firestore.
    func saveProfile(_ newProfile: Profile) {
        profile = newProfile
        saveProfileToCache()
        syncProfileToFirestore()
    }

    // MARK: - Firestore (profilo)

    private func syncProfileToFirestore() {
        do {
            try Firestore.firestore().collection("profiles").document("shared").setData(from: profile, merge: true)
        } catch {
            errorMessage = "Impossibile sincronizzare il profilo: \(error.localizedDescription)"
        }
    }

    func fetchProfile() {
        Firestore.firestore().collection("profiles").document("shared").getDocument { snapshot, _ in
            guard let snapshot = snapshot, snapshot.exists,
                  let decoded = try? snapshot.data(as: Profile.self) else { return }
            self.profile = decoded
            self.saveProfileToCache()
        }
    }

    // MARK: - Firestore

    func fetchLandmarks() {
        // Mostra lo spinner solo se non abbiamo dati dalla cache
        if landmarks.isEmpty { isLoading = true }
        errorMessage = nil
        let db = Firestore.firestore()

        db.collection("landmarks").getDocuments { snapshot, error in
            self.isLoading = false

            if let error = error {
                // Se la cache è vuota, l'errore è bloccante → mostriamo l'alert
                if self.landmarks.isEmpty {
                    self.errorMessage = "Impossibile caricare i dati: \(error.localizedDescription)"
                }
                // Se abbiamo dati in cache, silenziosamente mostriamo quelli
                return
            }

            if let documents = snapshot?.documents {
                let fetched = documents.compactMap { try? $0.data(as: Landmark.self) }
                self.landmarks = fetched.sorted { $0.id < $1.id }
                self.saveToCache()
            }
        }
    }

    func setFavorite(_ isFavorite: Bool, for id: Int) {
        guard let index = landmarks.firstIndex(where: { $0.id == id }) else { return }
        landmarks[index].isFavorite = isFavorite
        saveToCache()

        let db = Firestore.firestore()
        db.collection("landmarks").document(String(id)).updateData(["isFavorite": isFavorite]) { error in
            if let error = error {
                self.errorMessage = "Impossibile salvare il preferito: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Seed (usare solo al primo avvio)

    func uploadJSONToFirestore() {
        let db = Firestore.firestore()
        let localLandmarks: [Landmark] = load("landmarkData.json")

        for landmark in localLandmarks {
            do {
                try db.collection("landmarks").document(String(landmark.id)).setData(from: landmark)
                print("✅ Caricato con successo: \(landmark.name)")
            } catch {
                print("❌ Errore nel caricamento di \(landmark.name): \(error.localizedDescription)")
            }
        }
    }
}

func load<T: Decodable>(_ filename: String) -> T {
    let data: Data

    guard let file = Bundle.main.url(forResource: filename, withExtension: nil)
    else { fatalError("Couldn't find \(filename) in main bundle.") }

    do {
        data = try Data(contentsOf: file)
    } catch {
        fatalError("Couldn't load \(filename) from main bundle:\n\(error)")
    }

    do {
        return try JSONDecoder().decode(T.self, from: data)
    } catch {
        fatalError("Couldn't parse \(filename) as \(T.self):\n\(error)")
    }
}
