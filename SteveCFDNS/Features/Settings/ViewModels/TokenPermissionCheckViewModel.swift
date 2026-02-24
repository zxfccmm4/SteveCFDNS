import Foundation

enum PermissionCheckSnapshotStore {
    private static let deniedCapabilityIDsKey = "permissionCheck.deniedCapabilityIDs"
    private static let checkedAtKey = "permissionCheck.checkedAt"

    static func save(results: [TokenCapabilityResult], checkedAt: Date) {
        let deniedIDs = results.filter { $0.status == .denied }.map(\.id)
        UserDefaults.standard.set(deniedIDs, forKey: deniedCapabilityIDsKey)
        UserDefaults.standard.set(checkedAt.timeIntervalSince1970, forKey: checkedAtKey)
    }

    static func hasRecentDeniedCapability(id: String, maxAge: TimeInterval = 60 * 60 * 24) -> Bool {
        let timestamp = UserDefaults.standard.double(forKey: checkedAtKey)
        guard timestamp > 0 else { return false }

        let age = Date().timeIntervalSince1970 - timestamp
        guard age <= maxAge else { return false }

        let deniedIDs = UserDefaults.standard.stringArray(forKey: deniedCapabilityIDsKey) ?? []
        return deniedIDs.contains(id)
    }

    static func latestDeniedCapabilityIDs() -> [String] {
        UserDefaults.standard.stringArray(forKey: deniedCapabilityIDsKey) ?? []
    }

    static func latestCheckedAt() -> Date? {
        let timestamp = UserDefaults.standard.double(forKey: checkedAtKey)
        guard timestamp > 0 else { return nil }
        return Date(timeIntervalSince1970: timestamp)
    }
}

@Observable
final class TokenPermissionCheckViewModel {

    struct ResultGroupSection: Identifiable {
        let module: TokenCapabilityModule
        let items: [TokenCapabilityResult]
        let minimalPermissions: [CloudflarePermission]

        let unverifiedCount: Int

        var id: String { module.rawValue }
        var title: String { module.displayTitle }
    }

    private struct MachinePermissionItem: Encodable, Hashable {
        let name: String
        let humanReadable: String
        let key: String?
        let type: String
        let scope: String
        let resolution: String
        let sourceURL: String
    }

    private let repository: TokenPermissionRepository

    private(set) var results: [TokenCapabilityResult] = []
    private(set) var isChecking = false
    private(set) var lastCheckedAt: Date?
    private(set) var persistedCheckedAt: Date?
    private(set) var snapshotChangeSummary: String?
    var showCopySuccess = false

    init(apiClient: CloudflareAPIClient) {
        self.repository = TokenPermissionRepository(apiClient: apiClient)
        self.persistedCheckedAt = PermissionCheckSnapshotStore.latestCheckedAt()
    }

    init(repository: TokenPermissionRepository) {
        self.repository = repository
        self.persistedCheckedAt = PermissionCheckSnapshotStore.latestCheckedAt()
    }

    var missingResults: [TokenCapabilityResult] {
        results.filter { $0.status == .denied }
    }

    var unresolvedResults: [TokenCapabilityResult] {
        results.filter { $0.status == .denied || $0.status == .unverified }
    }

    var hasRunCheck: Bool {
        !results.isEmpty
    }

    var displayCheckedAt: Date? {
        lastCheckedAt ?? persistedCheckedAt
    }

    var groupedSections: [ResultGroupSection] {
        TokenCapabilityModule.allCases.compactMap { module in
            let items = results.filter { $0.module == module }
            guard !items.isEmpty else { return nil }

            let minimalPermissions = minimalSuggestedPermissions(
                from: items.filter { $0.status == .denied }
            )
            let unverifiedCount = items.filter { $0.status == .unverified }.count

            return ResultGroupSection(module: module, items: items, minimalPermissions: minimalPermissions, unverifiedCount: unverifiedCount)
        }
    }

    var guidanceText: String {
        let missingPermissions = minimalSuggestedPermissions(
            from: results.filter { $0.status == .denied }
        )
        let hasUnverified = results.contains { $0.status == .unverified }

        if missingPermissions.isEmpty, !hasUnverified {
            return L10n.permissionGuidanceAllGood
        }

        var sections: [String] = []
        if !missingPermissions.isEmpty {
            let lines = missingPermissions
                .map { "- \($0.humanReadable)" }
                .joined(separator: "\n")
            sections.append(L10n.permissionGuidanceNeedsUpdate(lines))
        }

        if hasUnverified {
            let unverifiedCount = results.filter { $0.status == .unverified }.count
            sections.append(L10n.permissionGuidanceNeedsVerification(unverifiedCount))
        }
        return sections.joined(separator: "\n\n")
    }

    var copyTextDualFormat: String {
        let readable = guidanceText
        let machineReadable = copyTextMachineReadable
        return "\(readable)\n\n\(machineReadable)"
    }

    var copyTextHumanReadable: String {
        guidanceText
    }

    var copyTextMachineReadable: String {
        let unresolved = unresolvedPermissionItems
        guard !unresolved.isEmpty else { return L10n.permissionGuidanceAllGood }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        if let data = try? encoder.encode(unresolved),
           let text = String(data: data, encoding: .utf8) {
            return L10n.permissionMachineTemplate(text)
        }

        return L10n.permissionMachineTemplate("[]")
    }

    private var unresolvedPermissionItems: [MachinePermissionItem] {
        var items: Set<MachinePermissionItem> = []

        for result in results {
            guard result.status == .denied || result.status == .unverified else { continue }
            let resolution = result.status == .denied ? "missing" : "unverified"

            for permission in result.requiredPermissions {
                items.insert(
                    MachinePermissionItem(
                        name: permission.displayName,
                        humanReadable: permission.humanReadable,
                        key: permission.key,
                        type: permission.type,
                        scope: permission.scope.rawValue,
                        resolution: resolution,
                        sourceURL: permission.sourceURL
                    )
                )
            }
        }

        return items.sorted { left, right in
            if left.scope != right.scope {
                return left.scope < right.scope
            }
            if left.type != right.type {
                return left.type < right.type
            }
            return left.humanReadable < right.humanReadable
        }
    }

    private func minimalSuggestedPermissions(from capabilityResults: [TokenCapabilityResult]) -> [CloudflarePermission] {
        let requirements = capabilityResults
            .map(\.requiredPermissions)
            .filter { !$0.isEmpty }

        guard !requirements.isEmpty else { return [] }

        var orderedCandidates: [CloudflarePermission] = []
        for requirement in requirements {
            for permission in requirement where !orderedCandidates.contains(permission) {
                orderedCandidates.append(permission)
            }
        }

        var uncovered = Set(requirements.indices)
        var selected: [CloudflarePermission] = []

        while !uncovered.isEmpty {
            var bestCandidate: CloudflarePermission?
            var bestCoverage: Set<Int> = []

            for candidate in orderedCandidates where !selected.contains(candidate) {
                let covered = Set(uncovered.filter { requirementIndex in
                    requirements[requirementIndex].contains { required in
                        permission(candidate, satisfies: required)
                    }
                })

                if covered.count > bestCoverage.count {
                    bestCandidate = candidate
                    bestCoverage = covered
                }
            }

            guard let bestCandidate, !bestCoverage.isEmpty else { break }
            selected.append(bestCandidate)
            uncovered.subtract(bestCoverage)
        }

        if !uncovered.isEmpty {
            for index in uncovered.sorted() {
                if let fallback = requirements[index].first, !selected.contains(fallback) {
                    selected.append(fallback)
                }
            }
        }

        return selected
    }

    private func permission(_ candidate: CloudflarePermission, satisfies required: CloudflarePermission) -> Bool {
        if candidate == required { return true }
        guard candidate.scope == required.scope else { return false }

        let sameFamily: Bool
        if let candidateKey = candidate.key, let requiredKey = required.key {
            sameFamily = candidateKey == requiredKey
        } else if candidate.key == nil && required.key == nil {
            sameFamily = permissionFamily(candidate.displayName) == permissionFamily(required.displayName)
        } else {
            sameFamily = false
        }

        guard sameFamily else { return false }

        if candidate.type == required.type { return true }

        let candidateType = normalizedPermissionType(candidate.type)
        let requiredType = normalizedPermissionType(required.type)

        if requiredType == "read" && (candidateType == "edit" || candidateType == "write") {
            return true
        }

        if (requiredType == "edit" && candidateType == "write")
            || (requiredType == "write" && candidateType == "edit") {
            return true
        }

        return false
    }

    private func permissionFamily(_ name: String) -> String {
        let normalized = name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " write", with: "")
            .replacingOccurrences(of: " edit", with: "")
            .replacingOccurrences(of: " read", with: "")
            .replacingOccurrences(of: " purge", with: "")
        return normalized
    }

    private func normalizedPermissionType(_ type: String) -> String {
        switch type.lowercased() {
        case "write": return "write"
        case "edit": return "edit"
        case "read": return "read"
        default: return type.lowercased()
        }
    }

    private func summarizeSnapshotChanges(previousDenied: [String], currentDenied: [String]) -> String? {
        let previousSet = Set(previousDenied)
        let currentSet = Set(currentDenied)
        let added = currentSet.subtracting(previousSet)
        let removed = previousSet.subtracting(currentSet)

        if added.isEmpty && removed.isEmpty {
            return L10n.permissionSnapshotNoChange
        }

        var lines: [String] = []
        if !added.isEmpty {
            lines.append(L10n.permissionSnapshotNewIssues(added.count))
        }
        if !removed.isEmpty {
            lines.append(L10n.permissionSnapshotResolvedIssues(removed.count))
        }
        return lines.joined(separator: " · ")
    }

    func runCheck() async {
        isChecking = true
        let previousDenied = PermissionCheckSnapshotStore.latestDeniedCapabilityIDs()

        results = await repository.runChecks()
        let checkedAt = Date()
        lastCheckedAt = checkedAt
        persistedCheckedAt = checkedAt
        let currentDenied = results.filter { $0.status == .denied }.map(\.id)
        snapshotChangeSummary = summarizeSnapshotChanges(previousDenied: previousDenied, currentDenied: currentDenied)
        PermissionCheckSnapshotStore.save(results: results, checkedAt: checkedAt)
        isChecking = false
    }
}
