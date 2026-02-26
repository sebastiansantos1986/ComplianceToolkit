import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            switch appState.selectedTab {
            case .dashboard:
                DashboardView()
            case .sofa:
                SOFAView()
            case .scanner:
                ScannerView()
            case .jamfFleet:
                JamfFleetView()
            case .profileBuilder:
                ProfileBuilderView()
            case .pppc:
                PPPCView()
            case .dialogDesigner:
                DialogDesignerView()
            }
        }
    }
}

// MARK: - Sidebar
struct SidebarView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 0) {
            // Logo area
            HStack(spacing: 10) {
                Image(systemName: "shield.checkered")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.linearGradient(
                        colors: [.blue, .cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                
                VStack(alignment: .leading, spacing: 1) {
                    Text("Compliance")
                        .font(.system(size: 14, weight: .bold))
                    Text("Toolkit")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            
            Divider()
                .padding(.horizontal, 12)
            
            // Navigation
            List(selection: $appState.selectedTab) {
                Section {
                    SidebarNavItem(tab: .dashboard, badge: nil)
                } header: {
                    Text("Overview")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
                
                Section {
                    SidebarNavItem(
                        tab: .scanner,
                        badge: appState.failedChecks.count > 0 ? appState.failedChecks.count : nil
                    )
                    SidebarNavItem(tab: .sofa, badge: nil)
                    SidebarNavItem(tab: .jamfFleet, badge: nil)
                } header: {
                    Text("Compliance")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
                
                Section {
                    SidebarNavItem(
                        tab: .profileBuilder,
                        badge: appState.generatedProfiles.count > 0 ? appState.generatedProfiles.count : nil
                    )
                    SidebarNavItem(tab: .pppc, badge: nil)
                } header: {
                    Text("Configuration")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
                
                Section {
                    SidebarNavItem(tab: .dialogDesigner, badge: nil)
                } header: {
                    Text("Tools")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.5)
                }
            }
            .listStyle(.sidebar)
            
            Divider()
                .padding(.horizontal, 12)
            
            // Settings panel at bottom
            VStack(alignment: .leading, spacing: 10) {
                Text("SCAN TARGET")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.secondary)
                    .tracking(1)
                
                Picker("", selection: $appState.selectedBenchmarkVersion) {
                    ForEach(BenchmarkVersion.allCases) { version in
                        Text(version.shortName).tag(version)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .controlSize(.small)
                
                HStack(spacing: 4) {
                    ForEach(CISLevel.allCases) { level in
                        Button {
                            appState.selectedLevel = level
                        } label: {
                            Text(level == .both ? "Both" : level.rawValue)
                                .font(.system(size: 10, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                                .background(
                                    appState.selectedLevel == level
                                        ? Color.accentColor
                                        : Color(nsColor: .controlBackgroundColor)
                                )
                                .foregroundColor(
                                    appState.selectedLevel == level ? .white : .primary
                                )
                                .cornerRadius(5)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                if let date = appState.lastScanDate {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(appState.complianceScore >= 80 ? Color.green : (appState.complianceScore >= 50 ? Color.orange : Color.red))
                            .frame(width: 6, height: 6)
                        Text("Last: \(date.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(14)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
    }
}

struct SidebarNavItem: View {
    let tab: SidebarTab
    let badge: Int?
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tab.icon)
                .font(.system(size: 13))
                .frame(width: 20)
            
            Text(tab.rawValue)
                .font(.system(size: 13))
            
            Spacer()
            
            if let badge = badge, badge > 0 {
                Text("\(badge)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.red))
            }
        }
        .tag(tab)
    }
}

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label("General", systemImage: "gear") }
            
            BenchmarkSettingsView()
                .tabItem { Label("Benchmarks", systemImage: "shield.checkered") }
            
            ExportSettingsView()
                .tabItem { Label("Export", systemImage: "square.and.arrow.up") }
        }
        .frame(width: 500, height: 400)
    }
}

struct GeneralSettingsView: View {
    @AppStorage("autoScanOnLaunch") private var autoScanOnLaunch = false
    @AppStorage("showNotifications") private var showNotifications = true
    
    var body: some View {
        Form {
            Toggle("Scan automatically on launch", isOn: $autoScanOnLaunch)
            Toggle("Show notifications for compliance changes", isOn: $showNotifications)
        }
        .padding()
    }
}

struct BenchmarkSettingsView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "shield.checkered")
                .font(.largeTitle)
                .foregroundColor(.accentColor)
            Text("Benchmark data is embedded in the application.")
                .foregroundColor(.secondary)
            Text("Supports macOS 13 (Ventura), 14 (Sonoma), 15 (Sequoia), and 16 (Tahoe)")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding()
    }
}

struct ExportSettingsView: View {
    @AppStorage("defaultExportFormat") private var exportFormat = "mobileconfig"
    @AppStorage("signProfiles") private var signProfiles = false
    
    var body: some View {
        Form {
            Picker("Default export format", selection: $exportFormat) {
                Text(".mobileconfig").tag("mobileconfig")
                Text(".plist").tag("plist")
                Text(".json").tag("json")
            }
            Toggle("Sign profiles with identity", isOn: $signProfiles)
        }
        .padding()
    }
}
