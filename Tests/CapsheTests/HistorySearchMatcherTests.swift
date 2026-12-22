import Foundation
import XCTest
@testable import Capshe

final class HistorySearchMatcherTests: XCTestCase {
    private var directoryURL: URL!

    override func setUpWithError() throws {
        directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let directoryURL {
            try? FileManager.default.removeItem(at: directoryURL)
        }
    }

    func testAllScopeMatchesTextButNeverMedia() throws {
        let text = try textEntry("Release Café")
        let image = HistoryEntry(
            fileURL: directoryURL.appendingPathComponent("image.png"),
            createdAt: Date(),
            kind: .image,
            cloudURL: nil
        )

        XCTAssertTrue(HistorySearchMatcher.matches(text, query: "cafe", scope: .textAndFiles))
        XCTAssertFalse(HistorySearchMatcher.matches(image, query: "image", scope: .textAndFiles))
    }

    func testEmptyQueryOnlyReportsEntriesSupportedByScope() throws {
        XCTAssertTrue(
            HistorySearchMatcher.matches(try textEntry("Anything"), query: "  ", scope: .text)
        )
        XCTAssertFalse(
            HistorySearchMatcher.matches(try textEntry("Other"), query: "", scope: .files)
        )
    }

    private func textEntry(_ value: String) throws -> HistoryEntry {
        let url = directoryURL.appendingPathComponent("\(UUID().uuidString).txt")
        try value.write(to: url, atomically: true, encoding: .utf8)
        return HistoryEntry(
            fileURL: url,
            createdAt: Date(),
            kind: .text(HistoryTextContent(fileURL: url)),
            cloudURL: nil
        )
    }
}
