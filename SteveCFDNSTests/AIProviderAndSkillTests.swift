import AssistantKit
import Foundation
import Testing
@testable import SteveCFDNS

@Suite("AssistantKit Providers & Cloudflare Skills")
struct AIProviderAndSkillTests {

    @Test("Parses standard YAML frontmatter SKILL.md including CRLF and BOM")
    func parseStandardSkillMD() {
        let raw = "\u{FEFF}---\r\nname: \"DNS Audit Pro\"\r\ndescription: \"Audit DNS records\"\r\nversion: \"2.1.0\"\r\ncategory: dns\r\n---\r\n\r\n# Steps\r\n1. Run list_dns_records\r\n"
        let parsed = SkillMDParser.parse(raw)
        #expect(parsed.name == "DNS Audit Pro")
        #expect(parsed.description == "Audit DNS records")
        #expect(parsed.version == "2.1.0")
        #expect(parsed.category == "dns")
        #expect(parsed.body == "# Steps\n1. Run list_dns_records")
    }

    @MainActor
    @Test("Seeds built-in Cloudflare skills and supports custom SKILL.md import")
    func skillStoreSeedAndImport() {
        let suiteName = "test.skills.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("stevecfdns-skills-test-\(UUID().uuidString)", isDirectory: true)
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: tempDir)
        }

        let controller = CloudflareAssistantController(defaults: defaults, diskDirectoryURL: tempDir)
        let store = controller.manager.skillStore

        #expect(store.skills.count >= 8)
        #expect(store.skill(idOrName: "dns-audit-migration") != nil)
        #expect(store.skill(idOrName: "ssl-tls-hardening") != nil)

        let imported = store.importFromMarkdown("""
        ---
        name: "Custom Worker Check"
        description: "Inspect worker routes"
        category: workers
        ---
        1. Call list_workers
        """)
        #expect(store.skills.contains(where: { $0.id == imported.id }))

        store.deleteSkill(id: imported.id)
        #expect(!store.skills.contains(where: { $0.id == imported.id }))

        // Built-in skills cannot be deleted
        store.deleteSkill(id: "dns-audit-migration")
        #expect(store.skill(idOrName: "dns-audit-migration") != nil)
    }

    @MainActor
    @Test("Per-conversation target scope persists in conversation customMetadata")
    func targetScopeMetadataPersistence() {
        let suiteName = "test.scope.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("stevecfdns-scope-test-\(UUID().uuidString)", isDirectory: true)
        defer {
            defaults.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: tempDir)
        }

        let controller = CloudflareAssistantController(defaults: defaults, diskDirectoryURL: tempDir)
        #expect(controller.targetScope() == .all)

        controller.setTargetScope(.account("Main Account"))
        #expect(controller.targetScope() == .account("Main Account"))

        controller.setTargetScope(.all)
        #expect(controller.targetScope() == .all)
    }
}
