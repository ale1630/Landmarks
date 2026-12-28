import SwiftUI
import MapKit

/// Tutti i luoghi sulla mappa d'Italia. Con molta larghezza (iPad, iPhone Duo
/// aperto) la scheda del luogo sta accanto alla mappa, altrimenti si apre
/// da un riquadro in basso.
struct LandmarkMap: View {
    @Environment(ModelData.self) private var modelData
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var position = MapCameraPosition.region(Self.italy)
    @State private var category: Landmark.Category?
    @State private var selectedID: Landmark.ID?
    @State private var showingDetail = false
    @State private var leadingHalf: CGFloat = 0
    @State private var locationProvider = LocationProvider()
    @State private var showingLocationAlert = false
    @Environment(\.openURL) private var openURL

    private static let italy = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 41.8, longitude: 12.6),
        span: MKCoordinateSpan(latitudeDelta: 12.5, longitudeDelta: 13)
    )

    private var isWide: Bool { horizontalSizeClass == .regular }

    private var filteredLandmarks: [Landmark] {
        modelData.landmarks.filter { category == nil || $0.category == category }
    }

    private var selectedLandmark: Landmark? {
        filteredLandmarks.first { $0.id == selectedID }
    }

    var body: some View {
        HStack(spacing: 0) {
            NavigationStack {
                map
                    .navigationTitle("Mappa")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { mapToolbar }
                    .navigationDestination(isPresented: $showingDetail) {
                        if let selectedLandmark {
                            LandmarkDetail(landmark: selectedLandmark)
                        }
                    }
            }
            .frame(width: isWide && selectedLandmark != nil && leadingHalf > 0 ? leadingHalf : nil)

            if isWide, let selectedLandmark {
                NavigationStack {
                    LandmarkDetail(landmark: selectedLandmark, showsMap: false)
                        .id(selectedLandmark.id)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Chiudi", systemImage: "xmark") { selectedID = nil }
                                    .tint(.ink)
                            }
                        }
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.leadingHalfWidth } action: { leadingHalf = $0 }
        .onChange(of: isWide) { _, isWide in
            // Aprendo o chiudendo l'iPhone Duo il luogo scelto resta visibile.
            showingDetail = !isWide && selectedLandmark != nil
        }
        .onChange(of: category) {
            if selectedLandmark == nil { selectedID = nil }
        }
        .onAppear { locationProvider.requestPermissionIfNeeded() }
        .onChange(of: locationProvider.location) { _, location in
            guard let location else { return }
            withAnimation {
                position = .region(MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 1.2, longitudeDelta: 1.2)
                ))
            }
        }
        .onChange(of: locationProvider.status) { _, status in
            if status == .denied || status == .failed { showingLocationAlert = true }
        }
        .alert("Posizione non disponibile", isPresented: $showingLocationAlert) {
            if locationProvider.status == .denied, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Apri Impostazioni") { openURL(url) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(locationProvider.message ?? "")
        }
    }

    private var map: some View {
        Map(position: $position, selection: $selectedID) {
            // Il pallino blu: compare da solo quando la posizione è consentita.
            UserAnnotation()
                .tint(.blue)

            ForEach(filteredLandmarks) { landmark in
                Marker(
                    landmark.name,
                    systemImage: landmark.category.symbolName,
                    coordinate: landmark.locationCoordinate
                )
                .tint(modelData.isVisited(landmark) ? Color.green : Color.accentColor)
                .tag(landmark.id)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !isWide, let selectedLandmark {
                card(for: selectedLandmark)
            }
        }
        .overlay {
            if modelData.landmarks.isEmpty {
                if modelData.isLoading {
                    ProgressView("Caricamento dei luoghi…")
                        .padding()
                        .background(Color.paper)
                } else {
                    ContentUnavailableView(
                        "Nessun luogo da mostrare",
                        systemImage: "map",
                        description: Text("Controlla la connessione e riprova")
                    )
                    .background(Color.paper)
                }
            }
        }
    }

    private func card(for landmark: Landmark) -> some View {
        Button {
            showingDetail = true
        } label: {
            HStack(spacing: 12) {
                LandmarkRow(
                    landmark: landmark,
                    isFavorite: modelData.isFavorite(landmark),
                    isVisited: modelData.isVisited(landmark)
                )
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.inkMuted)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Color.paper)
        .overlay(alignment: .top) { HairlineRule() }
    }

    @ToolbarContentBuilder
    private var mapToolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text("Mappa")
                .font(.atlas(17))
                .foregroundStyle(.ink)
        }
        ToolbarItem(placement: .topBarLeading) {
            Button("Tutta l'Italia", systemImage: "arrow.up.left.and.arrow.down.right") {
                withAnimation { position = .region(Self.italy) }
            }
            .tint(.ink)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("La mia posizione", systemImage: "location") {
                locationProvider.requestLocation()
                if locationProvider.status == .denied { showingLocationAlert = true }
            }
            .disabled(locationProvider.status == .searching)
            .tint(.ink)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Picker("Categoria", selection: $category) {
                    Text("Tutte").tag(Landmark.Category?.none)
                    ForEach(Landmark.Category.allCases, id: \.self) { category in
                        Label(category.rawValue, systemImage: category.symbolName)
                            .tag(Landmark.Category?.some(category))
                    }
                }
            } label: {
                Label(
                    category?.rawValue ?? "Filtra per categoria",
                    systemImage: category?.symbolName ?? "line.3.horizontal.decrease.circle"
                )
            }
            .tint(category == nil ? Color.ink : Color.accentColor)
        }
    }
}

#Preview {
    LandmarkMap()
        .environment(ModelData())
}
