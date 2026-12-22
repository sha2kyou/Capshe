import Foundation

/// Shared by the About pane and the updater. Local builds use the same release
/// channel as the signed app, independent of the checkout's Git remotes.
enum ProjectLinks {
    static let repository = "sha2kyou/capcap"
    static let displayAddress = "github.com/\(repository)"
    static let home = URL(string: "https://\(displayAddress)")!
    static let featureRequest = URL(string: "https://\(displayAddress)/issues/new?template=feature_request.yml")!
    static let bugReport = URL(string: "https://\(displayAddress)/issues/new?template=bug_report.yml")!
    static let releasesAPI = URL(string: "https://api.github.com/repos/\(repository)/releases")!
    static let latestReleaseAPI = releasesAPI.appendingPathComponent("latest")
    static let releases = home.appendingPathComponent("releases")
}
