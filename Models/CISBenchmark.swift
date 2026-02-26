import Foundation

// MARK: - Benchmark Version
enum BenchmarkVersion: String, CaseIterable, Identifiable, Codable {
    case macOS13 = "macos13"
    case macOS14 = "macos14"
    case macOS15 = "macos15"
    case macOS16 = "macos16"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .macOS13: return "macOS 13 (Ventura)"
        case .macOS14: return "macOS 14 (Sonoma)"
        case .macOS15: return "macOS 15 (Sequoia)"
        case .macOS16: return "macOS 16 (Tahoe)"
        }
    }
    
    var shortName: String {
        switch self {
        case .macOS13: return "Ventura"
        case .macOS14: return "Sonoma"
        case .macOS15: return "Sequoia"
        case .macOS16: return "Tahoe"
        }
    }
    
    var buildVersion: Int {
        switch self {
        case .macOS13: return 13
        case .macOS14: return 14
        case .macOS15: return 15
        case .macOS16: return 16
        }
    }
}

// MARK: - CIS Level
enum CISLevel: String, CaseIterable, Identifiable, Codable {
    case level1 = "L1"
    case level2 = "L2"
    case both = "both"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .level1: return "Level 1"
        case .level2: return "Level 2"
        case .both: return "Both"
        }
    }
}

// MARK: - CIS Category
enum CISCategory: String, CaseIterable, Identifiable, Codable {
    case installUpdates = "1 - Install Updates, Patches and Additional Security Software"
    case systemPreferences = "2 - System Preferences"
    case logging = "3 - Logging and Auditing"
    case networkConfigurations = "4 - Network Configurations"
    case systemAccess = "5 - System Access, Authentication and Authorization"
    case userAccounts = "6 - User Accounts and Environment"
    case appFirewall = "2.2 - Application Firewall"
    case fileVault = "2.6 - FileVault"
    case bluetooth = "2.1 - Bluetooth"
    case dateTime = "2.3 - Date & Time"
    case screensaver = "2.10 - Screen Saver"
    case sharing = "2.4 - Sharing"
    case security = "2.5 - Security & Privacy"
    case loginWindow = "5.1 - Login Window"
    case passwordPolicy = "5.2 - Password Policy"
    case safari = "6.3 - Safari"
    
    var id: String { rawValue }
    
    var shortName: String {
        switch self {
        case .installUpdates: return "Updates & Patches"
        case .systemPreferences: return "System Preferences"
        case .logging: return "Logging & Auditing"
        case .networkConfigurations: return "Network"
        case .systemAccess: return "System Access"
        case .userAccounts: return "User Accounts"
        case .appFirewall: return "Firewall"
        case .fileVault: return "FileVault"
        case .bluetooth: return "Bluetooth"
        case .dateTime: return "Date & Time"
        case .screensaver: return "Screen Saver"
        case .sharing: return "Sharing"
        case .security: return "Security & Privacy"
        case .loginWindow: return "Login Window"
        case .passwordPolicy: return "Password Policy"
        case .safari: return "Safari"
        }
    }
    
    var icon: String {
        switch self {
        case .installUpdates: return "arrow.down.circle"
        case .systemPreferences: return "gearshape"
        case .logging: return "doc.text.magnifyingglass"
        case .networkConfigurations: return "network"
        case .systemAccess: return "lock.shield"
        case .userAccounts: return "person.2"
        case .appFirewall: return "flame"
        case .fileVault: return "lock.doc"
        case .bluetooth: return "wave.3.right"
        case .dateTime: return "clock"
        case .screensaver: return "display"
        case .sharing: return "square.and.arrow.up"
        case .security: return "shield.checkered"
        case .loginWindow: return "rectangle.and.pencil.and.ellipsis"
        case .passwordPolicy: return "key"
        case .safari: return "safari"
        }
    }
}

// MARK: - CIS Check Definition
struct CISCheck: Identifiable, Codable, Hashable {
    let id: String                      // e.g., "1.1", "2.1.1"
    let title: String                   // Human-readable title
    let description: String             // Full description of the check
    let level: CISLevel                 // L1 or L2
    let category: CISCategory
    let supportedVersions: [BenchmarkVersion]
    let checkCommand: String            // Shell command to check compliance
    let expectedValue: String           // Expected output for compliance
    let comparisonType: ComparisonType  // How to compare
    let remediationCommand: String?     // Shell command to remediate (optional)
    let remediationProfile: ProfilePayload? // Configuration profile payload
    let impact: String?                 // Impact description
    let rationale: String?              // Why this matters
    let defaultValue: String?           // Default macOS value
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: CISCheck, rhs: CISCheck) -> Bool {
        lhs.id == rhs.id
    }
}

enum ComparisonType: String, Codable {
    case equals             // Exact match
    case contains           // Output contains expected
    case notContains        // Output does not contain expected
    case greaterThanOrEqual // Numeric comparison >=
    case lessThanOrEqual    // Numeric comparison <=
    case regex              // Regex match
    case boolTrue           // Truthy check
    case boolFalse          // Falsy check
    case exists             // File/setting exists
    case notExists          // File/setting does not exist
}

// MARK: - Check Result
struct CISCheckResult: Identifiable, Hashable {
    let id: String
    let check: CISCheck
    let status: ComplianceStatus
    let actualValue: String
    let timestamp: Date
    let details: String?
    
    var canRemediate: Bool {
        check.remediationProfile != nil || check.remediationCommand != nil
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: CISCheckResult, rhs: CISCheckResult) -> Bool {
        lhs.id == rhs.id
    }
}

enum ComplianceStatus: String, CaseIterable {
    case pass = "Pass"
    case fail = "Fail"
    case unknown = "Unknown"
    case notApplicable = "N/A"
    case error = "Error"
    
    var icon: String {
        switch self {
        case .pass: return "checkmark.circle.fill"
        case .fail: return "xmark.circle.fill"
        case .unknown: return "questionmark.circle.fill"
        case .notApplicable: return "minus.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }
    
    var color: String {
        switch self {
        case .pass: return "green"
        case .fail: return "red"
        case .unknown: return "orange"
        case .notApplicable: return "gray"
        case .error: return "yellow"
        }
    }
}
