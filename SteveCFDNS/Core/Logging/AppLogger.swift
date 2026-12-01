import Foundation

nonisolated enum AppLogLevel: String, Codable, CaseIterable, Sendable {
    case info
    case warning
    case error
}

nonisolated struct AppLogEntry: Codable, Sendable, Identifiable, Hashable {
    let id: UUID
    let timestamp: Date
    let level: AppLogLevel
    let category: String
    let message: String
    let details: String?
}

actor AppLogger {
    static let shared = AppLogger()

    private var entries: [AppLogEntry] = []
    private let maxEntries = 600
    private let fileURL: URL
    private var persistTask: Task<Void, Never>?
    private var isDirty = false

    private init() {
        let supportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let directory = supportURL.appendingPathComponent("SteveCFDNS", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("app-logs.json")
        entries = Self.readEntries(from: fileURL)
    }

    func log(level: AppLogLevel, category: String, message: String, details: String? = nil) {
        let entry = AppLogEntry(
            id: UUID(),
            timestamp: Date(),
            level: level,
            category: category,
            message: message,
            details: details
        )
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        isDirty = true
        schedulePersist()
    }

    func info(_ category: String, _ message: String, details: String? = nil) {
        log(level: .info, category: category, message: message, details: details)
    }

    func warning(_ category: String, _ message: String, details: String? = nil) {
        log(level: .warning, category: category, message: message, details: details)
    }

    func error(_ category: String, _ message: String, details: String? = nil) {
        log(level: .error, category: category, message: message, details: details)
    }

    func allEntries() -> [AppLogEntry] {
        entries
    }

    func clear() {
        entries.removeAll()
        isDirty = true
        persistIfNeeded()
    }

    func exportPlainTextFile() -> URL? {
        let formatter = ISO8601DateFormatter()
        let text = entries.map { entry in
            let timestamp = formatter.string(from: entry.timestamp)
            let details = (entry.details?.isEmpty == false) ? " | \(entry.details ?? "")" : ""
            return "[\(timestamp)] [\(entry.level.rawValue.uppercased())] [\(entry.category)] \(entry.message)\(details)"
        }
        .joined(separator: "\n")

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SteveCFDNS-logs-\(Int(Date().timeIntervalSince1970)).txt")
        do {
            guard let data = text.data(using: .utf8) else { return nil }
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            return nil
        }
    }

    func exportJSONFile() -> URL? {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SteveCFDNS-logs-\(Int(Date().timeIntervalSince1970)).json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(entries)
            try data.write(to: fileURL, options: .atomic)
            return fileURL
        } catch {
            return nil
        }
    }

    func latestErrorText() -> String? {
        guard let latest = entries.first(where: { $0.level == .error }) else { return nil }
        let formatter = ISO8601DateFormatter()
        let timestamp = formatter.string(from: latest.timestamp)
        let details = latest.details?.isEmpty == false ? " | \(latest.details ?? "")" : ""
        return "[\(timestamp)] [\(latest.category)] \(latest.message)\(details)"
    }

    nonisolated private static func readEntries(from fileURL: URL) -> [AppLogEntry] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([AppLogEntry].self, from: data)) ?? []
    }

    private func schedulePersist() {
        persistTask?.cancel()
        persistTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            await self?.persistIfNeeded()
        }
    }

    private func persistIfNeeded() {
        guard isDirty else { return }
        isDirty = false
        persistToDisk()
    }

    private func persistToDisk() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
