import Foundation

// MARK: - Token Input Warning

nonisolated enum TokenInputWarning: Equatable, Sendable {
    case likelyGlobalAPIKey
    case likelyOriginCAKey
    case likelyAccountOrZoneID
    case containsInvalidCharacters
    case tooShort(length: Int)

    var message: String {
        switch self {
        case .likelyGlobalAPIKey:
            String(
                localized: "login.warning.globalApiKey",
                defaultValue: "检测到 37 位十六进制密钥，这通常是 Global API Key。请改用 Cloudflare API Token（40 位以上，创建于「API 令牌」页面）。"
            )
        case .likelyOriginCAKey:
            String(
                localized: "login.warning.originCAKey",
                defaultValue: "检测到 v1.0- 开头的 Origin CA Key。请改用 Cloudflare API Token。"
            )
        case .likelyAccountOrZoneID:
            String(
                localized: "login.warning.accountOrZoneID",
                defaultValue: "检测到 32 位十六进制字符串，这通常是 Account ID 或 Zone ID，不是 API Token。"
            )
        case .containsInvalidCharacters:
            String(
                localized: "login.warning.invalidCharacters",
                defaultValue: "API Token 包含无效字符（如空格、引号或特殊符号），请确认只粘贴 Token 本体。"
            )
        case .tooShort(let length):
            String(
                localized: "login.warning.tooShort",
                defaultValue: "当前内容长度仅 \(length) 位，Cloudflare API Token 通常为 40 位或更长，请检查是否复制完整。"
            )
        }
    }
}

// MARK: - Verified Token Result

nonisolated struct VerifiedTokenContext: Sendable, Equatable {
    let tokenId: String?
    let accountId: String?
    let allowedZoneIds: [String]?
}

// MARK: - Login ViewModel

@Observable
final class LoginViewModel {

    var tokenInput = ""
    var labelInput = ""
    var isLoading = false
    var errorMessage: String?
    var showError = false
    /// Set only after a fully completed login so the view can play success feedback.
    private(set) var loginDidSucceed = false

    var normalizedToken: String {
        Self.normalizeTokenInput(tokenInput)
    }

    var inputWarning: TokenInputWarning? {
        Self.detectWarning(for: normalizedToken)
    }

    var wasAutoCleaned: Bool {
        let trimmed = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && normalizedToken != trimmed
    }

    var canSubmit: Bool {
        !normalizedToken.isEmpty && !isLoading
    }

    // MARK: - Token Sanitization & Validation

    /// Extracts a clean Cloudflare API Token from raw clipboard or field text.
    /// Handles surrounding quotes, invisible Unicode format characters, `Bearer <token>`,
    /// `Authorization: Bearer <token>`, `KEY=VALUE` lines, and Cloudflare's `curl` verification snippet.
    nonisolated static func normalizeTokenInput(_ raw: String) -> String {
        let strippedInvisible = stripInvisibleCharacters(from: raw)
        var candidate = strippedInvisible.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !candidate.isEmpty else { return "" }

        if let extractedBearer = extractBearerToken(from: candidate) {
            candidate = extractedBearer
        } else if let extractedEnvValue = extractEnvAssignmentValue(from: candidate) {
            candidate = extractedEnvValue
        }

        candidate = stripWrappingQuotes(candidate)

        // Rejoin tokens wrapped across lines when every non-newline character is a valid token char.
        if candidate.contains(where: \.isNewline) {
            let joined = candidate
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .joined()
            if !joined.isEmpty, isAllTokenCharacters(joined) {
                candidate = joined
            }
        }

        return stripWrappingQuotes(candidate)
    }

    nonisolated static func detectWarning(for normalizedToken: String) -> TokenInputWarning? {
        guard !normalizedToken.isEmpty else { return nil }

        if normalizedToken.lowercased().hasPrefix("v1.0-") {
            return .likelyOriginCAKey
        }
        if normalizedToken.count == 37, isHexString(normalizedToken) {
            return .likelyGlobalAPIKey
        }
        if normalizedToken.count == 32, isHexString(normalizedToken) {
            return .likelyAccountOrZoneID
        }
        if !isAllTokenCharacters(normalizedToken) {
            return .containsInvalidCharacters
        }
        if normalizedToken.count < 40 {
            return .tooShort(length: normalizedToken.count)
        }
        return nil
    }

    // MARK: - Login

    func login(authManager: AuthManager, apiClient: CloudflareAPIClient) async {
        let token = Self.normalizeTokenInput(tokenInput)
        guard !token.isEmpty else { return }

        if token != tokenInput {
            tokenInput = token
        }

        isLoading = true
        errorMessage = nil
        showError = false
        loginDidSucceed = false

        do {
            await apiClient.setToken(token)

            let verified = try await Self.verifyTokenAndResolveScope(
                token: token,
                apiClient: apiClient
            )

            let label = labelInput.trimmingCharacters(in: .whitespacesAndNewlines)
            try authManager.saveToken(
                token,
                label: label.isEmpty ? nil : label,
                allowedZoneIds: verified.allowedZoneIds
            )
            await apiClient.setToken(nil)
            errorMessage = nil
            showError = false
            loginDidSucceed = true
            isLoading = false
        } catch {
            await apiClient.setToken(nil)
            isLoading = false
            guard !error.isCancellation else { return }
            errorMessage = Self.formattedErrorMessage(for: error, normalizedToken: token)
            showError = true
            Task { await AppLogger.shared.error("auth", "login failed", details: error.localizedDescription) }
        }
    }

    /// Verifies a Cloudflare API Token, supporting both User API Tokens (`/user/tokens/verify`)
    /// and Account API Tokens (`/accounts/{account_id}/tokens/verify` or zone-scoped fallback).
    static func verifyTokenAndResolveScope(
        token: String,
        apiClient: CloudflareAPIClient
    ) async throws -> VerifiedTokenContext {
        do {
            let response: APIResponse<TokenVerifyResult> = try await apiClient.request(.verifyToken)
            guard response.success, response.result.status.lowercased() == "active" else {
                throw TokenVerificationError.inactiveStatus(response.result.status)
            }
            let allowedZoneIds = await fetchAllowedZoneIds(
                endpoint: .getTokenDetails(tokenId: response.result.id),
                apiClient: apiClient
            )
            return VerifiedTokenContext(
                tokenId: response.result.id,
                accountId: nil,
                allowedZoneIds: allowedZoneIds
            )
        } catch let primaryError {
            guard shouldAttemptAccountTokenFallback(after: primaryError, normalizedToken: token) else {
                throw primaryError
            }

            if let accountContext = try await verifyAccountScopedToken(apiClient: apiClient) {
                return accountContext
            }

            throw primaryError
        }
    }

    // MARK: - Account API Token Fallback

    private static func shouldAttemptAccountTokenFallback(
        after error: Error,
        normalizedToken: String
    ) -> Bool {
        guard detectWarning(for: normalizedToken) == nil else {
            return false
        }
        guard let apiError = error as? APIError else {
            return false
        }
        switch apiError {
        case .unauthorized, .forbidden:
            return true
        case .serverError(let statusCode, _):
            return statusCode == 400
        default:
            return false
        }
    }

    private static func verifyAccountScopedToken(
        apiClient: CloudflareAPIClient
    ) async throws -> VerifiedTokenContext? {
        // Path 1: Account API Tokens with Account Read can list accounts and verify directly.
        if let accountsResponse: APIResponse<[Account]> = try? await apiClient.request(.listAccounts),
           accountsResponse.success {
            for account in accountsResponse.result.prefix(3) {
                do {
                    let verifyResponse: APIResponse<TokenVerifyResult> = try await apiClient.request(
                        .verifyAccountToken(accountId: account.id)
                    )
                    guard verifyResponse.success else { continue }
                    guard verifyResponse.result.status.lowercased() == "active" else {
                        throw TokenVerificationError.inactiveStatus(verifyResponse.result.status)
                    }
                    let allowedZoneIds = await fetchAllowedZoneIds(
                        endpoint: .getAccountTokenDetails(accountId: account.id, tokenId: verifyResponse.result.id),
                        apiClient: apiClient
                    )
                    return VerifiedTokenContext(
                        tokenId: verifyResponse.result.id,
                        accountId: account.id,
                        allowedZoneIds: allowedZoneIds
                    )
                } catch let error as TokenVerificationError {
                    throw error
                } catch {
                    continue
                }
            }
        }

        // Path 2: Zone-scoped Account API Tokens without Account Read can still list zones.
        if let zonesResponse: APIResponse<[ZoneProbeItem]> = try? await apiClient.request(.listZones(page: 1, perPage: 1)),
           zonesResponse.success {
            if let accountId = zonesResponse.result.first?.account?.id {
                do {
                    let verifyResponse: APIResponse<TokenVerifyResult> = try await apiClient.request(
                        .verifyAccountToken(accountId: accountId)
                    )
                    if verifyResponse.success {
                        guard verifyResponse.result.status.lowercased() == "active" else {
                            throw TokenVerificationError.inactiveStatus(verifyResponse.result.status)
                        }
                        let allowedZoneIds = await fetchAllowedZoneIds(
                            endpoint: .getAccountTokenDetails(accountId: accountId, tokenId: verifyResponse.result.id),
                            apiClient: apiClient
                        )
                        return VerifiedTokenContext(
                            tokenId: verifyResponse.result.id,
                            accountId: accountId,
                            allowedZoneIds: allowedZoneIds
                        )
                    }
                } catch let error as TokenVerificationError {
                    throw error
                } catch {
                    // /zones already authenticated with HTTP 200; allow login even if token verify is restricted.
                }
                return VerifiedTokenContext(tokenId: nil, accountId: accountId, allowedZoneIds: nil)
            }
            return VerifiedTokenContext(tokenId: nil, accountId: nil, allowedZoneIds: nil)
        }

        return nil
    }

    private static func fetchAllowedZoneIds(
        endpoint: APIEndpoint,
        apiClient: CloudflareAPIClient
    ) async -> [String]? {
        do {
            let detailsResponse: APIResponse<TokenDetails> = try await apiClient.request(endpoint)
            let zonePrefix = "com.cloudflare.api.account.zone."
            var zoneIds: [String] = []
            for policy in detailsResponse.result.policies ?? [] {
                for key in (policy.resources ?? [:]).keys {
                    if key.hasPrefix(zonePrefix) {
                        let zoneId = String(key.dropFirst(zonePrefix.count))
                        if zoneId != "*" { zoneIds.append(zoneId) }
                    }
                }
            }
            return zoneIds.isEmpty ? nil : zoneIds
        } catch {
            // Graceful fallback - token may not have API Tokens Read permission
            return nil
        }
    }

    private static func formattedErrorMessage(for error: Error, normalizedToken: String) -> String {
        let baseMessage = error.localizedDescription
        guard let warning = detectWarning(for: normalizedToken) else {
            return baseMessage
        }
        if baseMessage.contains(warning.message) {
            return baseMessage
        }
        return "\(warning.message)\n\n\(baseMessage)"
    }

    // MARK: - String Helpers

    private nonisolated static let invisibleScalars: Set<Unicode.Scalar> = [
        "\u{200B}", // Zero-width space
        "\u{200C}", // Zero-width non-joiner
        "\u{200D}", // Zero-width joiner
        "\u{200E}", // Left-to-right mark
        "\u{200F}", // Right-to-left mark
        "\u{2060}", // Word joiner
        "\u{FEFF}", // Byte order mark
    ]

    private nonisolated static func stripInvisibleCharacters(from raw: String) -> String {
        var result = String.UnicodeScalarView()
        result.reserveCapacity(raw.unicodeScalars.count)
        for scalar in raw.unicodeScalars {
            if scalar == "\u{00A0}" {
                result.append(" ")
            } else if invisibleScalars.contains(scalar) {
                continue
            } else if CharacterSet.controlCharacters.contains(scalar),
                      scalar != "\n", scalar != "\r", scalar != "\t" {
                continue
            } else {
                result.append(scalar)
            }
        }
        return String(result)
    }

    private nonisolated static func extractBearerToken(from text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: #"(?i)\bbearer\s+["'`“”‘’]?([^\s"'`“”‘’\\;]+)"#) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range)
        guard let lastMatch = matches.last,
              lastMatch.numberOfRanges >= 2,
              let tokenRange = Range(lastMatch.range(at: 1), in: text) else {
            return nil
        }
        let extracted = String(text[tokenRange])
        return extracted.isEmpty ? nil : extracted
    }

    private nonisolated static func extractEnvAssignmentValue(from text: String) -> String? {
        guard !text.contains(where: \.isNewline),
              let equalsIndex = text.firstIndex(of: "=") else {
            return nil
        }
        let lhs = text[..<equalsIndex].trimmingCharacters(in: .whitespaces)
        let rhs = text[text.index(after: equalsIndex)...].trimmingCharacters(in: .whitespaces)
        guard !rhs.isEmpty else { return nil }

        let keyPart: Substring
        if lhs.lowercased().hasPrefix("export ") {
            keyPart = lhs.dropFirst("export ".count).trimmingCharacters(in: .whitespaces)[...]
        } else {
            keyPart = lhs[...]
        }

        guard !keyPart.isEmpty,
              keyPart.unicodeScalars.allSatisfy({
                  ($0 >= "A" && $0 <= "Z") || ($0 >= "a" && $0 <= "z") || ($0 >= "0" && $0 <= "9") || $0 == "_"
              }) else {
            return nil
        }
        return rhs
    }

    private nonisolated static func stripWrappingQuotes(_ value: String) -> String {
        let quoteChars = CharacterSet(charactersIn: "\"'`“”‘’")
        return value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: quoteChars)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private nonisolated static func isAllTokenCharacters(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy { scalar in
            (scalar >= "A" && scalar <= "Z")
                || (scalar >= "a" && scalar <= "z")
                || (scalar >= "0" && scalar <= "9")
                || scalar == "_"
                || scalar == "-"
        }
    }

    private nonisolated static func isHexString(_ value: String) -> Bool {
        !value.isEmpty && value.unicodeScalars.allSatisfy { scalar in
            (scalar >= "0" && scalar <= "9")
                || (scalar >= "a" && scalar <= "f")
                || (scalar >= "A" && scalar <= "F")
        }
    }
}

private nonisolated struct ZoneProbeItem: Decodable, Sendable {
    let id: String
    let account: ZoneAccount?
}

private nonisolated enum TokenVerificationError: LocalizedError, Sendable {
    case inactiveStatus(String)

    var errorDescription: String? {
        switch self {
        case .inactiveStatus(let status):
            let trimmed = status.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return L10n.accountTokenVerifyFailed
            }
            return "\(L10n.accountTokenVerifyFailed) (\(trimmed))"
        }
    }
}
