import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// Native FileDocument for exporting BIND zone files through macOS `.fileExporter` (`NSSavePanel`).
nonisolated struct BINDZoneDocument: FileDocument, Sendable {
    static let readableContentTypes: [UTType] = [.plainText]

    var content: String

    init(content: String = "") {
        self.content = content
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        content = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(content.utf8))
    }
}

/// Native FileDocument for exporting diagnostic logs as plain text or JSON.
nonisolated struct MacTextExportDocument: FileDocument, Sendable {
    static let readableContentTypes: [UTType] = [.plainText, .json]

    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(text: String) {
        self.data = Data(text.utf8)
    }

    init(configuration: ReadConfiguration) throws {
        guard let regularData = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = regularData
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
