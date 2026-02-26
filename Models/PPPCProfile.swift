import Foundation

// MARK: - PPPC Entry
struct PPPCEntry: Identifiable, Codable, Hashable {
    var id = UUID()
    var appInfo: AppInfo
    var services: [PPPCService]
    var createdDate: Date = Date()
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: PPPCEntry, rhs: PPPCEntry) -> Bool {
        lhs.id == rhs.id
    }
}

struct AppInfo: Codable, Hashable {
    var bundleIdentifier: String
    var displayName: String
    var path: String
    var codeRequirement: String
    var signingIdentifier: String
    var teamIdentifier: String
    var iconPath: String?
    var version: String?
    var isNotarized: Bool
}

// MARK: - PPPC Service Types
struct PPPCService: Identifiable, Codable, Hashable {
    var id = UUID()
    var serviceType: PPPCServiceType
    var authorization: PPPCAuthorization
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: PPPCService, rhs: PPPCService) -> Bool {
        lhs.id == rhs.id
    }
}

enum PPPCServiceType: String, CaseIterable, Codable, Identifiable {
    case addressBook = "AddressBook"
    case calendar = "Calendar"
    case reminders = "Reminders"
    case photos = "Photos"
    case camera = "Camera"
    case microphone = "Microphone"
    case accessibility = "Accessibility"
    case postEvent = "PostEvent"
    case systemPolicyAllFiles = "SystemPolicyAllFiles"
    case systemPolicySysAdminFiles = "SystemPolicySysAdminFiles"
    case systemPolicyDesktopFolder = "SystemPolicyDesktopFolder"
    case systemPolicyDocumentsFolder = "SystemPolicyDocumentsFolder"
    case systemPolicyDownloadsFolder = "SystemPolicyDownloadsFolder"
    case systemPolicyNetworkVolumes = "SystemPolicyNetworkVolumes"
    case systemPolicyRemovableVolumes = "SystemPolicyRemovableVolumes"
    case appleEvents = "AppleEvents"
    case mediaLibrary = "MediaLibrary"
    case fileProviderPresence = "FileProviderPresence"
    case listenEvent = "ListenEvent"
    case screenCapture = "ScreenCapture"
    case speechRecognition = "SpeechRecognition"
    case systemExtensions = "SystemExtensions"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .addressBook: return "Contacts"
        case .calendar: return "Calendar"
        case .reminders: return "Reminders"
        case .photos: return "Photos"
        case .camera: return "Camera"
        case .microphone: return "Microphone"
        case .accessibility: return "Accessibility"
        case .postEvent: return "Post Events"
        case .systemPolicyAllFiles: return "Full Disk Access"
        case .systemPolicySysAdminFiles: return "Sys Admin Files"
        case .systemPolicyDesktopFolder: return "Desktop Folder"
        case .systemPolicyDocumentsFolder: return "Documents Folder"
        case .systemPolicyDownloadsFolder: return "Downloads Folder"
        case .systemPolicyNetworkVolumes: return "Network Volumes"
        case .systemPolicyRemovableVolumes: return "Removable Volumes"
        case .appleEvents: return "Apple Events"
        case .mediaLibrary: return "Media Library"
        case .fileProviderPresence: return "File Provider"
        case .listenEvent: return "Input Monitoring"
        case .screenCapture: return "Screen Recording"
        case .speechRecognition: return "Speech Recognition"
        case .systemExtensions: return "System Extensions"
        }
    }
    
    var icon: String {
        switch self {
        case .addressBook: return "person.crop.rectangle"
        case .calendar: return "calendar"
        case .reminders: return "checklist"
        case .photos: return "photo"
        case .camera: return "camera"
        case .microphone: return "mic"
        case .accessibility: return "accessibility"
        case .postEvent: return "bell"
        case .systemPolicyAllFiles: return "internaldrive"
        case .systemPolicySysAdminFiles: return "lock.open"
        case .systemPolicyDesktopFolder: return "menubar.dock.rectangle"
        case .systemPolicyDocumentsFolder: return "doc"
        case .systemPolicyDownloadsFolder: return "arrow.down.circle"
        case .systemPolicyNetworkVolumes: return "externaldrive.connected.to.line.below"
        case .systemPolicyRemovableVolumes: return "externaldrive"
        case .appleEvents: return "applescript"
        case .mediaLibrary: return "music.note.list"
        case .fileProviderPresence: return "icloud.and.arrow.down"
        case .listenEvent: return "keyboard"
        case .screenCapture: return "rectangle.dashed.badge.record"
        case .speechRecognition: return "waveform"
        case .systemExtensions: return "puzzlepiece.extension"
        }
    }
}

enum PPPCAuthorization: String, CaseIterable, Codable {
    case allow = "Allow"
    case deny = "Deny"
    case allowStandardUserToSetSystemService = "AllowStandardUserToSetSystemService"
    
    var displayName: String {
        switch self {
        case .allow: return "Allow"
        case .deny: return "Deny"
        case .allowStandardUserToSetSystemService: return "Allow Standard User"
        }
    }
}

// MARK: - Background Item Management
struct BackgroundItemEntry: Identifiable, Codable {
    var id = UUID()
    var appInfo: AppInfo
    var itemType: BackgroundItemType
    var rule: BackgroundItemRule
}

enum BackgroundItemType: String, CaseIterable, Codable {
    case loginItem = "Login Item"
    case launchAgent = "Launch Agent"
    case launchDaemon = "Launch Daemon"
    case systemExtension = "System Extension"
}

enum BackgroundItemRule: String, CaseIterable, Codable {
    case allow = "Allow"
    case block = "Block"
    case forceAllow = "Force Allow"
}

// MARK: - PPPC Profile Generator
struct PPPCProfileGenerator {
    
    static func generateProfile(
        entries: [PPPCEntry],
        displayName: String = "PPPC Configuration",
        identifier: String = "com.compliancetoolkit.pppc",
        organization: String = ""
    ) -> ConfigurationProfile {
        var payloadSettings: [PayloadSetting] = []
        
        var servicesDict: [String: [SettingValue]] = [:]
        
        for entry in entries {
            for service in entry.services {
                let serviceEntry: SettingValue = .dictionary([
                    "Identifier": .string(entry.appInfo.bundleIdentifier),
                    "IdentifierType": .string("bundleID"),
                    "CodeRequirement": .string(entry.appInfo.codeRequirement),
                    "Allowed": .bool(service.authorization == .allow),
                    "Authorization": .string(service.authorization.rawValue)
                ])
                
                if servicesDict[service.serviceType.rawValue] != nil {
                    servicesDict[service.serviceType.rawValue]?.append(serviceEntry)
                } else {
                    servicesDict[service.serviceType.rawValue] = [serviceEntry]
                }
            }
        }
        
        for (service, entries) in servicesDict {
            payloadSettings.append(PayloadSetting(
                key: service,
                displayName: service,
                value: .array(entries),
                description: "TCC service: \(service)",
                required: true
            ))
        }
        
        let payload = ProfilePayload(
            payloadType: .privacy,
            displayName: "Privacy Preferences Policy Control",
            identifier: "\(identifier).pppc",
            settings: payloadSettings
        )
        
        return ConfigurationProfile(
            displayName: displayName,
            identifier: identifier,
            organization: organization,
            description: "PPPC configuration generated by Compliance Toolkit",
            payloads: [payload],
            scope: .system,
            removalPolicy: .withAuth
        )
    }
    
    static func generateBackgroundItemsProfile(
        items: [BackgroundItemEntry],
        displayName: String = "Background Items Management",
        identifier: String = "com.compliancetoolkit.backgrounditems",
        organization: String = ""
    ) -> ConfigurationProfile {
        var rules: [SettingValue] = []
        
        for item in items {
            rules.append(.dictionary([
                "TeamIdentifier": .string(item.appInfo.teamIdentifier),
                "BundleIdentifier": .string(item.appInfo.bundleIdentifier),
                "BundleIdentifierType": .string("teamID"),
                "CodeRequirement": .string(item.appInfo.codeRequirement),
                "RuleType": .string(item.rule.rawValue),
                "Comment": .string("\(item.appInfo.displayName) - \(item.itemType.rawValue)")
            ]))
        }
        
        let payload = ProfilePayload(
            payloadType: .backgroundItems,
            displayName: "Background Items",
            identifier: "\(identifier).bgitems",
            settings: [
                PayloadSetting(
                    key: "Rules",
                    displayName: "Background Item Rules",
                    value: .array(rules),
                    description: "Managed background item rules",
                    required: true
                )
            ]
        )
        
        return ConfigurationProfile(
            displayName: displayName,
            identifier: identifier,
            organization: organization,
            description: "Background items management generated by Compliance Toolkit",
            payloads: [payload],
            scope: .system,
            removalPolicy: .withAuth
        )
    }
}
