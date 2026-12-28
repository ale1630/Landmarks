import MapKit
import SwiftUI

/// Il percorso sulla mappa e l'elenco delle tappe: una sopra l'altro, o
/// affiancati quando c'è spazio.
struct ItineraryDetail: View {
    @Environment(ModelData.self) private var modelData
    var itinerary: Itinerary

    @State private var size = CGSize.zero
    @State private var leadingHalf: CGFloat = 0

    private var isWide: Bool { size.width >= 700 }

    private var stops: [Landmark] { modelData.stops(of: itinerary) }

    var body: some View {
        let layout = isWide
            ? AnyLayout(HStackLayout(spacing: 0))
            : AnyLayout(VStackLayout(spacing: 0))
        layout {
            map
                .frame(
                    width: isWide ? leadingHalf : nil,
                    height: isWide || size.height == 0 ? nil : min(320, size.height * 0.42)
                )
            stopList
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.leadingHalfWidth } action: { leadingHalf = $0 }
        .background(Color.paper)
        .navigationTitle(itinerary.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(itinerary.name)
                    .font(.atlas(17))
                    .foregroundStyle(.ink)
            }
        }
    }

    private var map: some View {
        Map(initialPosition: .automatic) {
            // Linea d'aria tra le tappe: indica l'ordine, non la strada.
            MapPolyline(coordinates: stops.map(\.locationCoordinate))
                .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))

            ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                Marker(stop.name, monogram: Text("\(index + 1)"), coordinate: stop.locationCoordinate)
                    .tint(modelData.isVisited(stop) ? Color.green : Color.accentColor)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
    }

    private var stopList: some View {
        let visited = stops.filter(modelData.isVisited).count

        return List {
            VStack(alignment: .leading, spacing: 12) {
                Text(itinerary.description)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(5)
                    .foregroundStyle(.ink)

                if !stops.isEmpty {
                    ProgressView(value: Double(visited), total: Double(stops.count)) {
                        Text("\(visited) tappe visitate su \(stops.count)")
                            .font(.caption)
                            .foregroundStyle(.inkMuted)
                    }
                    .tint(visited == stops.count ? Color.green : Color.accentColor)
                }
            }
            .padding(.vertical, 8)
            .listRowBackground(Color.paper)

            ForEach(Array(stops.enumerated()), id: \.element.id) { index, stop in
                NavigationLink {
                    LandmarkDetail(landmark: stop)
                } label: {
                    HStack(spacing: 12) {
                        Text("\(index + 1)")
                            .font(.atlas(17))
                            .monospacedDigit()
                            .foregroundStyle(.inkMuted)
                            .frame(minWidth: 20)
                            .accessibilityLabel("Tappa \(index + 1)")
                        LandmarkRow(
                            landmark: stop,
                            isFavorite: modelData.isFavorite(stop),
                            isVisited: modelData.isVisited(stop)
                        )
                    }
                }
                .listRowBackground(Color.paper)
            }
        }
        .listStyle(.plain)
        .listRowSeparatorTint(.hairline)
        .scrollContentBackground(.hidden)
        .background(Color.paper)
    }
}

#Preview {
    NavigationStack {
        ItineraryDetail(itinerary: Itinerary(
            id: 1,
            name: "Laghi del Nord",
            description: "Cinque laghi ai piedi delle Alpi.",
            landmarkIDs: [1061, 1020, 1022, 1023, 1021]
        ))
    }
    .environment(ModelData())
}
