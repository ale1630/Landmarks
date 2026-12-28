import AuthenticationServices
import CryptoKit
import SwiftUI

/// Accesso con Apple, facoltativo: serve a ritrovare preferiti, luoghi
/// visitati e profilo su un altro dispositivo.
struct AccountSection: View {
    @Environment(ModelData.self) private var modelData
    @Environment(\.colorScheme) private var colorScheme
    @State private var nonce = ""
    @State private var isWorking = false
    @State private var isDeleting = false
    @State private var isConfirmingSignOut = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HairlineRule()
                .padding(.vertical, 6)

            Text("Account")
                .font(.atlas(17))
                .foregroundStyle(.ink)

            if modelData.isSignedIn {
                signedIn
            } else {
                Text("Accedi per ritrovare preferiti e luoghi visitati anche su un altro dispositivo.")
                    .foregroundStyle(.inkMuted)
                appleButton(.signIn) { authorization, nonce in
                    try await modelData.signIn(with: authorization, nonce: nonce)
                }
            }

            if isWorking {
                ProgressView()
            }

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .disabled(isWorking)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private var signedIn: some View {
        Text(modelData.accountEmail ?? "Accesso effettuato con Apple")
            .foregroundStyle(.inkMuted)

        if isDeleting {
            Text("Per eliminare l'account e tutti i tuoi dati, conferma con Apple. Non si può annullare.")
                .foregroundStyle(.ink)
            appleButton(.continue) { authorization, nonce in
                try await modelData.deleteAccount(confirmedBy: authorization, nonce: nonce)
                isDeleting = false
            }
            Button("Annulla") { isDeleting = false }
                .tint(.ink)
        } else {
            Button("Esci") { isConfirmingSignOut = true }
                .tint(.ink)
                .confirmationDialog(
                    "Vuoi uscire?",
                    isPresented: $isConfirmingSignOut,
                    titleVisibility: .visible
                ) {
                    Button("Esci", role: .destructive, action: signOut)
                } message: {
                    Text("I tuoi dati restano nell'account e tornano quando accedi di nuovo.")
                }
            Button("Elimina account", role: .destructive) { isDeleting = true }
        }
    }

    private func signOut() {
        do {
            try modelData.signOut()
            errorMessage = nil
        } catch {
            errorMessage = "Uscita non riuscita: \(error.localizedDescription)"
        }
    }

    private func appleButton(
        _ label: SignInWithAppleButton.Label,
        action: @escaping (ASAuthorization, String) async throws -> Void
    ) -> some View {
        SignInWithAppleButton(label) { request in
            // Apple firma l'impronta del codice casuale; Firebase la confronta con l'originale.
            nonce = UUID().uuidString + UUID().uuidString
            request.requestedScopes = [.email]
            request.nonce = SHA256.hash(data: Data(nonce.utf8))
                .map { String(format: "%02x", $0) }
                .joined()
        } onCompletion: { result in
            switch result {
            case .success(let authorization):
                let usedNonce = nonce
                Task {
                    isWorking = true
                    errorMessage = nil
                    do {
                        try await action(authorization, usedNonce)
                    } catch {
                        errorMessage = "Operazione non riuscita: \(error.localizedDescription)"
                    }
                    isWorking = false
                }
            case .failure(let error):
                if (error as? ASAuthorizationError)?.code != .canceled {
                    errorMessage = "Accesso con Apple non riuscito: \(error.localizedDescription)"
                }
            }
        }
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        .id(colorScheme)
        .frame(maxWidth: 340)
        .frame(height: 44)
    }
}

#Preview {
    AccountSection()
        .padding()
        .environment(ModelData())
}
