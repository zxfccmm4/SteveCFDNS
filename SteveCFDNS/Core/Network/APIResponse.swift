import Foundation

// MARK: - Standard Cloudflare API Response Envelope

nonisolated struct APIResponse<T: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let errors: [APIErrorDetail]
    let messages: [APIMessage]
    let result: T
    let resultInfo: ResultInfo?

    enum CodingKeys: String, CodingKey {
        case success, errors, messages, result
        case resultInfo = "result_info"
    }
}

// MARK: - Optional Result Variant (for delete operations that return null result)

nonisolated struct APIResponseOptional<T: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let errors: [APIErrorDetail]
    let messages: [APIMessage]
    let result: T?
    let resultInfo: ResultInfo?

    enum CodingKeys: String, CodingKey {
        case success, errors, messages, result
        case resultInfo = "result_info"
    }
}

// MARK: - Message

nonisolated struct APIMessage: Decodable, Sendable {
    let code: Int
    let message: String
    let type: String?
}

// MARK: - Pagination Info

nonisolated struct ResultInfo: Decodable, Sendable {
    let page: Int
    let perPage: Int
    let count: Int
    let totalCount: Int
    let totalPages: Int

    enum CodingKeys: String, CodingKey {
        case page
        case perPage = "per_page"
        case count
        case totalCount = "total_count"
        case totalPages = "total_pages"
    }
}

// MARK: - Empty Result (for delete responses)

nonisolated struct EmptyResult: Decodable, Sendable {}

// MARK: - Token Verify Result

nonisolated struct TokenVerifyResult: Decodable, Sendable {
    let id: String
    let status: String
}
