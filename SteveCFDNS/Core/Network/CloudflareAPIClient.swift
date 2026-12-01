import Foundation

// MARK: - Cloudflare API Client

actor CloudflareAPIClient {

    // MARK: - Properties

    private let session: URLSession
    private let baseURL = URL(string: "https://api.cloudflare.com/client/v4/")!
    private let rateLimiter: RateLimiter
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private var token: String?
    private var tokenProvider: @Sendable () -> String? = { TokenProvider.currentToken() }
    private var cachedProviderToken: (accountId: String?, token: String?)?

    private var resolvedToken: String? {
        if let token { return token }

        let accountId = TokenProvider.currentAccountId()
        if let cachedProviderToken, cachedProviderToken.accountId == accountId {
            return cachedProviderToken.token
        }

        let resolved = tokenProvider()
        cachedProviderToken = (accountId, resolved)
        return resolved
    }

    // MARK: - Init

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        config.httpAdditionalHeaders = [
            "Content-Type": "application/json",
            "Accept": "application/json",
        ]
        self.session = URLSession(configuration: config)
        self.rateLimiter = RateLimiter.shared
        self.decoder = Self.makeDecoder()
        self.encoder = JSONEncoder()
    }

    init(session: URLSession, rateLimiter: RateLimiter = .shared) {
        self.session = session
        self.rateLimiter = rateLimiter
        self.decoder = Self.makeDecoder()
        self.encoder = JSONEncoder()
    }

    private static let iso8601WithFractionalSeconds = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let iso8601 = Date.ISO8601FormatStyle()

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)

            if let date = try? Date(dateString, strategy: iso8601WithFractionalSeconds) {
                return date
            }
            if let date = try? Date(dateString, strategy: iso8601) {
                return date
            }

            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode date: \(dateString)"
            )
        }
        return decoder
    }

    // MARK: - Token Management

    func setToken(_ token: String?) {
        self.token = token
        cachedProviderToken = nil
    }

    // MARK: - Generic Request

    func request<T: Decodable & Sendable>(
        _ endpoint: APIEndpoint
    ) async throws -> APIResponse<T> {
        let urlRequest = try buildRequest(endpoint)
        let (data, httpResponse) = try await performValidatedRequest(urlRequest)

        await logTokenDetailsPayloadIfNeeded(endpoint: endpoint, data: data)

        do {
            let payload = try decoder.decode(APIResponse<T>.self, from: data)
            guard payload.success else {
                throw APIError.serverError(statusCode: httpResponse.statusCode, errors: payload.errors)
            }
            return payload
        } catch let error as DecodingError {
            Task { await AppLogger.shared.error("network", "decode failed", details: error.localizedDescription) }
            throw APIError.decodingFailed(error.localizedDescription)
        }
    }


    /// Probe an endpoint: only checks HTTP status code, does NOT decode body.
    /// Use for permission checks where we only care about 2xx vs 403 vs 401.
    func requestProbe(_ endpoint: APIEndpoint) async throws {
        let urlRequest = try buildRequest(endpoint)
        let (data, httpResponse) = try await performValidatedRequest(urlRequest)
        try validateProbeEnvelope(data, response: httpResponse)
    }

    /// For endpoints that return optional result (e.g. DELETE)
    func requestOptional<T: Decodable & Sendable>(
        _ endpoint: APIEndpoint
    ) async throws -> APIResponseOptional<T> {
        let urlRequest = try buildRequest(endpoint)
        let (data, httpResponse) = try await performValidatedRequest(urlRequest)

        if data.isEmpty {
            return APIResponseOptional(success: true, errors: [], messages: [], result: nil, resultInfo: nil)
        }

        if let payload = String(data: data, encoding: .utf8) {
            let trimmedPayload = payload.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if trimmedPayload.isEmpty || trimmedPayload == "null" {
                return APIResponseOptional(success: true, errors: [], messages: [], result: nil, resultInfo: nil)
            }
        }

        do {
            let payload = try decoder.decode(APIResponseOptional<T>.self, from: data)
            guard payload.success else {
                throw APIError.serverError(statusCode: httpResponse.statusCode, errors: payload.errors)
            }
            return payload
        } catch let error as DecodingError {
            let payloadPreview = String(data: data.prefix(200), encoding: .utf8) ?? "<non-utf8 payload>"
            Task {
                await AppLogger.shared.error(
                    "network",
                    "decode optional failed",
                    details: "\(error.localizedDescription) | payload: \(payloadPreview)"
                )
            }
            throw APIError.decodingFailed(error.localizedDescription)
        }
    }

    func requestRaw(_ endpoint: APIEndpoint) async throws -> Data {
        let urlRequest = try buildRequest(endpoint)
        let (data, _) = try await performValidatedRequest(urlRequest)
        return data
    }

    func uploadMultipart(endpoint: APIEndpoint, fileData: Data, fileName: String) async throws -> Data {
        guard let token = resolvedToken else { throw APIError.noToken }

        let boundary = "Boundary-\(UUID().uuidString)"
        var components = URLComponents(
            url: baseURL.appendingPathComponent(endpoint.path),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = endpoint.queryItems

        guard let url = components?.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.POST.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        let safeFileName = fileName
            .replacingOccurrences(of: "\\", with: "%5C")
            .replacingOccurrences(of: "\"", with: "%22")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "\n", with: "")
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(safeFileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, _) = try await performValidatedRequest(request)
        return data
    }

    func requestGraphQLRaw(query: String, variables: [String: String]) async throws -> Data {
        guard let token = resolvedToken else {
            throw APIError.noToken
        }

        let url = baseURL.appendingPathComponent("graphql")
        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.POST.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try encoder.encode(GraphQLRequestBody(query: query, variables: variables))

        let (data, _) = try await performValidatedRequest(request)
        return data
    }

    // MARK: - Private

    private func buildRequest(_ endpoint: APIEndpoint) throws -> URLRequest {
        guard let token = resolvedToken else {
            throw APIError.noToken
        }

        var components = URLComponents(
            url: baseURL.appendingPathComponent(endpoint.path),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = endpoint.queryItems

        guard let url = components?.url else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body = endpoint.body {
            request.httpBody = try encoder.encode(AnyEncodable(body))
        }

        return request
    }

    private func performValidatedRequest(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        var attempt = 0

        while true {
            try await rateLimiter.waitIfNeeded()

            let (data, response) = try await performRequest(request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            await rateLimiter.update(from: httpResponse)

            do {
                try validateStatusCode(httpResponse, data: data)
                return (data, httpResponse)
            } catch let error as APIError {
                if case .rateLimited(let retryAfter) = error, attempt < 2 {
                    attempt += 1
                    let delay = min(max(retryAfter, 1), 30)
                    try await Task.sleep(for: .seconds(delay))
                    continue
                }
                throw error
            }
        }
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            Task { await AppLogger.shared.error("network", "request failed", details: urlError.localizedDescription) }
            throw APIError.networkError(urlError.localizedDescription)
        } catch {
            Task { await AppLogger.shared.error("network", "request failed", details: error.localizedDescription) }
            throw APIError.networkError(error.localizedDescription)
        }
    }

    private func validateStatusCode(_ response: HTTPURLResponse, data: Data) throws {
        switch response.statusCode {
        case 200...299:
            return
        case 401:
            throw APIError.unauthorized
        case 403:
            let errorResponse = try? decoder.decode(
                APIErrorEnvelope.self, from: data
            )
            throw APIError.forbidden(errors: errorResponse?.errors ?? [])
        case 404:
            throw APIError.notFound
        case 429:
            let retryAfter = response.value(forHTTPHeaderField: "retry-after")
                .flatMap(TimeInterval.init) ?? 60
            throw APIError.rateLimited(retryAfter: retryAfter)
        default:
            let errorResponse = try? decoder.decode(
                APIErrorEnvelope.self, from: data
            )
            let errors = errorResponse?.errors ?? []
            Task {
                let detail = errors.first?.detailedMessage
                    ?? String(data: data.prefix(240), encoding: .utf8)
                    ?? "unknown"
                await AppLogger.shared.error("network", "http status \(response.statusCode)", details: detail)
            }
            throw APIError.serverError(
                statusCode: response.statusCode,
                errors: errors
            )
        }
    }

    private func validateProbeEnvelope(_ data: Data, response: HTTPURLResponse) throws {
        let trimmed = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty, trimmed != "null" else { return }

        let envelope: APIResponseOptional<EmptyResult>
        do {
            envelope = try decoder.decode(APIResponseOptional<EmptyResult>.self, from: data)
        } catch {
            throw APIError.decodingFailed(error.localizedDescription)
        }
        guard envelope.success else {
            throw APIError.serverError(statusCode: response.statusCode, errors: envelope.errors)
        }
    }

    private func logTokenDetailsPayloadIfNeeded(endpoint: APIEndpoint, data: Data) async {
        #if DEBUG
        guard shouldLogTokenDetailsPayload else { return }
        guard case .getTokenDetails(let tokenId) = endpoint else { return }

        let rawPayload = String(data: data, encoding: .utf8) ?? "<non-utf8 payload>"
        await AppLogger.shared.info(
            "network.token",
            "token details raw payload",
            details: "token_id=\(tokenId) | \(rawPayload)"
        )

        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let result = object["result"] as? [String: Any],
              let policies = result["policies"] else {
            await AppLogger.shared.warning(
                "network.token",
                "token details payload parse skipped",
                details: "token_id=\(tokenId) | missing result.policies"
            )
            return
        }

        let focused: [String: Any] = [
            "token_id": tokenId,
            "policies": policies,
        ]

        if let focusedData = try? JSONSerialization.data(withJSONObject: focused, options: [.prettyPrinted, .sortedKeys]),
           let focusedString = String(data: focusedData, encoding: .utf8) {
            await AppLogger.shared.info(
                "network.token",
                "token details focused payload",
                details: focusedString
            )
        }
        #endif
    }

    private var shouldLogTokenDetailsPayload: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
            && NSClassFromString("XCTestCase") == nil
        #else
        false
        #endif
    }
}

// MARK: - AnyEncodable (type-erased Encodable wrapper)

private nonisolated struct AnyEncodable: Encodable, Sendable {
    private let _encode: @Sendable (Encoder) throws -> Void

    init(_ value: any Encodable & Sendable) {
        _encode = { encoder in
            try value.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}

private nonisolated struct APIErrorEnvelope: Decodable, Sendable {
    let errors: [APIErrorDetail]?
}

private nonisolated struct GraphQLRequestBody: Encodable, Sendable {
    let query: String
    let variables: [String: String]
}

extension CloudflareAPIClient {
    nonisolated static let shared = CloudflareAPIClient()
}
