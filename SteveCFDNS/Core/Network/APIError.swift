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

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "API Token 无效或已过期，请重新登录"
        case .forbidden(let errors):
            if let first = errors.first?.message, !first.isEmpty {
                return "访问被拒绝: \(first)"
            }
            return "权限不足，请检查 API Token 的权限设置"
        case .notFound:
            return "请求的资源不存在"
        case .rateLimited(let retryAfter):
            return "请求过于频繁，请在 \(Int(retryAfter)) 秒后重试"
        case .serverError(let code, let errors):
            return errors.first?.message ?? "服务器错误 (\(code))"
        case .invalidResponse:
            return "服务器返回了无效的响应"
        case .decodingFailed(let detail):
            return "数据解析失败: \(detail)"
        case .networkError(let detail):
            return "网络连接失败: \(detail)"
        case .invalidURL:
            return "无效的请求 URL"
        case .noToken:
            return "未设置 API Token，请先登录"
        }
    }
}

// MARK: - API Error Detail (Cloudflare response)

nonisolated struct APIErrorDetail: Decodable, Sendable, Hashable {
    let code: Int
    let message: String
}
