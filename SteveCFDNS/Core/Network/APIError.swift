import Foundation

// MARK: - API Error

nonisolated enum APIError: LocalizedError, Sendable {
    case unauthorized
    case forbidden(errors: [APIErrorDetail] = [])
    case notFound
    case rateLimited(retryAfter: TimeInterval)
    case serverError(statusCode: Int, errors: [APIErrorDetail])
    case invalidResponse
    case decodingFailed(String)
    case networkError(String)
    case invalidURL
    case noToken
    case missingConfiguration(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return L10n.apiErrorUnauthorized
        case .forbidden(let errors):
            if let first = errors.first?.detailedMessage, !first.isEmpty {
                return L10n.apiErrorForbiddenDetail(first)
            }
            return L10n.apiErrorForbidden
        case .notFound:
            return L10n.apiErrorNotFound
        case .rateLimited(let retryAfter):
            return L10n.apiErrorRateLimited(Int(retryAfter))
        case .serverError(let code, let errors):
            let allCodes = Set(errors.flatMap(\.allCodes))
            if code == 400, (allCodes.contains(6003) || allCodes.contains(6111)) {
                let guidance = String(
                    localized: "api.error.invalidAuthHeader",
                    defaultValue: "API Token 格式被 Cloudflare 拒绝（400）：请确认粘贴的是 Cloudflare API Token（不是 37 位 Global API Key 或 Origin CA Key，且不包含多余空格、引号或命令前缀）。"
                )
                if let detail = errors.first?.detailedMessage, !detail.isEmpty {
                    return "\(guidance)\n\(detail)"
                }
                return guidance
            }
            if let detail = errors.first?.detailedMessage, !detail.isEmpty {
                return detail
            }
            return L10n.apiErrorServer(code)
        case .invalidResponse:
            return L10n.apiErrorInvalidResponse
        case .decodingFailed(let detail):
            return L10n.apiErrorDecodingFailed(detail)
        case .networkError(let detail):
            return L10n.apiErrorNetwork(detail)
        case .invalidURL:
            return L10n.apiErrorInvalidURL
        case .noToken:
            return L10n.apiErrorNoToken
        case .missingConfiguration(let key):
            return L10n.apiErrorMissingConfiguration(key)
        }
    }
}

// MARK: - API Error Detail (Cloudflare response)

nonisolated struct APIErrorDetail: Decodable, Sendable, Hashable {
    let code: Int
    let message: String
    let errorChain: [APIErrorDetail]?

    enum CodingKeys: String, CodingKey {
        case code
        case message
        case errorChain = "error_chain"
    }

    init(code: Int, message: String, errorChain: [APIErrorDetail]? = nil) {
        self.code = code
        self.message = message
        self.errorChain = errorChain
    }

    var detailedMessage: String {
        let chainMessages = (errorChain ?? [])
            .map(\.detailedMessage)
            .filter { !$0.isEmpty }
        if chainMessages.isEmpty {
            return message
        }
        return "\(message) (\(chainMessages.joined(separator: "; ")))"
    }

    var allCodes: [Int] {
        [code] + (errorChain ?? []).flatMap(\.allCodes)
    }
}

extension Error {
    var isCancellation: Bool {
        if self is CancellationError {
            return true
        }

        let nsError = self as NSError
        return nsError.domain == NSURLErrorDomain && nsError.code == URLError.cancelled.rawValue
    }
}
