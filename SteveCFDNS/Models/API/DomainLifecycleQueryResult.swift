import Foundation

// MARK: - Domain Lifecycle Query Result

nonisolated struct DomainLifecycleQueryResult: Decodable, Sendable, Hashable {
    let domain: String
    let registeredAtRaw: String?
    let expiresAtRaw: String?
    private let resolvedRegisteredAt: Date?
    private let resolvedExpiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case domain
        case registeredAtRaw = "registered_at"
        case expiresAtRaw = "expires_at"
    }

    init(domain: String, registeredAt: Date?, expiresAt: Date?) {
        self.domain = domain
        self.registeredAtRaw = nil
        self.expiresAtRaw = nil
        self.resolvedRegisteredAt = registeredAt
        self.resolvedExpiresAt = expiresAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.domain = (try? container.decode(String.self, forKey: .domain)) ?? ""
        self.registeredAtRaw = try container.decodeIfPresent(String.self, forKey: .registeredAtRaw)
        self.expiresAtRaw = try container.decodeIfPresent(String.self, forKey: .expiresAtRaw)
        self.resolvedRegisteredAt = Self.parseFlexibleDate(self.registeredAtRaw)
        self.resolvedExpiresAt = Self.parseFlexibleDate(self.expiresAtRaw)
    }

    var registeredAt: Date? {
        resolvedRegisteredAt ?? Self.parseFlexibleDate(registeredAtRaw)
    }

    var expiresAt: Date? {
        resolvedExpiresAt ?? Self.parseFlexibleDate(expiresAtRaw)
    }

    static func parseFlexibleDate(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let isoFractional = ISO8601DateFormatter()
        isoFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFractional.date(from: trimmed) {
            return date
        }

        let isoStandard = ISO8601DateFormatter()
        isoStandard.formatOptions = [.withInternetDateTime]
        if let date = isoStandard.date(from: trimmed) {
            return date
        }

        let formats = [
            "yyyy-MM-dd",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy/MM/dd",
            "dd-MMM-yyyy"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }
        return nil
    }
}

// MARK: - RDAP Domain Response (RFC 9083)

nonisolated struct RDAPDomainResponse: Decodable, Sendable {
    nonisolated struct Event: Decodable, Sendable {
        let eventAction: String?
        let eventDate: String?
    }

    let ldhName: String?
    let events: [Event]?

    func toLifecycleResult(fallbackDomain: String) -> DomainLifecycleQueryResult? {
        guard let events, !events.isEmpty else { return nil }
        var registeredAt: Date?
        var expiresAt: Date?

        for event in events {
            guard let action = event.eventAction?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines),
                  let date = DomainLifecycleQueryResult.parseFlexibleDate(event.eventDate) else {
                continue
            }
            if action == "registration" || action == "registered" {
                registeredAt = date
            } else if action == "expiration" || action == "soft expiration" || action.contains("expir") {
                expiresAt = date
            }
        }

        guard registeredAt != nil || expiresAt != nil else { return nil }
        return DomainLifecycleQueryResult(
            domain: ldhName?.lowercased() ?? fallbackDomain,
            registeredAt: registeredAt,
            expiresAt: expiresAt
        )
    }
}
