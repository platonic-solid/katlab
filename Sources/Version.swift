import Foundation

/// One place for the identity of this build. `build.sh` reads `version` out of this file
/// and writes it into the bundle's Info.plist, so the title bar, the About panel and the
/// bundle all agree.
enum AppInfo {
    static let name = "KATLab"
    static let version = "1.1.0"
    static let tagline = "independent drumKAT EZ pad host"

    static var title: String { "\(name) \(version) — independent drumKAT EZ host" }
}
