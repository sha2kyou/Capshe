import XCTest
@testable import Capshe

final class UpdateCheckerTests: XCTestCase {
    func testReleaseAndFeedbackLinksUseTheCapsheRepository() {
        let home = "https://github.com/sha2kyou/capcap"
        XCTAssertEqual(ProjectLinks.home.absoluteString, home)
        XCTAssertEqual(ProjectLinks.latestReleaseAPI.absoluteString,
                       "https://api.github.com/repos/sha2kyou/capcap/releases/latest")
        XCTAssertEqual(ProjectLinks.bugReport.absoluteString, home + "/issues/new?template=bug_report.yml")
        XCTAssertEqual(ProjectLinks.featureRequest.absoluteString, home + "/issues/new?template=feature_request.yml")
    }

    func testUpdateAssetsMustMatchTheRepositoryTagAndFilename() {
        for tag in ["v1.7.32", "release-v1.7.32"] {
            for name in ["Capshe-1.7.32-macos.zip", "Capshe-1.7.32-macos.zip.sha256"] {
                let url = "https://github.com/sha2kyou/capcap/releases/download/\(tag)/\(name)"
                let asset = ["name": name, "browser_download_url": url]
                let other = ["name": name, "browser_download_url": url.replacingOccurrences(
                    of: "sha2kyou/", with: "another-owner/")]
                XCTAssertEqual(UpdateChecker.assetURL(in: [other, asset], tag: tag, name: name)?.absoluteString, url)
                XCTAssertNil(UpdateChecker.assetURL(in: [other], tag: tag, name: name))
                XCTAssertNil(UpdateChecker.assetURL(in: [asset], tag: "v1.7.33", name: name))
                XCTAssertNil(UpdateChecker.assetURL(in: [asset], tag: tag, name: "other.zip"))
            }
        }
    }

    func testManualDebugCheckOffersLatestReleaseRegardlessOfVersionNumber() {
        for latest in ["1.7.15", "1.7.16", "1.7.17"] {
            XCTAssertTrue(UpdateChecker.shouldOfferRelease(
                latestVersion: latest,
                currentVersion: "1.7.16",
                manual: true,
                isDebugBuild: true
            ))
        }
    }

    func testAutomaticDebugCheckAndReleaseBuildStillCompareVersions() {
        for manual in [false, true] {
            for isDebugBuild in [false, true] where !(manual && isDebugBuild) {
                XCTAssertFalse(UpdateChecker.shouldOfferRelease(
                    latestVersion: "1.7.16",
                    currentVersion: "1.7.16",
                    manual: manual,
                    isDebugBuild: isDebugBuild
                ))
                XCTAssertTrue(UpdateChecker.shouldOfferRelease(
                    latestVersion: "1.7.17",
                    currentVersion: "1.7.16",
                    manual: manual,
                    isDebugBuild: isDebugBuild
                ))
            }
        }
    }
}
