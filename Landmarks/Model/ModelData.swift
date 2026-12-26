import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore
import SwiftData

@Observable
class ModelData {
    var landmarks: [Landmark] = []
    var profile = Profile.default
    private(set) var favoriteIDs: Set<Int> = []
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
        favoriteIDs = Set(savedFavoriteIDs ?? [])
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

    // MARK: - Firestore (dati per utente, accesso anonimo)

    private var profileDocument: DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return Firestore.firestore().collection("profiles").document(uid)
    }

    private var favoritesDocument: DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return Firestore.firestore().collection("favorites").document(uid)
    }

    /// Accede in modo anonimo (l'accesso persiste tra gli avvii) e scarica profilo e preferiti.
    func connectUser() {
        if Auth.auth().currentUser != nil {
            fetchProfile()
            fetchFavorites()
            return
        }
        Auth.auth().signInAnonymously { _, error in
            if let error {
                // Profilo e preferiti restano comunque salvati sul dispositivo.
                print("Accesso anonimo non riuscito: \(error.localizedDescription)")
                return
            }
            self.fetchProfile()
            self.fetchFavorites()
        }
    }

    private func fetchProfile() {
        profileDocument?.getDocument { snapshot, error in
            guard error == nil, let snapshot else { return }
            if !snapshot.exists {
                // Primo accesso: il documento parte dal profilo già salvato sul dispositivo.
                self.syncProfileToFirestore()
            } else if let decoded = try? snapshot.data(as: Profile.self) {
                self.profile = decoded
                self.saveProfileToCache()
            }
        }
    }

    private func syncProfileToFirestore() {
        guard let document = profileDocument else {
            errorMessage = "Profilo salvato solo su questo dispositivo: la connessione a Firebase non è disponibile."
            return
        }
        do {
            try document.setData(from: profile, merge: true) { error in
                if let error {
                    self.errorMessage = "Impossibile sincronizzare il profilo: \(error.localizedDescription)"
                }
            }
        } catch {
            errorMessage = "Impossibile sincronizzare il profilo: \(error.localizedDescription)"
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

            guard let snapshot else { return }

            let fetched: [Landmark] = snapshot.documents.compactMap { document in
                do {
                    return try document.data(as: Landmark.self)
                } catch {
                    // Documento non valido: teniamo l'ultima versione buona, se c'è.
                    print("Luogo \(document.documentID) non valido: \(error)")
                    return self.landmarks.first { String($0.id) == document.documentID }
                }
            }

            // Offline Firestore può rispondere con un elenco vuoto e nessun errore:
            // un risultato vuoto non deve mai sostituire i dati già salvati.
            guard !fetched.isEmpty else {
                if self.landmarks.isEmpty {
                    self.errorMessage = snapshot.metadata.isFromCache
                        ? "Impossibile caricare i dati: controlla la connessione e riprova."
                        : "Nessun luogo disponibile al momento."
                }
                return
            }

            self.landmarks = fetched.sorted { $0.id < $1.id }
            self.saveToCache()
        }
    }

    // MARK: - Preferiti (per utente)

    private static let favoritesKey = "favoriteIDs"

    /// `nil` se su questo dispositivo non è mai stato toccato né scaricato un preferito.
    private var savedFavoriteIDs: [Int]? {
        UserDefaults.standard.array(forKey: Self.favoritesKey) as? [Int]
    }

    private func saveFavoritesLocally() {
        UserDefaults.standard.set(favoriteIDs.sorted(), forKey: Self.favoritesKey)
    }

    func isFavorite(_ landmark: Landmark) -> Bool {
        favoriteIDs.contains(landmark.id)
    }

    func setFavorite(_ isFavorite: Bool, for id: Int) {
        if isFavorite {
            favoriteIDs.insert(id)
        } else {
            favoriteIDs.remove(id)
        }
        saveFavoritesLocally()
        syncFavoritesToFirestore()
    }

    /// L'utente anonimo corrisponde a un solo dispositivo, quindi i preferiti locali
    /// hanno la precedenza; quelli remoti servono solo se in locale non c'è nulla
    /// (per esempio dopo una reinstallazione).
    private func fetchFavorites() {
        favoritesDocument?.getDocument { snapshot, error in
            guard error == nil, let snapshot else { return }
            let remote = snapshot.data()?["ids"] as? [Int]

            if let local = self.savedFavoriteIDs {
                if Set(local) != Set(remote ?? []) { self.syncFavoritesToFirestore() }
            } else if let remote {
                self.favoriteIDs = Set(remote)
                self.saveFavoritesLocally()
            }
        }
    }

    /// Se fallisce, i preferiti restano sul dispositivo e si riprova al prossimo avvio.
    private func syncFavoritesToFirestore() {
        favoritesDocument?.setData(["ids": favoriteIDs.sorted()]) { error in
            if let error {
                print("Preferiti non sincronizzati: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Seed (usare solo al primo avvio)
    // firestore.rules vieta all'app di scrivere i luoghi: per usare il seed bisogna
    // consentire temporaneamente la scrittura su "landmarks" e poi ripristinare le regole.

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
