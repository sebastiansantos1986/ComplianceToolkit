import SwiftUI
import UniformTypeIdentifiers

struct PPPCView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var profiler = AppProfiler()
    @State private var selectedEntry: PPPCEntry?
    @State private var showExportSheet = false
    @State private var profileName = "PPPC Configuration"
    @State private var profileOrg = ""
    @State private var isDraggingOver = false
    @State private var activeTab: PPPCTab = .pppc
    
    enum PPPCTab: String, CaseIterable {
        case pppc = "PPPC / TCC"
        case backgroundItems = "Background Items"
        case notifications = "Notifications"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("App Profiler")
                        .font(.system(size: 20, weight: .bold))
                    Text("Drag applications to generate PPPC & management profiles")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Tab picker
                HStack(spacing: 2) {
                    ForEach(PPPCTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) { activeTab = tab }
                        } label: {
                            Text(tab.rawValue)
                                .font(.system(size: 11, weight: activeTab == tab ? .semibold : .medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(activeTab == tab ? Color.accentColor : Color.clear)
                                .foregroundColor(activeTab == tab ? .white : .primary)
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(9)
                
                Button {
                    showExportSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 10))
                        Text("Export")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                .disabled(profiler.entries.isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            
            Divider()
            
            HSplitView {
                // Left panel: drop zone + app list
                VStack(spacing: 0) {
                    // Drop zone
                    AppDropZone(isDraggingOver: $isDraggingOver) { urls in
                        Task { await profiler.profileApps(at: urls) }
                    }
                    .padding(16)
                    
                    if let error = profiler.lastError {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                            Text(error)
                                .font(.system(size: 11))
                                .foregroundColor(.orange)
                            Spacer()
                            Button { profiler.lastError = nil } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                    }
                    
                    Divider()
                    
                    if profiler.entries.isEmpty {
                        VStack(spacing: 14) {
                            Spacer()
                            ZStack {
                                Circle()
                                    .fill(Color.accentColor.opacity(0.06))
                                    .frame(width: 70, height: 70)
                                Image(systemName: "app.badge.checkmark")
                                    .font(.system(size: 28))
                                    .foregroundColor(.secondary.opacity(0.4))
                            }
                            Text("No Apps Profiled")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Drag .app bundles from Finder\ninto the drop zone above")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                            Spacer()
                        }
                    } else {
                        List(selection: $selectedEntry) {
                            ForEach(profiler.entries) { entry in
                                AppEntryRow(entry: entry)
                                    .tag(entry)
                            }
                            .onDelete { profiler.entries.remove(atOffsets: $0) }
                        }
                        .listStyle(.inset(alternatesRowBackgrounds: true))
                    }
                }
                .frame(minWidth: 300, idealWidth: 360)
                
                // Right panel: service config
                if let entry = selectedEntry,
                   let entryIndex = profiler.entries.firstIndex(where: { $0.id == entry.id }) {
                    ServiceConfigView(entry: $profiler.entries[entryIndex], activeTab: activeTab)
                        .frame(minWidth: 480)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary.opacity(0.3))
                        Text("Select an app to configure")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                    .frame(minWidth: 480)
                    .frame(maxHeight: .infinity)
                }
            }
        }
        .sheet(isPresented: $showExportSheet) {
            ExportPPPCSheet(profiler: profiler, profileName: $profileName, profileOrg: $profileOrg)
        }
    }
}

// MARK: - Drop Zone
struct AppDropZone: View {
    @Binding var isDraggingOver: Bool
    let onDrop: ([URL]) -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(isDraggingOver ? Color.accentColor.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                    .frame(width: 44, height: 44)
                Image(systemName: isDraggingOver ? "arrow.down.circle.fill" : "plus.app")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(isDraggingOver ? .accentColor : .secondary)
            }
            
            Text(isDraggingOver ? "Release to Profile" : "Drop Applications Here")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isDraggingOver ? .accentColor : .secondary)
            
            Text("Extract code signing info, bundle ID, and code requirements")
                .font(.system(size: 10))
                .foregroundColor(.secondary.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    isDraggingOver ? Color.accentColor : Color(nsColor: .separatorColor),
                    style: StrokeStyle(lineWidth: isDraggingOver ? 2 : 1, dash: isDraggingOver ? [] : [6, 4])
                )
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isDraggingOver ? Color.accentColor.opacity(0.04) : Color.clear)
                )
        )
        .animation(.easeInOut(duration: 0.15), value: isDraggingOver)
        .onDrop(of: [.fileURL], isTargeted: $isDraggingOver) { providers in
            handleDrop(providers: providers)
            return true
        }
    }
    
    private func handleDrop(providers: [NSItemProvider]) {
        var urls: [URL] = []
        let group = DispatchGroup()
        for provider in providers {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
                defer { group.leave() }
                guard let data = data as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      url.pathExtension == "app" else { return }
                urls.append(url)
            }
        }
        group.notify(queue: .main) { onDrop(urls) }
    }
}

// MARK: - App Entry Row
struct AppEntryRow: View {
    let entry: PPPCEntry
    
    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: entry.appInfo.path))
                .resizable()
                .frame(width: 32, height: 32)
                .cornerRadius(7)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.appInfo.displayName)
                    .font(.system(size: 12, weight: .medium))
                
                Text(entry.appInfo.bundleIdentifier)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 6) {
                    if entry.appInfo.isNotarized {
                        HStack(spacing: 2) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 8))
                            Text("Notarized")
                                .font(.system(size: 8, weight: .medium))
                        }
                        .foregroundColor(.green)
                    }
                    
                    if !entry.services.isEmpty {
                        Text("\(entry.services.count) services")
                            .font(.system(size: 8))
                            .foregroundColor(.accentColor)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(3)
                    }
                }
            }
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Service Config
struct ServiceConfigView: View {
    @Binding var entry: PPPCEntry
    let activeTab: PPPCView.PPPCTab
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // App info header
                HStack(spacing: 14) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: entry.appInfo.path))
                        .resizable()
                        .frame(width: 48, height: 48)
                        .cornerRadius(10)
                        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(entry.appInfo.displayName)
                                .font(.system(size: 17, weight: .bold))
                            if let v = entry.appInfo.version {
                                Text("v\(v)")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                        }
                        Text(entry.appInfo.bundleIdentifier)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                            .textSelection(.enabled)
                    }
                    
                    Spacer()
                    
                    if entry.appInfo.isNotarized {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 12))
                            Text("Notarized")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                
                // Code signing details
                VStack(spacing: 8) {
                    SigningInfoRow(label: "Team ID", value: entry.appInfo.teamIdentifier)
                    SigningInfoRow(label: "Signing", value: entry.appInfo.signingIdentifier)
                    SigningInfoRow(label: "Path", value: entry.appInfo.path)
                    
                    HStack(alignment: .top, spacing: 8) {
                        Text("Code Req")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(width: 60, alignment: .trailing)
                        Text(entry.appInfo.codeRequirement)
                            .font(.system(size: 9, design: .monospaced))
                            .textSelection(.enabled)
                            .lineLimit(3)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(12)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(10)
                
                Divider()
                
                // Service toggles
                switch activeTab {
                case .pppc:
                    PPPCServiceToggles(entry: $entry)
                case .backgroundItems:
                    BackgroundItemsConfig(entry: $entry)
                case .notifications:
                    NotificationsConfig(entry: $entry)
                }
            }
            .padding(20)
        }
    }
}

struct SigningInfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)
            Text(value.isEmpty ? "—" : value)
                .font(.system(size: 10, design: .monospaced))
                .textSelection(.enabled)
                .foregroundColor(.primary)
        }
    }
}

// MARK: - PPPC Service Toggles
struct PPPCServiceToggles: View {
    @Binding var entry: PPPCEntry
    
    // Group services by category
    var groupedServices: [(String, [PPPCServiceType])] {
        [
            ("Data & Files", [.systemPolicyAllFiles, .systemPolicySysAdminFiles, .systemPolicyDesktopFolder, .systemPolicyDocumentsFolder, .systemPolicyDownloadsFolder, .systemPolicyNetworkVolumes, .systemPolicyRemovableVolumes]),
            ("Privacy", [.addressBook, .calendar, .reminders, .photos, .mediaLibrary]),
            ("Hardware", [.camera, .microphone, .listenEvent, .speechRecognition]),
            ("System", [.accessibility, .screenCapture, .appleEvents, .systemExtensions, .postEvent, .fileProviderPresence])
        ]
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("PRIVACY PREFERENCES (TCC)")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .tracking(0.5)
            
            ForEach(groupedServices, id: \.0) { group, services in
                VStack(alignment: .leading, spacing: 2) {
                    Text(group)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary)
                        .padding(.bottom, 4)
                    
                    ForEach(services) { serviceType in
                        ServiceToggleRow(entry: $entry, serviceType: serviceType)
                    }
                }
                .padding(12)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(10)
            }
        }
    }
}

struct ServiceToggleRow: View {
    @Binding var entry: PPPCEntry
    let serviceType: PPPCServiceType
    
    var isEnabled: Bool {
        entry.services.contains { $0.serviceType == serviceType }
    }
    
    var currentAuth: PPPCAuthorization {
        entry.services.first { $0.serviceType == serviceType }?.authorization ?? .allow
    }
    
    var body: some View {
        HStack(spacing: 8) {
            Toggle(isOn: Binding(
                get: { isEnabled },
                set: { enabled in
                    if enabled {
                        entry.services.append(PPPCService(serviceType: serviceType, authorization: .allow))
                    } else {
                        entry.services.removeAll { $0.serviceType == serviceType }
                    }
                }
            )) {
                HStack(spacing: 8) {
                    Image(systemName: serviceType.icon)
                        .font(.system(size: 11))
                        .foregroundColor(.accentColor)
                        .frame(width: 16)
                    Text(serviceType.displayName)
                        .font(.system(size: 12))
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            
            Spacer()
            
            if isEnabled {
                Picker("", selection: Binding(
                    get: { currentAuth },
                    set: { newAuth in
                        if let idx = entry.services.firstIndex(where: { $0.serviceType == serviceType }) {
                            entry.services[idx] = PPPCService(serviceType: serviceType, authorization: newAuth)
                        }
                    }
                )) {
                    ForEach(PPPCAuthorization.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                .frame(width: 140)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 3)
    }
}

// MARK: - Background Items Config
struct BackgroundItemsConfig: View {
    @Binding var entry: PPPCEntry
    @State private var selectedRule: BackgroundItemRule = .allow
    @State private var selectedType: BackgroundItemType = .loginItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("BACKGROUND ITEM MANAGEMENT")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .tracking(0.5)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Configure managed login items, launch agents, and daemons for this application.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Item Type")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                        Picker("", selection: $selectedType) {
                            ForEach(BackgroundItemType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .controlSize(.small)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Rule")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                        Picker("", selection: $selectedRule) {
                            ForEach(BackgroundItemRule.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .controlSize(.small)
                    }
                }
            }
            .padding(14)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(10)
        }
    }
}

// MARK: - Notifications Config
struct NotificationsConfig: View {
    @Binding var entry: PPPCEntry
    @State private var alertType: Int = 1
    @State private var notificationsEnabled = true
    @State private var showInNotificationCenter = true
    @State private var showOnLockScreen = false
    @State private var badgesEnabled = true
    @State private var soundsEnabled = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NOTIFICATION SETTINGS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .tracking(0.5)
            
            VStack(alignment: .leading, spacing: 10) {
                Toggle("Notifications Enabled", isOn: $notificationsEnabled)
                    .controlSize(.small)
                
                if notificationsEnabled {
                    Picker("Alert Type", selection: $alertType) {
                        Text("None").tag(0)
                        Text("Banners").tag(1)
                        Text("Alerts").tag(2)
                    }
                    .controlSize(.small)
                    
                    Toggle("Show in Notification Center", isOn: $showInNotificationCenter).controlSize(.small)
                    Toggle("Show on Lock Screen", isOn: $showOnLockScreen).controlSize(.small)
                    Toggle("Badge App Icon", isOn: $badgesEnabled).controlSize(.small)
                    Toggle("Play Sound", isOn: $soundsEnabled).controlSize(.small)
                }
            }
            .padding(14)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(10)
        }
    }
}

// MARK: - Export Sheet
struct ExportPPPCSheet: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var profiler: AppProfiler
    @Binding var profileName: String
    @Binding var profileOrg: String
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Export PPPC Profile")
                .font(.system(size: 18, weight: .bold))
            
            VStack(spacing: 10) {
                FieldRow(label: "Profile Name", text: $profileName)
                FieldRow(label: "Organization", text: $profileOrg)
            }
            
            HStack(spacing: 6) {
                Image(systemName: "app.badge.checkmark")
                    .font(.system(size: 11))
                    .foregroundColor(.accentColor)
                Text("\(profiler.entries.count) app(s) · \(totalServices) service(s)")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Export .mobileconfig") {
                    exportProfile()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
    
    private var totalServices: Int {
        profiler.entries.reduce(0) { $0 + $1.services.count }
    }
    
    private func exportProfile() {
        let profile = profiler.generatePPPCProfile(displayName: profileName, organization: profileOrg)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "mobileconfig") ?? .xml]
        panel.nameFieldStringValue = "\(profileName.replacingOccurrences(of: " ", with: "_")).mobileconfig"
        if panel.runModal() == .OK, let url = panel.url {
            try? profile.toMobileConfig().write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
