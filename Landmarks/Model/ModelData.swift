import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore
import SwiftData

@Observable
class ModelData {
    var landmarks: [Landmark] = []
    private(set) var itineraries: [Itinerary] = []
    var profile = Profile.default
    private(set) var favoriteIDs: Set<Int> = []
    private(set) var visitedIDs: Set<Int> = []
    var isLoading = false
    var errorMessage: String? = nil

    private let container: ModelContainer
    private var context: ModelContext
    /// `false` finché il dispositivo non ha dati propri (prima installazione):
    /// allora si aggiungono quelli di Firestore.
    @ObservationIgnored private var hasLocalPlaces = false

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
        visitedIDs = Set(savedVisitedIDs ?? [])
        hasLocalPlaces = savedFavoriteIDs != nil || savedVisitedIDs != nil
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

    /// Preferiti (`ids`) e luoghi visitati (`visited`) dell'utente.
    private var placesDocument: DocumentReference? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return Firestore.firestore().collection("favorites").document(uid)
    }

    /// Accede in modo anonimo (l'accesso persiste tra gli avvii) e scarica profilo, preferiti e luoghi visitati.
    func connectUser() {
        if Auth.auth().currentUser != nil {
            fetchProfile()
            fetchPlaces()
            return
        }
        Auth.auth().signInAnonymously { _, error in
            if let error {
                // Profilo, preferiti e luoghi visitati restano comunque salvati sul dispositivo.
                print("Accesso anonimo non riuscito: \(error.localizedDescription)")
                return
            }
            self.fetchProfile()
            self.fetchPlaces()
        }
    }

    private func fetchProfile() {
        guard let document = profileDocument else { return }
        document.getDocument { snapshot, error in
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

    // MARK: - Itinerari

    /// Senza connessione risponde la copia che Firestore tiene sul dispositivo.
    /// Se manca anche quella, la sezione non compare e il resto dell'app funziona lo stesso.
    func fetchItineraries() {
        Firestore.firestore().collection("itineraries").getDocuments { snapshot, error in
            guard let snapshot else {
                print("Itinerari non disponibili: \(error?.localizedDescription ?? "errore sconosciuto")")
                return
            }
            self.itineraries = snapshot.documents
                .compactMap { document -> Itinerary? in
                    do {
                        return try document.data(as: Itinerary.self)
                    } catch {
                        print("Itinerario \(document.documentID) non valido: \(error)")
                        return nil
                    }
                }
                .sorted { $0.id < $1.id }
        }
    }

    /// Le tappe nell'ordine di viaggio, senza i luoghi non ancora scaricati.
    func stops(of itinerary: Itinerary) -> [Landmark] {
        itinerary.landmarkIDs.compactMap { id in landmarks.first { $0.id == id } }
    }

    var availableItineraries: [Itinerary] {
        itineraries.filter { !stops(of: $0).isEmpty }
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
        syncPlace(id, isIncluded: isFavorite, in: "ids")
    }

    // MARK: - Luoghi visitati (per utente)

    private static let visitedKey = "visitedIDs"

    /// `nil` se su questo dispositivo non è mai stato segnato né scaricato un luogo visitato.
    private var savedVisitedIDs: [Int]? {
        UserDefaults.standard.array(forKey: Self.visitedKey) as? [Int]
    }

    private func saveVisitedLocally() {
        UserDefaults.standard.set(visitedIDs.sorted(), forKey: Self.visitedKey)
    }

    func isVisited(_ landmark: Landmark) -> Bool {
        visitedIDs.contains(landmark.id)
    }

    func setVisited(_ isVisited: Bool, for id: Int) {
        if isVisited {
            visitedIDs.insert(id)
        } else {
            visitedIDs.remove(id)
        }
        saveVisitedLocally()
        syncPlace(id, isIncluded: isVisited, in: "visited")
    }

    struct RegionProgress: Identifiable {
        var name: String
        var visited: Int
        var total: Int
        var id: String { name }
    }

    var visitedCount: Int { landmarks.filter(isVisited).count }

    /// Prima le regioni con più luoghi visitati, poi in ordine alfabetico.
    var regionProgress: [RegionProgress] {
        Dictionary(grouping: landmarks, by: \.state)
            .map { RegionProgress(name: $0.key, visited: $0.value.filter(isVisited).count, total: $0.value.count) }
            .sorted {
                $0.visited != $1.visited
                    ? $0.visited > $1.visited
                    : $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    // MARK: - Sincronizzazione di preferiti e visitati

    /// Un utente anonimo corrisponde a un solo dispositivo, quindi vincono i dati locali.
    /// Se il dispositivo non ha ancora dati propri, i due elenchi si uniscono.
    private func fetchPlaces() {
        guard let document = placesDocument else { return }
        document.getDocument { snapshot, error in
            guard error == nil, let snapshot else { return }
            let remoteFavorites = Set(snapshot.data()?["ids"] as? [Int] ?? [])
            let remoteVisited = Set(snapshot.data()?["visited"] as? [Int] ?? [])

            if !self.hasLocalPlaces {
                self.favoriteIDs.formUnion(remoteFavorites)
                self.visitedIDs.formUnion(remoteVisited)
            }
            self.hasLocalPlaces = true
            self.saveFavoritesLocally()
            self.saveVisitedLocally()

            if self.favoriteIDs != remoteFavorites || self.visitedIDs != remoteVisited {
                document.setData([
                    "ids": self.favoriteIDs.sorted(),
                    "visited": self.visitedIDs.sorted()
                ], merge: true, completion: Self.logPlacesError)
            }
        }
    }

    /// Invia solo la modifica, così non cancella dati non ancora scaricati.
    /// Se fallisce, i dati restano sul dispositivo.
    private func syncPlace(_ id: Int, isIncluded: Bool, in field: String) {
        let change = isIncluded ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id])
        placesDocument?.setData([field: change], merge: true, completion: Self.logPlacesError)
    }

    @Sendable private static func logPlacesError(_ error: Error?) {
        if let error {
            print("Preferiti e visitati non sincronizzati: \(error.localizedDescription)")
        }
    }
}
