import SwiftUI
import UniformTypeIdentifiers

/// A minimal JSON document used by `.fileExporter` to write a trip/suitcase
/// export to a user-chosen location. Read support exists only to satisfy the
/// `FileDocument` protocol; imports go through `.fileImporter` instead.
struct JSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
