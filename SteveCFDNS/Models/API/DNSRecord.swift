import Foundation

// MARK: - DNS Record

nonisolated struct DNSRecord: Decodable, Identifiable, Sendable, Hashable {
    let id: String
    let zoneId: String
    let zoneName: String
    let name: String
    let type: DNSRecordType
    let content: String
    let proxiable: Bool
    var proxied: Bool
    let ttl: Int
    let locked: Bool
    let priority: Int?
    let comment: String?
    let tags: [String]
    let createdOn: Date
    let modifiedOn: Date

    enum CodingKeys: String, CodingKey {
        case id, name, type, content, proxiable, proxied, ttl, locked
        case priority, comment, tags
        case data
        case zoneId = "zone_id"
        case zoneName = "zone_name"
        case createdOn = "created_on"
        case modifiedOn = "modified_on"
    }

    init(
        id: String,
        zoneId: String,
        zoneName: String,
        name: String,
        type: DNSRecordType,
        content: String,
        proxiable: Bool,
        proxied: Bool,
        ttl: Int,
        locked: Bool,
        priority: Int?,
        comment: String?,
        tags: [String],
        createdOn: Date,
        modifiedOn: Date
    ) {
        self.id = id
        self.zoneId = zoneId
        self.zoneName = zoneName
        self.name = name
        self.type = type
        self.content = content
        self.proxiable = proxiable
        self.proxied = proxied
        self.ttl = ttl
        self.locked = locked
        self.priority = priority
        self.comment = comment
        self.tags = tags
        self.createdOn = createdOn
        self.modifiedOn = modifiedOn
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(String.self, forKey: .id)
        zoneId = try container.decodeIfPresent(String.self, forKey: .zoneId) ?? ""
        zoneName = try container.decodeIfPresent(String.self, forKey: .zoneName) ?? ""
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        type = try container.decode(DNSRecordType.self, forKey: .type)

        if let directContent = try container.decodeIfPresent(String.self, forKey: .content) {
            content = directContent
        } else if let dataValue = try container.decodeIfPresent(String.self, forKey: .data) {
            content = dataValue
        } else {
            content = ""
        }

        proxiable = try container.decodeIfPresent(Bool.self, forKey: .proxiable) ?? false
        proxied = try container.decodeIfPresent(Bool.self, forKey: .proxied) ?? false
        ttl = try container.decodeIfPresent(Int.self, forKey: .ttl) ?? 1
        locked = try container.decodeIfPresent(Bool.self, forKey: .locked) ?? false
        priority = try container.decodeIfPresent(Int.self, forKey: .priority)
        comment = try container.decodeIfPresent(String.self, forKey: .comment)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        createdOn = try container.decodeIfPresent(Date.self, forKey: .createdOn) ?? .distantPast
        modifiedOn = try container.decodeIfPresent(Date.self, forKey: .modifiedOn) ?? .distantPast
    }

    var ttlDisplay: String {
        if ttl == 1 { return "Auto" }
        if ttl < 60 { return "\(ttl)s" }
        if ttl < 3600 { return "\(ttl / 60)m" }
        if ttl < 86400 { return "\(ttl / 3600)h" }
        return "\(ttl / 86400)d"
    }
}

// MARK: - DNS Record Type

nonisolated enum DNSRecordType: Codable, Sendable, Hashable, Identifiable {
    case A, AAAA, CNAME, MX, TXT, NS, SRV, CAA, PTR
    case HTTPS, SVCB, TLSA, DS, DNSKEY, CERT
    case NAPTR, SMIMEA, SSHFP, LOC, URI, SPF
    case unknown(String)

    var id: String { rawValue }

    var rawValue: String {
        switch self {
        case .A: return "A"
        case .AAAA: return "AAAA"
        case .CNAME: return "CNAME"
        case .MX: return "MX"
        case .TXT: return "TXT"
        case .NS: return "NS"
        case .SRV: return "SRV"
        case .CAA: return "CAA"
        case .PTR: return "PTR"
        case .HTTPS: return "HTTPS"
        case .SVCB: return "SVCB"
        case .TLSA: return "TLSA"
        case .DS: return "DS"
        case .DNSKEY: return "DNSKEY"
        case .CERT: return "CERT"
        case .NAPTR: return "NAPTR"
        case .SMIMEA: return "SMIMEA"
        case .SSHFP: return "SSHFP"
        case .LOC: return "LOC"
        case .URI: return "URI"
        case .SPF: return "SPF"
        case .unknown(let value): return value
        }
    }

    init(rawValue: String) {
        switch rawValue.uppercased() {
        case "A": self = .A
        case "AAAA": self = .AAAA
        case "CNAME": self = .CNAME
        case "MX": self = .MX
        case "TXT": self = .TXT
        case "NS": self = .NS
        case "SRV": self = .SRV
        case "CAA": self = .CAA
        case "PTR": self = .PTR
        case "HTTPS": self = .HTTPS
        case "SVCB": self = .SVCB
        case "TLSA": self = .TLSA
        case "DS": self = .DS
        case "DNSKEY": self = .DNSKEY
        case "CERT": self = .CERT
        case "NAPTR": self = .NAPTR
        case "SMIMEA": self = .SMIMEA
        case "SSHFP": self = .SSHFP
        case "LOC": self = .LOC
        case "URI": self = .URI
        case "SPF": self = .SPF
        default: self = .unknown(rawValue)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = DNSRecordType(rawValue: try container.decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var supportsProxy: Bool {
        switch self {
        case .A, .AAAA, .CNAME: true
        default: false
        }
    }

    var iconName: String {
        switch self {
        case .A, .AAAA: "network"
        case .CNAME: "arrow.triangle.branch"
        case .MX: "envelope.fill"
        case .TXT: "doc.text.fill"
        case .NS: "server.rack"
        case .SRV: "gearshape.2.fill"
        case .CAA: "lock.shield.fill"
        case .PTR: "arrow.uturn.backward"
        default: "doc.fill"
        }
    }
}

// MARK: - DNS Record Create Request

nonisolated struct DNSRecordCreate: Encodable, Sendable {
    let type: DNSRecordType
    let name: String
    let content: String
    let ttl: Int
    let proxied: Bool?
    let priority: Int?
    let comment: String?
    let tags: [String]?
}

// MARK: - DNS Record Update Request

nonisolated struct DNSRecordUpdate: Encodable, Sendable {
    let type: DNSRecordType
    let name: String
    let content: String
    let ttl: Int
    let proxied: Bool?
    let priority: Int?
    let comment: String?
    let tags: [String]?
}

// MARK: - Batch DNS Records

nonisolated struct DNSRecordBatchDelete: Encodable, Sendable {
    let id: String
}

nonisolated struct DNSRecordBatchBody: Encodable, Sendable {
    let deletes: [DNSRecordBatchDelete]
    let posts: [DNSRecordCreate]
}

nonisolated struct DNSRecordBatchResult: Decodable, Sendable {
    let deletes: [DNSRecord]
    let patches: [DNSRecord]
    let puts: [DNSRecord]
    let posts: [DNSRecord]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        deletes = try container.decodeIfPresent([DNSRecord].self, forKey: .deletes) ?? []
        patches = try container.decodeIfPresent([DNSRecord].self, forKey: .patches) ?? []
        puts = try container.decodeIfPresent([DNSRecord].self, forKey: .puts) ?? []
        posts = try container.decodeIfPresent([DNSRecord].self, forKey: .posts) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case deletes, patches, puts, posts
    }
}

