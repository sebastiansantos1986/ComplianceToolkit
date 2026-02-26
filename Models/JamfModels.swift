import Foundation
import SwiftUI

// MARK: - OAuth Token
struct JamfOAuthToken: Codable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    var expiresAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
    }
    
    var isExpired: Bool {
        guard let exp = expiresAt else { return true }
        return Date() >= exp
    }
}

// MARK: - Computer Inventory Response
struct JamfComputerInventoryResponse: Codable {
    let totalCount: Int?
    let results: [JamfComputer]
}

// MARK: - Computer
struct JamfComputer: Codable, Identifiable {
    let id: String?
    let udid: String?
    let general: JamfComputerGeneral?
    let hardware: JamfComputerHardware?
    let operatingSystem: JamfComputerOS?
    let userAndLocation: JamfComputerUserLocation?
    let security: JamfComputerSecurity?
    
    var computerId: String { id ?? udid ?? UUID().uuidString }
    
    var displaySerial: String {
        general?.serialNumber ?? hardware?.serialNumber ?? ""
    }
    
    var displayName: String {
        general?.name ?? "Unknown"
    }
    
    // MARK: - Security Compliance
    var isFileVaultEnabled: Bool? {
        if let status = security?.fileVault2Status ?? operatingSystem?.fileVault2Status {
            let s = status.lowercased()
            return s.contains("encrypted") || s.contains("enabled") || s == "on" || s.contains("all partitions encrypted")
        }
        return nil
    }
    
    var isSIPEnabled: Bool? {
        guard let status = security?.sipStatus else { return nil }
        return status.lowercased().contains("enabled")
    }
    
    var isGatekeeperEnabled: Bool? {
        guard let status = security?.gatekeeperStatus else { return nil }
        return status.lowercased().contains("enabled") || status.lowercased().contains("app store and identified developers")
    }
    
    var isFirewallEnabled: Bool? {
        security?.firewallEnabled
    }
    
    var isMDMCapable: Bool? {
        general?.mdmCapable?.capable
    }
    
    var isSupervised: Bool? {
        general?.supervised
    }
    
    var complianceScore: Int {
        var total = 0
        var passed = 0
        if let fv = isFileVaultEnabled { total += 1; if fv { passed += 1 } }
        if let sip = isSIPEnabled { total += 1; if sip { passed += 1 } }
        if let gk = isGatekeeperEnabled { total += 1; if gk { passed += 1 } }
        if let fw = isFirewallEnabled { total += 1; if fw { passed += 1 } }
        guard total > 0 else { return -1 }
        return Int((Double(passed) / Double(total)) * 100)
    }
    
    var isAppleSilicon: Bool {
        guard let model = hardware?.modelIdentifier else { return false }
        return model.contains("Mac13") || model.contains("Mac14") || model.contains("Mac15") || model.contains("Mac16") || model.contains("VirtualMac")
    }
    
    var lastCheckIn: Date? {
        guard let dateStr = general?.lastContactTime ?? general?.lastEnrolledDate else { return nil }
        return JamfDateParser.parse(dateStr)
    }
    
    var lastCheckInFormatted: String {
        guard let date = lastCheckIn else { return "Never" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    var lastCheckInYear: Int? {
        guard let date = lastCheckIn else { return nil }
        return Calendar.current.component(.year, from: date)
    }
    
    var daysSinceCheckIn: Int? {
        guard let date = lastCheckIn else { return nil }
        return Calendar.current.dateComponents([.day], from: date, to: Date()).day
    }
    
    var checkInStatus: CheckInStatus {
        guard let days = daysSinceCheckIn else { return .unknown }
        if days <= 1 { return .active }
        if days <= 7 { return .recent }
        if days <= 30 { return .stale }
        return .inactive
    }
    
    enum CheckInStatus: String, Hashable, CaseIterable {
        case active = "Active"
        case recent = "Recent"
        case stale = "Stale"
        case inactive = "Inactive"
        case unknown = "Unknown"
        
        var color: String {
            switch self {
            case .active: return "green"
            case .recent: return "blue"
            case .stale: return "orange"
            case .inactive: return "red"
            case .unknown: return "gray"
            }
        }
        
        var icon: String {
            switch self {
            case .active: return "circle.fill"
            case .recent: return "circle.fill"
            case .stale: return "exclamationmark.circle.fill"
            case .inactive: return "xmark.circle.fill"
            case .unknown: return "questionmark.circle.fill"
            }
        }
    }
}

// MARK: - General
struct JamfComputerGeneral: Codable {
    let name: String?
    let lastContactTime: String?
    let lastEnrolledDate: String?
    let lastIpAddress: String?
    let serialNumber: String?
    let jamfBinaryVersion: String?
    let mdmCapable: JamfMDMCapable?
    let managementId: String?
    let supervised: Bool?
    let platform: String?
    let barcode1: String?
    let barcode2: String?
    let assetTag: String?
    
    struct JamfMDMCapable: Codable {
        let capable: Bool?
    }
}

// MARK: - Hardware
struct JamfComputerHardware: Codable {
    let make: String?
    let model: String?
    let modelIdentifier: String?
    let serialNumber: String?
    let processorType: String?
    let processorSpeedMhz: Int?
    let totalRamMegabytes: Int?
    
    var ramGB: String {
        guard let mb = totalRamMegabytes else { return "Unknown" }
        return "\(mb / 1024) GB"
    }
}

// MARK: - Operating System
struct JamfComputerOS: Codable {
    let name: String?
    let version: String?
    let build: String?
    let activeDirectoryStatus: String?
    let fileVault2Status: String?
    
    var displayVersion: String {
        [name, version].compactMap { $0 }.joined(separator: " ")
    }
}

// MARK: - User & Location
struct JamfComputerUserLocation: Codable {
    let username: String?
    let realname: String?
    let email: String?
    let position: String?
    let department: String?
    let building: String?
    let room: String?
}

// MARK: - Security
struct JamfComputerSecurity: Codable {
    let sipStatus: String?
    let gatekeeperStatus: String?
    let xprotectVersion: String?
    let autoLoginDisabled: Bool?
    let firewallEnabled: Bool?
    let fileVault2Status: String?
    let externalBootLevel: String?
    let bootstrapTokenAllowed: Bool?
}

// MARK: - Credentials
struct JamfCredentials: Codable {
    var serverURL: String
    var clientID: String
    var clientSecret: String
    
    var isValid: Bool {
        !serverURL.isEmpty && !clientID.isEmpty && !clientSecret.isEmpty
    }
    
    var normalizedURL: String {
        var url = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !url.hasPrefix("https://") && !url.hasPrefix("http://") {
            url = "https://" + url
        }
        if url.hasSuffix("/") { url = String(url.dropLast()) }
        return url
    }
    
    static var empty: JamfCredentials {
        JamfCredentials(serverURL: "", clientID: "", clientSecret: "")
    }
}

// MARK: - Date Parser
struct JamfDateParser {
    static func parse(_ dateString: String) -> Date? {
        // Jamf uses ISO8601 with milliseconds
        let formatters: [DateFormatter] = {
            let iso = DateFormatter()
            iso.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            iso.locale = Locale(identifier: "en_US_POSIX")
            
            let isoNoMs = DateFormatter()
            isoNoMs.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            isoNoMs.locale = Locale(identifier: "en_US_POSIX")
            
            let simple = DateFormatter()
            simple.dateFormat = "yyyy-MM-dd"
            simple.locale = Locale(identifier: "en_US_POSIX")
            
            return [iso, isoNoMs, simple]
        }()
        
        for formatter in formatters {
            if let date = formatter.date(from: dateString) {
                return date
            }
        }
        
        // Try ISO8601DateFormatter
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = isoFormatter.date(from: dateString) { return date }
        isoFormatter.formatOptions = [.withInternetDateTime]
        return isoFormatter.date(from: dateString)
    }
}

// MARK: - Fleet Summary
struct FleetSummary {
    var total: Int = 0
    var active: Int = 0
    var recent: Int = 0
    var stale: Int = 0
    var inactive: Int = 0
    var unknown: Int = 0
    var availableYears: [Int] = []
    var availableOSVersions: [String] = []
    var osCounts: [String: Int] = [:]
    var modelCounts: [String: Int] = [:]
    var departmentCounts: [String: Int] = [:]
    // Security
    var fileVaultEnabled: Int = 0
    var fileVaultDisabled: Int = 0
    var sipEnabled: Int = 0
    var sipDisabled: Int = 0
    var gatekeeperEnabled: Int = 0
    var gatekeeperDisabled: Int = 0
    var firewallEnabled: Int = 0
    var firewallDisabled: Int = 0
    var supervised: Int = 0
    var mdmCapable: Int = 0
    var appleSilicon: Int = 0
    var noAssignedUser: Int = 0
}

// MARK: - Policies
struct JamfPolicyListResponse: Codable {
    let policies: [JamfPolicyListItem]?
}

struct JamfPolicyListItem: Codable, Identifiable {
    let id: Int
    let name: String
}

struct JamfPolicyDetail: Codable {
    let policy: JamfPolicyInner?
}

struct JamfPolicyInner: Codable {
    let general: JamfPolicyGeneral?
    let selfService: JamfPolicySelfService?
    
    enum CodingKeys: String, CodingKey {
        case general
        case selfService = "self_service"
    }
}

struct JamfPolicyGeneral: Codable {
    let id: Int?
    let name: String?
    let enabled: Bool?
    let trigger: String?
    let triggerCheckin: Bool?
    let triggerEnrollmentComplete: Bool?
    let triggerStartup: Bool?
    let triggerLogin: Bool?
    let triggerLogout: Bool?
    let triggerNetworkStateChanged: Bool?
    let triggerOther: String?
    let frequency: String?
    let category: JamfPolicyCategory?
    
    enum CodingKeys: String, CodingKey {
        case id, name, enabled, trigger, frequency, category
        case triggerCheckin = "trigger_checkin"
        case triggerEnrollmentComplete = "trigger_enrollment_complete"
        case triggerStartup = "trigger_startup"
        case triggerLogin = "trigger_login"
        case triggerLogout = "trigger_logout"
        case triggerNetworkStateChanged = "trigger_network_state_changed"
        case triggerOther = "trigger_other"
    }
}

struct JamfPolicyCategory: Codable {
    let id: Int?
    let name: String?
}

struct JamfPolicySelfService: Codable {
    let useForSelfService: Bool?
    let selfServiceDisplayName: String?
    let selfServiceDescription: String?
    
    enum CodingKeys: String, CodingKey {
        case useForSelfService = "use_for_self_service"
        case selfServiceDisplayName = "self_service_display_name"
        case selfServiceDescription = "self_service_description"
    }
}

// Simplified policy for our UI
struct JamfPolicy: Identifiable {
    let id: Int
    let name: String
    var enabled: Bool = true
    var category: String = ""
    var isSelfService: Bool = false
    var customTrigger: String = ""
    var frequency: String = ""
    
    var selfServiceURL: String {
        "jamfselfservice://content?entity=policy&id=\(id)&action=execute"
    }
}

// MARK: - MDM Command History
struct JamfMDMCommand: Identifiable {
    let id: String
    let commandType: String
    let status: CommandStatus
    let dateSent: Date?
    let dateCompleted: Date?
    let clientName: String
    
    enum CommandStatus: String {
        case pending = "Pending"
        case acknowledged = "Acknowledged"
        case notNow = "NotNow"
        case error = "Error"
        case failed = "Failed"
        case unknown = "Unknown"
        
        var color: Color {
            switch self {
            case .pending: return .orange
            case .acknowledged: return .green
            case .notNow: return .yellow
            case .error, .failed: return .red
            case .unknown: return .gray
            }
        }
        
        var icon: String {
            switch self {
            case .pending: return "clock.fill"
            case .acknowledged: return "checkmark.circle.fill"
            case .notNow: return "pause.circle.fill"
            case .error, .failed: return "xmark.circle.fill"
            case .unknown: return "questionmark.circle.fill"
            }
        }
    }
    
    var displayType: String {
        // Make command types more readable
        let mapping: [String: String] = [
            "BlankPush": "Blank Push",
            "ProfileRenewal": "Profile Renewal",
            "DeviceLock": "Device Lock",
            "EraseDevice": "Erase Device",
            "InstallProfile": "Install Profile",
            "RemoveProfile": "Remove Profile",
            "Settings": "Settings",
            "InstallApplication": "Install App",
            "InstallEnterpriseApplication": "Install Enterprise App",
            "EnableRemoteDesktop": "Enable Remote Desktop",
            "DisableRemoteDesktop": "Disable Remote Desktop",
            "ScheduleOSUpdate": "Schedule OS Update",
        ]
        return mapping[commandType] ?? commandType
    }
    
    var dateSentFormatted: String {
        dateSent?.formatted(date: .abbreviated, time: .shortened) ?? "—"
    }
    
    var dateCompletedFormatted: String {
        dateCompleted?.formatted(date: .abbreviated, time: .shortened) ?? "—"
    }
    
    var duration: String? {
        guard let sent = dateSent, let done = dateCompleted else { return nil }
        let interval = done.timeIntervalSince(sent)
        if interval < 60 { return "\(Int(interval))s" }
        if interval < 3600 { return "\(Int(interval / 60))m" }
        return "\(Int(interval / 3600))h \(Int((interval.truncatingRemainder(dividingBy: 3600)) / 60))m"
    }
}
