import SwiftUI

// MARK: - Login View

struct LoginView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @State private var viewModel = LoginViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    headerSection
                    tokenFormSection
                    submitButton
                    helpSection
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
            }
            .navigationTitle(L10n.loginTitle)
            .alert(L10n.error, isPresented: $viewModel.showError) {
                Button(L10n.ok) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "cloud.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)

            Text("SteveCFDNS")
                .font(.largeTitle.bold())

            Text(L10n.loginSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Form

    private var tokenFormSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.loginTokenLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                SecureField(L10n.loginTokenPlaceholder, text: $viewModel.tokenInput)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .textInputAutocapitalization(.never)
                    #endif
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.loginNoteLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(L10n.loginNotePlaceholder, text: $viewModel.labelInput)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
            }
        }
    }

    // MARK: - Submit

    private var submitButton: some View {
        Button {
            Task {
                await viewModel.login(authManager: authManager, apiClient: apiClient)
            }
        } label: {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(L10n.loginSubmit)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!viewModel.canSubmit)
        .accessibilityLabel(L10n.loginSubmit)
        .accessibilityHint(L10n.loginSubmitHint)
    }

    // MARK: - Help

    private var helpSection: some View {
        VStack(spacing: 8) {
            Text(L10n.loginHelpTitle)
                .font(.footnote.bold())

            Text(L10n.loginHelpStep)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Text(L10n.loginRecommendedPermission)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 16)
    }
}
