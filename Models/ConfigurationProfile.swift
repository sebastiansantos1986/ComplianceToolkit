import Foundation

// MARK: - Configuration Profile
struct ConfigurationProfile: Identifiable, Codable, Hashable {
    var id = UUID()
    var displayName: String
    var identifier: String
    var organization: String
    var description: String
    var uuid: String
    var payloads: [ProfilePayload]
    var scope: ProfileScope
    var removalPolicy: RemovalPolicy
    var createdDate: Date
    var modifiedDate: Date
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: ConfigurationProfile, rhs: ConfigurationProfile) -> Bool {
        lhs.id == rhs.id
    }
    
    init(
        displayName: String = "New Configuration Profile",
        identifier: String = "com.compliancetoolkit.profile",
        organization: String = "",
        description: String = "",
        payloads: [ProfilePayload] = [],
        scope: ProfileScope = .system,
        removalPolicy: RemovalPolicy = .withAuth
    ) {
        self.id = UUID()
        self.displayName = displayName
        self.identifier = identifier
        self.organization = organization
        self.description = description
        self.uuid = UUID().uuidString
        self.payloads = payloads
        self.scope = scope
        self.removalPolicy = removalPolicy
        self.createdDate = Date()
        self.modifiedDate = Date()
    }
    
    // Generate .mobileconfig XML
    func toMobileConfig() -> String {
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>PayloadContent</key>
            <array>
        
        """
        
        for payload in payloads {
            xml += payload.toPayloadXML()
        }
        
        xml += """
            </array>
            <key>PayloadDisplayName</key>
            <string>\(displayName.xmlEscaped)</string>
            <key>PayloadIdentifier</key>
            <string>\(identifier.xmlEscaped)</string>
            <key>PayloadOrganization</key>
            <string>\(organization.xmlEscaped)</string>
            <key>PayloadDescription</key>
            <string>\(description.xmlEscaped)</string>
            <key>PayloadRemovalDisallowed</key>
            <\(removalPolicy == .never ? "true" : "false")/>
            <key>PayloadScope</key>
            <string>\(scope.rawValue)</string>
            <key>PayloadType</key>
            <string>Configuration</string>
            <key>PayloadUUID</key>
            <string>\(uuid)</string>
            <key>PayloadVersion</key>
            <integer>1</integer>
        </dict>
        </plist>
        """
        
        return xml
    }
}

enum ProfileScope: String, CaseIterable, Codable {
    case system = "System"
    case user = "User"
}

enum RemovalPolicy: String, CaseIterable, Codable {
    case always = "Always"
    case withAuth = "With Authorization"
    case never = "Never"
    
    var displayName: String {
        switch self {
        case .always: return "Can always be removed"
        case .withAuth: return "Requires authorization to remove"
        case .never: return "Cannot be removed"
        }
    }
}

// MARK: - Profile Payload
struct ProfilePayload: Identifiable, Codable, Hashable {
    var id = UUID()
    var payloadType: PayloadType
    var displayName: String
    var identifier: String
    var uuid: String
    var settings: [PayloadSetting]
    
    init(
        payloadType: PayloadType,
        displayName: String = "",
        identifier: String = "",
        settings: [PayloadSetting] = []
    ) {
        self.id = UUID()
        self.payloadType = payloadType
        self.displayName = displayName.isEmpty ? payloadType.displayName : displayName
        self.identifier = identifier.isEmpty ? "com.compliancetoolkit.\(payloadType.rawValue)" : identifier
        self.uuid = UUID().uuidString
        self.settings = settings
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: ProfilePayload, rhs: ProfilePayload) -> Bool {
        lhs.id == rhs.id
    }
    
    func toPayloadXML() -> String {
        var xml = """
                <dict>
                    <key>PayloadDisplayName</key>
                    <string>\(displayName.xmlEscaped)</string>
                    <key>PayloadIdentifier</key>
                    <string>\(identifier.xmlEscaped)</string>
                    <key>PayloadType</key>
                    <string>\(payloadType.rawValue)</string>
                    <key>PayloadUUID</key>
                    <string>\(uuid)</string>
                    <key>PayloadVersion</key>
                    <integer>1</integer>
        
        """
        
        for setting in settings {
            xml += setting.toXML()
        }
        
        xml += """
                </dict>
        
        """
        
        return xml
    }
}

// MARK: - Payload Types
enum PayloadType: String, CaseIterable, Codable, Identifiable {
    // Security & Privacy
    case restrictions = "com.apple.applicationaccess"
    case security = "com.apple.security"
    case firewall = "com.apple.security.firewall"
    case fileVault = "com.apple.MCX.FileVault2"
    case gatekeeper = "com.apple.systempolicy.control"
    case screenSaver = "com.apple.screensaver"
    case loginWindow = "com.apple.loginwindow"
    case passcode = "com.apple.mobiledevice.passwordpolicy"
    case softwareUpdate = "com.apple.SoftwareUpdate"
    case systemPolicy = "com.apple.systempolicy.managed"
    
    // Privacy (TCC/PPPC)
    case privacy = "com.apple.TCC.configuration-profile-policy"
    
    // Networking
    case wifi = "com.apple.wifi.managed"
    case vpn = "com.apple.vpn.managed"
    case dnsProxy = "com.apple.dnsProxy.managed"
    case contentFilter = "com.apple.webcontent-filter"
    
    // Sharing
    case sharing = "com.apple.MCX"
    case airDrop = "com.apple.NetworkBrowser"
    case bluetooth = "com.apple.Bluetooth"
    
    // Notifications
    case notifications = "com.apple.notificationsettings"
    
    // Background Items
    case backgroundItems = "com.apple.servicemanagement"
    case systemExtensions = "com.apple.system-extension-policy"
    
    // Certificates
    case certificate = "com.apple.security.pem"
    
    // Custom
    case custom = "custom"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .restrictions: return "Restrictions"
        case .security: return "Security"
        case .firewall: return "Firewall"
        case .fileVault: return "FileVault"
        case .gatekeeper: return "Gatekeeper"
        case .screenSaver: return "Screen Saver"
        case .loginWindow: return "Login Window"
        case .passcode: return "Passcode Policy"
        case .softwareUpdate: return "Software Update"
        case .systemPolicy: return "System Policy"
        case .privacy: return "Privacy Preferences (TCC)"
        case .wifi: return "Wi-Fi"
        case .vpn: return "VPN"
        case .dnsProxy: return "DNS Proxy"
        case .contentFilter: return "Content Filter"
        case .sharing: return "Sharing"
        case .airDrop: return "AirDrop"
        case .bluetooth: return "Bluetooth"
        case .notifications: return "Notifications"
        case .backgroundItems: return "Background Items"
        case .systemExtensions: return "System Extensions"
        case .certificate: return "Certificate"
        case .custom: return "Custom Payload"
        }
    }
    
    var icon: String {
        switch self {
        case .restrictions: return "hand.raised"
        case .security: return "shield"
        case .firewall: return "flame"
        case .fileVault: return "lock.doc"
        case .gatekeeper: return "checkmark.shield"
        case .screenSaver: return "display"
        case .loginWindow: return "rectangle.and.pencil.and.ellipsis"
        case .passcode: return "key"
        case .softwareUpdate: return "arrow.triangle.2.circlepath"
        case .systemPolicy: return "building.columns"
        case .privacy: return "hand.raised.circle"
        case .wifi: return "wifi"
        case .vpn: return "network.badge.shield.half.filled"
        case .dnsProxy: return "globe"
        case .contentFilter: return "line.3.horizontal.decrease"
        case .sharing: return "square.and.arrow.up"
        case .airDrop: return "antenna.radiowaves.left.and.right"
        case .bluetooth: return "wave.3.right"
        case .notifications: return "bell"
        case .backgroundItems: return "gearshape.2"
        case .systemExtensions: return "puzzlepiece.extension"
        case .certificate: return "lock.rectangle"
        case .custom: return "wrench"
        }
    }
    
    var category: String {
        switch self {
        case .restrictions, .security, .firewall, .fileVault, .gatekeeper, .screenSaver,
             .loginWindow, .passcode, .softwareUpdate, .systemPolicy:
            return "Security & Privacy"
        case .privacy:
            return "Privacy (TCC/PPPC)"
        case .wifi, .vpn, .dnsProxy, .contentFilter:
            return "Networking"
        case .sharing, .airDrop, .bluetooth:
            return "Sharing"
        case .notifications:
            return "Notifications"
        case .backgroundItems, .systemExtensions:
            return "Background & Extensions"
        case .certificate:
            return "Certificates"
        case .custom:
            return "Custom"
        }
    }
}

// MARK: - Payload Setting
struct PayloadSetting: Identifiable, Codable, Hashable {
    var id = UUID()
    var key: String
    var displayName: String
    var value: SettingValue
    var description: String
    var required: Bool
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: PayloadSetting, rhs: PayloadSetting) -> Bool {
        lhs.id == rhs.id
    }
    
    func toXML() -> String {
        return """
                    <key>\(key.xmlEscaped)</key>
                    \(value.toXML())
        
        """
    }
}

enum SettingValue: Codable, Hashable {
    case string(String)
    case integer(Int)
    case bool(Bool)
    case float(Double)
    case data(Data)
    case array([SettingValue])
    case dictionary([String: SettingValue])
    
    func toXML() -> String {
        switch self {
        case .string(let val):
            return "<string>\(val.xmlEscaped)</string>"
        case .integer(let val):
            return "<integer>\(val)</integer>"
        case .bool(let val):
            return val ? "<true/>" : "<false/>"
        case .float(let val):
            return "<real>\(val)</real>"
        case .data(let val):
            return "<data>\(val.base64EncodedString())</data>"
        case .array(let vals):
            var xml = "<array>\n"
            for v in vals {
                xml += "            \(v.toXML())\n"
            }
            xml += "        </array>"
            return xml
        case .dictionary(let dict):
            var xml = "<dict>\n"
            for (key, val) in dict.sorted(by: { $0.key < $1.key }) {
                xml += "            <key>\(key.xmlEscaped)</key>\n"
                xml += "            \(val.toXML())\n"
            }
            xml += "        </dict>"
            return xml
        }
    }
}

// MARK: - String Extension for XML
extension String {
    var xmlEscaped: String {
        self.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "'", with: "&apos;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
