import SwiftUI

/// Gli itinerari in una riga orizzontale, come le categorie.
struct ItineraryRow: View {
    @Environment(ModelData.self) private var modelData

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("Itinerari")
                    .font(.atlas(19))
                    .italic()
                    .foregroundStyle(.ink)
                HairlineRule()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(modelData.availableItineraries) { itinerary in
                        NavigationLink {
                            ItineraryDetail(itinerary: itinerary)
                        } label: {
                            ItineraryCard(itinerary: itinerary)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }
}

private struct ItineraryCard: View {
    @Environment(ModelData.self) private var modelData
    var itinerary: Itinerary

    var body: some View {
        let stops = modelData.stops(of: itinerary)
        let visited = stops.filter(modelData.isVisited).count

        VStack(alignment: .leading, spacing: 8) {
            if let first = stops.first {
                LandmarkPhoto(landmark: first)
                    .frame(width: 220, height: 130)
                    .hairlineBorder(cornerRadius: 2)
            }

            Text(itinerary.name)
                .font(.atlas(15, weight: .medium))
                .foregroundStyle(.ink)
            Text(visited == 0 ? "\(stops.count) tappe" : "\(visited) tappe visitate su \(stops.count)")
                .font(.caption)
                .foregroundStyle(visited == stops.count ? Color.green : Color.inkMuted)
        }
        .multilineTextAlignment(.leading)
        .frame(width: 220, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ItineraryRow()
        .environment(ModelData())
}
