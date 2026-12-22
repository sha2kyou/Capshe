import Foundation
import XCTest
@testable import Capshe

final class ReleaseConfigurationTests: XCTestCase {
    func testReleaseAndFeedbackLinksUseTheCapsheRepository() {
        let home = "https://github.com/sha2kyou/Capshe"
        XCTAssertEqual(ProjectLinks.home.absoluteString, home)
        XCTAssertEqual(ProjectLinks.releases.absoluteString, home + "/releases")
        XCTAssertEqual(ProjectLinks.bugReport.absoluteString, home + "/issues/new?template=bug_report.yml")
        XCTAssertEqual(ProjectLinks.featureRequest.absoluteString, home + "/issues/new?template=feature_request.yml")
    }

    func testSparkleRequiresSignedUpdatesFromThisRepository() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Capshe/App/Info.plist"))
        let info = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        XCTAssertEqual(info["SUFeedURL"] as? String, ProjectLinks.releases.absoluteString + "/latest/download/appcast.xml")
        XCTAssertEqual(info["SURequireSignedFeed"] as? Bool, true)
        XCTAssertEqual(info["SUVerifyUpdateBeforeExtraction"] as? Bool, true)
        XCTAssertEqual(info["SURequireFeedBundleIdentifier"] as? Bool, true)
        XCTAssertEqual(info["SUEnableAutomaticChecks"] as? Bool, true)
        XCTAssertEqual(info["SUAutomaticallyUpdate"] as? Bool, false)
    }
}
