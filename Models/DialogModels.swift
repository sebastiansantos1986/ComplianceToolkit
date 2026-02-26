import Foundation
import SwiftUI

// MARK: - Dialog Type
enum DialogType: String, CaseIterable, Identifiable, Codable {
    case alert = "Alert"
    case toast = "Toast"
    case progress = "Progress"
    case info = "Info Screen"
    case input = "Input Form"
    case list = "List Selection"
    case timer = "Timer Countdown"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .alert: return "exclamationmark.bubble.fill"
        case .toast: return "bell.badge.fill"
        case .progress: return "chart.bar.fill"
        case .info: return "info.circle.fill"
        case .input: return "pencil.and.list.clipboard"
        case .list: return "list.bullet.rectangle.fill"
        case .timer: return "timer"
        }
    }
    
    var description: String {
        switch self {
        case .alert: return "Modal alert with icon, message, and action buttons"
        case .toast: return "Slide-in banner notification that auto-dismisses"
        case .progress: return "Progress bar with status message updates"
        case .info: return "Welcome or informational screen with rich content"
        case .input: return "Form with text fields, dropdowns, and checkboxes"
        case .list: return "Selectable list of items with icons"
        case .timer: return "Countdown timer with urgency levels"
        }
    }
}

// MARK: - Dialog Position
enum DialogPosition: String, CaseIterable, Codable {
    case center = "Center"
    case topRight = "Top Right"
    case topLeft = "Top Left"
    case bottomRight = "Bottom Right"
    case bottomLeft = "Bottom Left"
    case topCenter = "Top Center"
    case bottomCenter = "Bottom Center"
}

// MARK: - Button Style
enum DialogButtonStyle: String, CaseIterable, Codable {
    case primary = "Primary"
    case secondary = "Secondary"
    case destructive = "Destructive"
    case link = "Link"
}

// MARK: - Dialog Button
struct DialogButton: Identifiable, Codable {
    var id = UUID()
    var label: String
    var style: DialogButtonStyle
    var isDefault: Bool
    var action: String  // Shell command or action name
    
    static var ok: DialogButton {
        DialogButton(label: "OK", style: .primary, isDefault: true, action: "")
    }
    
    static var cancel: DialogButton {
        DialogButton(label: "Cancel", style: .secondary, isDefault: false, action: "exit 2")
    }
}

// MARK: - Input Field
struct DialogInputField: Identifiable, Codable {
    var id = UUID()
    var label: String
    var placeholder: String
    var fieldType: FieldType
    var isRequired: Bool
    var defaultValue: String
    var options: [String]  // For dropdown
    
    enum FieldType: String, CaseIterable, Codable {
        case text = "Text"
        case secureText = "Password"
        case dropdown = "Dropdown"
        case checkbox = "Checkbox"
        case email = "Email"
        case number = "Number"
    }
}

// MARK: - List Item
struct DialogListItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var subtitle: String
    var icon: String
    var isSelected: Bool
}

// MARK: - Icon Configuration
struct DialogIcon: Codable {
    var sfSymbol: String
    var color: CodableColor
    var size: Double
    var useCustomImage: Bool
    var customImagePath: String
    
    init(sfSymbol: String = "info.circle.fill", color: CodableColor = CodableColor(.accentColor), size: Double = 48, useCustomImage: Bool = false, customImagePath: String = "") {
        self.sfSymbol = sfSymbol
        self.color = color
        self.size = size
        self.useCustomImage = useCustomImage
        self.customImagePath = customImagePath
    }
}

// MARK: - Codable Color Wrapper
struct CodableColor: Codable {
    var red: Double
    var green: Double
    var blue: Double
    var opacity: Double
    
    init(_ color: Color) {
        // Default to accent blue
        self.red = 0.25
        self.green = 0.50
        self.blue = 1.0
        self.opacity = 1.0
    }
    
    init(red: Double, green: Double, blue: Double, opacity: Double = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.opacity = opacity
    }
    
    var color: Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }
    
    static var accentBlue: CodableColor { CodableColor(red: 0.25, green: 0.50, blue: 1.0) }
    static var red: CodableColor { CodableColor(red: 0.9, green: 0.2, blue: 0.2) }
    static var green: CodableColor { CodableColor(red: 0.2, green: 0.78, blue: 0.35) }
    static var orange: CodableColor { CodableColor(red: 1.0, green: 0.58, blue: 0.0) }
    static var purple: CodableColor { CodableColor(red: 0.58, green: 0.33, blue: 0.87) }
    static var white: CodableColor { CodableColor(red: 1.0, green: 1.0, blue: 1.0) }
}

// MARK: - Dialog Configuration
struct DialogConfig: Identifiable, Codable {
    var id = UUID()
    var name: String
    var dialogType: DialogType
    
    // Content
    var title: String
    var subtitle: String
    var message: String
    var icon: DialogIcon
    
    // Buttons
    var buttons: [DialogButton]
    
    // Appearance
    var width: Double
    var height: Double
    var position: DialogPosition
    var accentColor: CodableColor
    var showDivider: Bool
    var cornerRadius: Double
    var blurBackground: Bool
    
    // Branding
    var companyName: String
    var showCompanyLogo: Bool
    var logoPath: String
    
    // Type-specific
    var progressValue: Double          // 0-100
    var progressMessage: String
    var progressIsIndeterminate: Bool
    
    var autoDismissSeconds: Double     // 0 = no auto-dismiss
    
    var inputFields: [DialogInputField]
    var listItems: [DialogListItem]
    var listAllowMultiple: Bool
    
    var timerDuration: Int             // seconds
    var timerMessage: String
    var timerUrgencyThreshold: Int     // seconds remaining when it turns red
    
    // Init with sensible defaults
    init(
        name: String = "My Dialog",
        dialogType: DialogType = .alert
    ) {
        self.name = name
        self.dialogType = dialogType
        self.title = "Dialog Title"
        self.subtitle = ""
        self.message = "This is the dialog message. You can customize it however you like."
        self.icon = DialogIcon()
        self.buttons = [.ok]
        self.width = 480
        self.height = dialogType == .toast ? 320 : 260
        self.position = dialogType == .toast ? .topRight : .center
        self.accentColor = .accentBlue
        self.showDivider = true
        self.cornerRadius = 16
        self.blurBackground = dialogType == .alert || dialogType == .input
        self.companyName = ""
        self.showCompanyLogo = false
        self.logoPath = ""
        self.progressValue = 45
        self.progressMessage = "Installing updates…"
        self.progressIsIndeterminate = false
        self.autoDismissSeconds = dialogType == .toast ? 5 : 0
        self.inputFields = []
        self.listItems = []
        self.listAllowMultiple = false
        self.timerDuration = 300
        self.timerMessage = "This action will proceed automatically when the timer expires."
        self.timerUrgencyThreshold = 60
    }
}

// MARK: - Templates
struct DialogTemplates {
    static let all: [(String, String, DialogConfig)] = [
        ("OS Update Available", "arrow.down.app.fill", osUpdateRequired),
        ("FileVault Encryption", "lock.shield.fill", fileVaultEncryption),
        ("Welcome to IT", "hand.wave.fill", welcomeToIT),
        ("App Install Progress", "arrow.down.app.fill", appInstallProgress),
        ("Password Expiry", "key.fill", passwordExpiry),
        ("Restart Required", "arrow.clockwise.circle.fill", restartRequired),
        ("Policy Agreement", "doc.text.fill", policyAgreement),
        ("Collecting Info", "person.text.rectangle.fill", collectingInfo),
        ("Success Toast", "checkmark.circle.fill", successToast),
        ("Error Alert", "xmark.octagon.fill", errorAlert),
        ("Choose Department", "building.2.fill", chooseDepartment),
        ("Maintenance Timer", "wrench.and.screwdriver.fill", maintenanceTimer),
    ]
    
    static var osUpdateRequired: DialogConfig {
        var c = DialogConfig(name: "OS Update Required", dialogType: .toast)
        c.title = "macOS Tahoe 26.3 Available"
        c.subtitle = "Recommended Update for Your Mac"
        c.message = "Hello! We have great news.\n\nmacOS Tahoe is now available for your Mac. This major update includes:\n\n• Enhanced security and privacy features\n• Improved performance and stability\n• New productivity tools and features\n• Critical security patches and updates\n\nThe installation will take approximately 30-45 minutes and your Mac will restart automatically. All your files and settings will be preserved.\n\nWould you like to install now or schedule for later?"
        c.icon = DialogIcon(sfSymbol: "arrow.down.app.fill", color: .accentBlue, size: 28)
        c.buttons = [
            DialogButton(label: "Later", style: .secondary, isDefault: false, action: ""),
            DialogButton(label: "Install Now", style: .primary, isDefault: true, action: "open -a 'System Preferences' /System/Library/PreferencePanes/SoftwareUpdate.prefPane"),
        ]
        c.width = 480
        c.height = 480
        c.autoDismissSeconds = 60
        c.accentColor = .accentBlue
        c.cornerRadius = 16
        c.position = .topRight
        return c
    }
    
    static var fileVaultEncryption: DialogConfig {
        var c = DialogConfig(name: "FileVault Encryption", dialogType: .progress)
        c.title = "Enabling FileVault Encryption"
        c.message = "Your disk is being encrypted to protect your data. This process runs in the background and may take several hours."
        c.icon = DialogIcon(sfSymbol: "lock.shield.fill", color: .accentBlue, size: 48)
        c.progressValue = 67
        c.progressMessage = "Encrypting — 67% complete…"
        c.buttons = [DialogButton(label: "OK", style: .primary, isDefault: true, action: "")]
        c.width = 520
        c.height = 280
        return c
    }
    
    static var welcomeToIT: DialogConfig {
        var c = DialogConfig(name: "Welcome to IT", dialogType: .info)
        c.title = "Welcome to Acme Corp 👋"
        c.message = "Your Mac is being set up with everything you need.\n\n• Company apps will be installed automatically\n• Security policies are being configured\n• VPN and Wi-Fi will be set up\n\nThis process takes about 15 minutes. Please don't close your Mac."
        c.icon = DialogIcon(sfSymbol: "desktopcomputer", color: .accentBlue, size: 56)
        c.buttons = [DialogButton(label: "Get Started", style: .primary, isDefault: true, action: "")]
        c.width = 560
        c.height = 400
        c.showCompanyLogo = true
        c.companyName = "Acme Corp IT"
        return c
    }
    
    static var appInstallProgress: DialogConfig {
        var c = DialogConfig(name: "App Install Progress", dialogType: .progress)
        c.title = "Installing Applications"
        c.message = "Required applications are being installed on your Mac."
        c.icon = DialogIcon(sfSymbol: "arrow.down.app.fill", color: .green, size: 48)
        c.progressValue = 30
        c.progressMessage = "Installing Microsoft Office… (3 of 8)"
        c.progressIsIndeterminate = false
        c.buttons = []
        c.width = 500
        c.height = 240
        c.accentColor = .green
        return c
    }
    
    static var passwordExpiry: DialogConfig {
        var c = DialogConfig(name: "Password Expiry Warning", dialogType: .timer)
        c.title = "Password Expires Soon"
        c.message = "Your network password will expire in 3 days. Please change it now to avoid being locked out."
        c.icon = DialogIcon(sfSymbol: "key.fill", color: .orange, size: 48)
        c.timerDuration = 259200
        c.timerMessage = "Password expires in:"
        c.timerUrgencyThreshold = 86400
        c.buttons = [
            DialogButton(label: "Change Password", style: .primary, isDefault: true, action: "open /System/Library/PreferencePanes/Accounts.prefPane"),
            DialogButton(label: "Dismiss", style: .secondary, isDefault: false, action: "")
        ]
        c.width = 480
        c.height = 320
        c.accentColor = .orange
        return c
    }
    
    static var restartRequired: DialogConfig {
        var c = DialogConfig(name: "Restart Required", dialogType: .timer)
        c.title = "Restart Required"
        c.message = "Critical security updates have been installed. Your Mac needs to restart to complete the installation."
        c.icon = DialogIcon(sfSymbol: "arrow.clockwise.circle.fill", color: .red, size: 48)
        c.timerDuration = 3600
        c.timerMessage = "Auto-restart in:"
        c.timerUrgencyThreshold = 300
        c.buttons = [
            DialogButton(label: "Restart Now", style: .destructive, isDefault: true, action: "osascript -e 'tell app \"System Events\" to restart'"),
            DialogButton(label: "Defer 1 Hour", style: .secondary, isDefault: false, action: "")
        ]
        c.width = 500
        c.height = 300
        c.accentColor = .red
        return c
    }
    
    static var policyAgreement: DialogConfig {
        var c = DialogConfig(name: "Policy Agreement", dialogType: .info)
        c.title = "Acceptable Use Policy"
        c.message = "By using this computer, you agree to comply with the company's Acceptable Use Policy and Information Security Policy.\n\nKey points:\n• Company data must not be stored on personal devices\n• Report any security incidents immediately\n• Do not install unauthorized software\n• VPN must be used on public networks"
        c.icon = DialogIcon(sfSymbol: "doc.text.fill", color: .purple, size: 48)
        c.buttons = [
            DialogButton(label: "I Agree", style: .primary, isDefault: true, action: ""),
            DialogButton(label: "View Full Policy", style: .link, isDefault: false, action: "open https://company.com/policy")
        ]
        c.width = 560
        c.height = 420
        c.accentColor = .purple
        return c
    }
    
    static var collectingInfo: DialogConfig {
        var c = DialogConfig(name: "Collect User Info", dialogType: .input)
        c.title = "Setup Information"
        c.message = "Please provide the following information to complete your Mac setup."
        c.icon = DialogIcon(sfSymbol: "person.text.rectangle.fill", color: .accentBlue, size: 40)
        c.inputFields = [
            DialogInputField(label: "Full Name", placeholder: "John Smith", fieldType: .text, isRequired: true, defaultValue: "", options: []),
            DialogInputField(label: "Email", placeholder: "john@company.com", fieldType: .email, isRequired: true, defaultValue: "", options: []),
            DialogInputField(label: "Department", placeholder: "", fieldType: .dropdown, isRequired: true, defaultValue: "", options: ["Engineering", "Marketing", "Sales", "HR", "Finance", "IT"]),
            DialogInputField(label: "Asset Tag", placeholder: "ASSET-0001", fieldType: .text, isRequired: false, defaultValue: "", options: []),
            DialogInputField(label: "I accept the IT policy", placeholder: "", fieldType: .checkbox, isRequired: true, defaultValue: "false", options: []),
        ]
        c.buttons = [
            DialogButton(label: "Submit", style: .primary, isDefault: true, action: ""),
            DialogButton(label: "Cancel", style: .secondary, isDefault: false, action: "exit 2")
        ]
        c.width = 520
        c.height = 480
        return c
    }
    
    static var successToast: DialogConfig {
        var c = DialogConfig(name: "Success Toast", dialogType: .toast)
        c.title = "Update Complete"
        c.message = "macOS has been updated to the latest version successfully.\n\nAll security patches have been applied and your system is now fully compliant."
        c.icon = DialogIcon(sfSymbol: "checkmark.circle.fill", color: .green, size: 28)
        c.buttons = [
            DialogButton(label: "Later", style: .secondary, isDefault: false, action: ""),
            DialogButton(label: "OK", style: .primary, isDefault: true, action: ""),
        ]
        c.width = 420
        c.height = 280
        c.autoDismissSeconds = 10
        c.accentColor = .green
        c.cornerRadius = 16
        c.position = .topRight
        return c
    }
    
    static var errorAlert: DialogConfig {
        var c = DialogConfig(name: "Error Alert", dialogType: .alert)
        c.title = "Installation Failed"
        c.message = "Microsoft Office could not be installed. Please check your network connection and try again.\n\nError: DMG verification failed (code -1008)"
        c.icon = DialogIcon(sfSymbol: "xmark.octagon.fill", color: .red, size: 48)
        c.buttons = [
            DialogButton(label: "Retry", style: .primary, isDefault: true, action: ""),
            DialogButton(label: "Contact IT", style: .secondary, isDefault: false, action: "open mailto:it@company.com"),
            DialogButton(label: "Dismiss", style: .link, isDefault: false, action: "")
        ]
        c.width = 480
        c.height = 300
        c.accentColor = .red
        return c
    }
    
    static var chooseDepartment: DialogConfig {
        var c = DialogConfig(name: "Choose Department", dialogType: .list)
        c.title = "Select Your Department"
        c.message = "Choose your department to install the correct set of applications."
        c.icon = DialogIcon(sfSymbol: "building.2.fill", color: .accentBlue, size: 40)
        c.listItems = [
            DialogListItem(title: "Engineering", subtitle: "Xcode, Docker, VS Code, GitHub Desktop", icon: "hammer.fill", isSelected: false),
            DialogListItem(title: "Design", subtitle: "Figma, Sketch, Adobe Creative Cloud", icon: "paintbrush.fill", isSelected: false),
            DialogListItem(title: "Marketing", subtitle: "Google Workspace, Canva, HubSpot", icon: "megaphone.fill", isSelected: false),
            DialogListItem(title: "Sales", subtitle: "Salesforce, Zoom, Slack, Gong", icon: "chart.line.uptrend.xyaxis", isSelected: false),
            DialogListItem(title: "Finance", subtitle: "Excel, SAP, QuickBooks", icon: "dollarsign.circle.fill", isSelected: false),
            DialogListItem(title: "HR", subtitle: "Workday, BambooHR, DocuSign", icon: "person.3.fill", isSelected: false),
        ]
        c.buttons = [
            DialogButton(label: "Continue", style: .primary, isDefault: true, action: ""),
            DialogButton(label: "Skip", style: .link, isDefault: false, action: "")
        ]
        c.width = 520
        c.height = 520
        c.listAllowMultiple = false
        return c
    }
    
    static var maintenanceTimer: DialogConfig {
        var c = DialogConfig(name: "Maintenance Timer", dialogType: .timer)
        c.title = "Scheduled Maintenance"
        c.message = "Your Mac will restart for scheduled maintenance. Please save all work."
        c.icon = DialogIcon(sfSymbol: "wrench.and.screwdriver.fill", color: .orange, size: 48)
        c.timerDuration = 900
        c.timerMessage = "Restart in:"
        c.timerUrgencyThreshold = 120
        c.buttons = [
            DialogButton(label: "Restart Now", style: .primary, isDefault: true, action: ""),
            DialogButton(label: "Defer 30 Min", style: .secondary, isDefault: false, action: "")
        ]
        c.width = 480
        c.height = 300
        c.accentColor = .orange
        return c
    }
}
