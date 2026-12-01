import Foundation

// MARK: - WHOIS Record (Cloudflare Intel)

nonisolated struct WhoisRecord: Codable, Sendable, Hashable {
    let domain: String?
    let createdDate: String?
    let expiresDate: String?
    let expirationDate: String?

    enum CodingKeys: String, CodingKey {
        case domain
        case createdDate = "created_date"
        case expiresDate = "expires_date"
        case expirationDate = "expiration_date"
    }

    var parsedCreatedAt: Date? {
        Self.parseDate(createdDate)
    }

    var parsedExpiresAt: Date? {
        Self.parseDate(expiresDate) ?? Self.parseDate(expirationDate)
    }

    private static func parseDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: trimmed) { return date }
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: trimmed) { return date }

        let plain = DateFormatter()
        plain.locale = Locale(identifier: "en_US_POSIX")
        plain.timeZone = TimeZone(secondsFromGMT: 0)
        plain.dateFormat = "yyyy-MM-dd"
        if let date = plain.date(from: trimmed) { return date }

        plain.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let date = plain.date(from: trimmed) { return date }

        return nil
    }
}
