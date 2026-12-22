import Foundation

enum ProjectLinks {
    static let repository = "sha2kyou/Capshe"
    static let displayAddress = "github.com/\(repository)"
    static let home = URL(string: "https://\(displayAddress)")!
    static let featureRequest = URL(string: "https://\(displayAddress)/issues/new?template=feature_request.yml")!
    static let bugReport = URL(string: "https://\(displayAddress)/issues/new?template=bug_report.yml")!
    static let releases = home.appendingPathComponent("releases")
}
