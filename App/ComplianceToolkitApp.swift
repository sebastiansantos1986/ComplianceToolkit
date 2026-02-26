import SwiftUI

@main
struct ComplianceToolkitApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1100, minHeight: 700)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified(showsTitle: false))
        .defaultSize(width: 1400, height: 900)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Scan") {
                Button("Run Full Scan") {
                    appState.triggerScan = true
                }
                .keyboardShortcut("r", modifiers: [.command])
                
                Button("Export Report…") {
                    appState.triggerExport = true
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }
            CommandMenu("Profiles") {
                Button("New Configuration Profile") {
                    appState.selectedTab = .profileBuilder
                    appState.triggerNewProfile = true
                }
                .keyboardShortcut("n", modifiers: [.command])
                
                Button("Generate Remediation Profiles") {
                    appState.triggerRemediation = true
                }
                .keyboardShortcut("g", modifiers: [.command, .shift])
            }
        }
        
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}

// MARK: - App State
class AppState: ObservableObject {
    @Published var selectedTab: SidebarTab = .dashboard
    @Published var triggerScan = false
    @Published var triggerExport = false
    @Published var triggerNewProfile = false
    @Published var triggerRemediation = false
    @Published var scanResults: [CISCheckResult] = []
    @Published var isScanning = false
    @Published var selectedBenchmarkVersion: BenchmarkVersion = .macOS16
    @Published var selectedLevel: CISLevel = .both
    @Published var generatedProfiles: [ConfigurationProfile] = []
    @Published var pppcProfiles: [PPPCEntry] = []
    @Published var lastScanDate: Date? = nil
    
    var complianceScore: Double {
        guard !scanResults.isEmpty else { return 0 }
        let passed = scanResults.filter { $0.status == .pass }.count
        return (Double(passed) / Double(scanResults.count)) * 100
    }
    
    var failedChecks: [CISCheckResult] {
        scanResults.filter { $0.status == .fail }
    }
    
    var passedChecks: [CISCheckResult] {
        scanResults.filter { $0.status == .pass }
    }
    
    var unknownChecks: [CISCheckResult] {
        scanResults.filter { $0.status == .unknown || $0.status == .notApplicable }
    }
}

enum SidebarTab: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case sofa = "SOFA Feed"
    case scanner = "CIS Scanner"
    case jamfFleet = "Jamf Fleet"
    case profileBuilder = "Profile Builder"
    case pppc = "App Profiler"
    case dialogDesigner = "Dialog Designer"
    
    var id: String { rawValue }
    
    var icon: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.33percent"
        case .sofa: return "antenna.radiowaves.left.and.right"
        case .scanner: return "shield.checkered"
        case .jamfFleet: return "desktopcomputer"
        case .profileBuilder: return "doc.badge.gearshape"
        case .pppc: return "app.badge.checkmark"
        case .dialogDesigner: return "bubble.left.and.exclamationmark.bubble.right.fill"
        }
    }
}
