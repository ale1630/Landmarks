/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view showing the details for a landmark.
 */

import SwiftUI

struct LandmarkDetail: View {
    @Environment(ModelData.self) var modelData
    var landmark: Landmark
    /// `false` quando la scheda è già accanto a una mappa.
    var showsMap = true
    
    private var isFavorite: Binding<Bool> {
        Binding(
            get: { modelData.isFavorite(landmark) },
            set: { modelData.setFavorite($0, for: landmark.id) }
        )
    }

    private var isVisited: Binding<Bool> {
        Binding(
            get: { modelData.isVisited(landmark) },
            set: { modelData.setVisited($0, for: landmark.id) }
        )
    }

    // Lo spazio della vista, non il tipo di dispositivo: vale anche per
    // iPad, Split View e iPhone Duo aperto o chiuso.
    @State private var size = CGSize.zero
    @State private var leadingHalf: CGFloat = 0

    private var isWide: Bool { size.width >= 700 }

    /// Mappa alta 300 punti, meno se lo schermo è basso (telefono in orizzontale).
    private var mapHeight: CGFloat {
        size.height > 0 ? min(300, max(150, size.height * 0.45)) : 300
    }

    var body: some View {
        ScrollView {
            let layout = isWide
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                : AnyLayout(VStackLayout(spacing: 0))
            layout {
                header
                    .frame(width: isWide ? leadingHalf : nil)
                    .frame(maxWidth: isWide ? nil : .infinity)
                information
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .onGeometryChange(for: CGFloat.self) { $0.leadingHalfWidth } action: { leadingHalf = $0 }
        .background(Color.paper)
        .navigationTitle(landmark.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(landmark.name)
                    .font(.atlas(17))
                    .foregroundStyle(.ink)
            }
        }
        .alert(
            "Errore",
            isPresented: Binding(
                get: { modelData.errorMessage != nil },
                set: { if !$0 { modelData.errorMessage = nil } }
            )
        ) {
            Button("OK") { modelData.errorMessage = nil }
        } message: {
            Text(modelData.errorMessage ?? "")
        }
    }

    private var header: some View {
        VStack(spacing: 0) {
            if showsMap {
                MapView(coordinate: landmark.locationCoordinate, title: landmark.name)
                    .frame(height: mapHeight)

                CircleImage(landmark: landmark)
                    .offset(y: -130)
                    .padding(.bottom, -130)
            } else {
                CircleImage(landmark: landmark)
                    .padding(.top, 20)
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        VisitedButton(isSet: isVisited)

        if let directionsURL {
            Link(destination: directionsURL) {
                Label("Indicazioni", systemImage: "arrow.triangle.turn.up.right.diamond")
                    .font(.subheadline)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .tint(.ink)
        }
    }

    /// Apre Mappe di Apple con il percorso verso il luogo.
    private var directionsURL: URL? {
        let coordinate = landmark.locationCoordinate
        return URL(string: "https://maps.apple.com/?daddr=\(coordinate.latitude),\(coordinate.longitude)")
    }

    private var information: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(landmark.name)
                    .font(.atlas(30))
                    .foregroundStyle(.ink)
                FavoriteButton(isSet: isFavorite)
            }

            HStack {
                Text(landmark.park)
                Spacer()
                Text(landmark.state)
            }
            .font(.subheadline)
            .foregroundStyle(.inkMuted)

            HStack {
                Text(landmark.category.rawValue)
                Spacer()
                Text(landmark.coordinateLabel)
                    .monospacedDigit()
            }
            .font(.caption)
            .foregroundStyle(.inkMuted)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { actions }
                VStack(alignment: .leading, spacing: 10) { actions }
            }

            HairlineRule()

            Text("Informazioni su \(landmark.name)")
                .font(.atlas(19))
                .foregroundStyle(.ink)
            Text(landmark.description)
                .font(.system(.body, design: .serif))
                .lineSpacing(5)
                .foregroundStyle(.ink)

            if landmark.photoCredit != nil || landmark.isFeatured {
                HairlineRule()
                VStack(alignment: .leading, spacing: 6) {
                    if let credit = landmark.photoCredit {
                        PhotoCreditLink(label: "Foto", credit: credit)
                    }
                    if landmark.isFeatured, let credit = landmark.featurePhotoCredit {
                        PhotoCreditLink(label: "Foto in evidenza", credit: credit)
                    }
                }
            }
        }
        .padding()
    }
}

extension GeometryProxy {
    /// Larghezza della colonna sinistra che finisce a metà schermo, dove
    /// l'iPhone Duo ha la cerniera. I margini di sistema possono stare su un
    /// lato solo, quindi non basta dividere in due lo spazio della vista.
    var leadingHalfWidth: CGFloat {
        let fullWidth = size.width + safeAreaInsets.leading + safeAreaInsets.trailing
        return max(0, fullWidth / 2 - safeAreaInsets.leading)
    }
}

/// Autore e licenza di una foto, con il link alla pagina originale.
private struct PhotoCreditLink: View {
    var label: String
    var credit: Landmark.PhotoCredit

    private var text: String { "\(label): \(credit.caption)" }

    var body: some View {
        Group {
            if let url = URL(string: credit.source) {
                Link(destination: url) { Text(text) }
            } else {
                Text(text)
            }
        }
        .font(.caption)
        .foregroundStyle(.inkMuted)
        .multilineTextAlignment(.leading)
    }
}

#Preview {
    let modelData = ModelData()
    if let landmark = modelData.landmarks.first {
        LandmarkDetail(landmark: landmark)
            .environment(modelData)
    }
}
