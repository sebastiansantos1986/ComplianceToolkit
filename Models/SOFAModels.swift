import Foundation

// MARK: - SOFA Feed Root
struct SOFAFeed: Codable {
    let updateHash: String
    let osVersions: [SOFAOSVersion]
    let xProtectPayloads: SOFAXProtect?
    let xProtectPlistConfigData: SOFAXProtect?
    
    enum CodingKeys: String, CodingKey {
        case updateHash = "UpdateHash"
        case osVersions = "OSVersions"
        case xProtectPayloads = "XProtectPayloads"
        case xProtectPlistConfigData = "XProtectPlistConfigData"
    }
}

// MARK: - OS Version Entry
struct SOFAOSVersion: Codable, Identifiable {
    var id: String { osVersion }
    let osVersion: String
    let latest: SOFALatestRelease
    let securityReleases: [SOFASecurityRelease]
    
    enum CodingKeys: String, CodingKey {
        case osVersion = "OSVersion"
        case latest = "Latest"
        case securityReleases = "SecurityReleases"
    }
    
    var majorVersion: Int {
        let parts = osVersion.split(separator: " ")
        return Int(parts.last ?? "0") ?? 0
    }
    
    var versionName: String {
        let parts = osVersion.split(separator: " ")
        return String(parts.first ?? "Unknown")
    }
}

// MARK: - Latest Release
struct SOFALatestRelease: Codable {
    let productVersion: String
    let build: String
    let releaseDate: String
    let expirationDate: String?
    let securityInfo: String?
    let cves: [String: Bool]?
    let activelyExploitedCVEs: [String]?
    let uniqueCVEsCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case productVersion = "ProductVersion"
        case build = "Build"
        case releaseDate = "ReleaseDate"
        case expirationDate = "ExpirationDate"
        case securityInfo = "SecurityInfo"
        case cves = "CVEs"
        case activelyExploitedCVEs = "ActivelyExploitedCVEs"
        case uniqueCVEsCount = "UniqueCVEsCount"
    }
    
    var releaseDateParsed: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: releaseDate) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: releaseDate)
    }
    
    var expirationDateParsed: Date? {
        guard let exp = expirationDate else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: exp) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: exp)
    }
    
    var daysSinceRelease: Int {
        guard let released = releaseDateParsed else { return 0 }
        return Calendar.current.dateComponents([.day], from: released, to: Date()).day ?? 0
    }
    
    var daysUntilExpiration: Int? {
        guard let exp = expirationDateParsed else { return nil }
        return Calendar.current.dateComponents([.day], from: Date(), to: exp).day
    }
}

// MARK: - Security Release
struct SOFASecurityRelease: Codable, Identifiable {
    var id: String { updateName + productVersion }
    let updateName: String
    let productName: String?
    let productVersion: String
    let releaseDate: String
    let releaseType: String?
    let securityInfo: String?
    let cves: [String: Bool]?
    let activelyExploitedCVEs: [String]?
    let uniqueCVEsCount: Int?
    let daysSincePreviousRelease: Int?
    
    enum CodingKeys: String, CodingKey {
        case updateName = "UpdateName"
        case productName = "ProductName"
        case productVersion = "ProductVersion"
        case releaseDate = "ReleaseDate"
        case releaseType = "ReleaseType"
        case securityInfo = "SecurityInfo"
        case cves = "CVEs"
        case activelyExploitedCVEs = "ActivelyExploitedCVEs"
        case uniqueCVEsCount = "UniqueCVEsCount"
        case daysSincePreviousRelease = "DaysSincePreviousRelease"
    }
    
    var releaseDateParsed: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: releaseDate) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: releaseDate)
    }
}

// MARK: - XProtect
struct SOFAXProtect: Codable {
    let latestVersion: String?
    let releaseDate: String?
    
    enum CodingKeys: String, CodingKey {
        case latestVersion = "LatestVersion"
        case releaseDate = "ReleaseDate"
    }
}

// MARK: - Local System Info
struct LocalSystemInfo {
    let osVersion: String        // e.g. "26.3"
    let osBuild: String          // e.g. "25D125"
    let osName: String           // e.g. "macOS 16 Tahoe"
    let majorVersion: Int        // e.g. 26
    let hardwareModel: String    // e.g. "Mac16,1"
    let xProtectVersion: String?
    let xProtectDate: String?
    
    var isUpToDate: Bool? = nil
    var matchedOSVersion: SOFAOSVersion? = nil
    var cveExposure: CVEExposure? = nil
}

struct CVEExposure {
    let totalCVEs: Int
    let activelyExploited: [String]
    let isLatest: Bool
    let latestAvailable: String
    let daysBehind: Int
}
