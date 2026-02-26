import SwiftUI
import UniformTypeIdentifiers

struct ProfileBuilderView: View {
    @EnvironmentObject var appState: AppState
    @State private var profiles: [ConfigurationProfile] = []
    @State private var selectedProfile: ConfigurationProfile?
    @State private var showNewProfileSheet = false
    @State private var showAddPayloadSheet = false
    @State private var showPreview = false
    
    var body: some View {
        HSplitView {
            // Profile list
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Profiles")
                            .font(.system(size: 18, weight: .bold))
                        Text("\(allProfiles.count) profile(s)")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button {
                        showNewProfileSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                            .padding(7)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                Divider()
                
                if allProfiles.isEmpty {
                    VStack(spacing: 14) {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color.accentColor.opacity(0.08))
                                .frame(width: 70, height: 70)
                            Image(systemName: "doc.badge.gearshape")
                                .font(.system(size: 28))
                                .foregroundColor(.secondary.opacity(0.5))
                        }
                        Text("No Profiles")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Create a profile or run a\nscan to generate remediation profiles.")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        Spacer()
                    }
                } else {
                    List(selection: $selectedProfile) {
                        if !appState.generatedProfiles.isEmpty {
                            Section {
                                ForEach(appState.generatedProfiles) { profile in
                                    ProfileListRow(profile: profile, isRemediation: true)
                                        .tag(profile)
                                }
                            } header: {
                                Label("Remediation", systemImage: "wand.and.stars")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.orange)
                                    .textCase(.uppercase)
                            }
                        }
                        
                        if !profiles.isEmpty {
                            Section {
                                ForEach(profiles) { profile in
                                    ProfileListRow(profile: profile, isRemediation: false)
                                        .tag(profile)
                                }
                                .onDelete { profiles.remove(atOffsets: $0) }
                            } header: {
                                Text("Custom")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .textCase(.uppercase)
                            }
                        }
                    }
                    .listStyle(.sidebar)
                }
            }
            .frame(minWidth: 260, idealWidth: 300, maxWidth: 350)
            
            // Editor
            if let profile = selectedProfile {
                ProfileEditorView(
                    profile: binding(for: profile),
                    onExport: { exportProfile(profile) },
                    onAddPayload: { showAddPayloadSheet = true },
                    onPreview: { showPreview = true }
                )
                .id(profile.id)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("Select a profile to edit")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showNewProfileSheet) {
            NewProfileSheet { profile in
                profiles.append(profile)
                selectedProfile = profile
            }
        }
        .sheet(isPresented: $showAddPayloadSheet) {
            if let profile = selectedProfile {
                AddPayloadSheet { payload in
                    if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
                        profiles[idx].payloads.append(payload)
                        selectedProfile = profiles[idx]
                    } else if let idx = appState.generatedProfiles.firstIndex(where: { $0.id == profile.id }) {
                        appState.generatedProfiles[idx].payloads.append(payload)
                        selectedProfile = appState.generatedProfiles[idx]
                    }
                }
            }
        }
        .sheet(isPresented: $showPreview) {
            if let profile = selectedProfile {
                ProfilePreviewSheet(profile: profile)
            }
        }
    }
    
    private var allProfiles: [ConfigurationProfile] {
        appState.generatedProfiles + profiles
    }
    
    private func binding(for profile: ConfigurationProfile) -> Binding<ConfigurationProfile> {
        if let idx = profiles.firstIndex(where: { $0.id == profile.id }) {
            return $profiles[idx]
        } else if let idx = appState.generatedProfiles.firstIndex(where: { $0.id == profile.id }) {
            return $appState.generatedProfiles[idx]
        }
        return .constant(profile)
    }
    
    private func exportProfile(_ profile: ConfigurationProfile) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "mobileconfig") ?? .xml]
        panel.nameFieldStringValue = "\(profile.displayName.replacingOccurrences(of: " ", with: "_")).mobileconfig"
        if panel.runModal() == .OK, let url = panel.url {
            try? profile.toMobileConfig().write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - Profile List Row
struct ProfileListRow: View {
    let profile: ConfigurationProfile
    let isRemediation: Bool
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(isRemediation ? Color.orange.opacity(0.12) : Color.accentColor.opacity(0.12))
                    .frame(width: 30, height: 30)
                Image(systemName: isRemediation ? "wand.and.stars" : "doc.badge.gearshape")
                    .font(.system(size: 12))
                    .foregroundColor(isRemediation ? .orange : .accentColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.displayName)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                Text("\(profile.payloads.count) payload(s) · \(profile.scope.rawValue)")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Profile Editor
struct ProfileEditorView: View {
    @Binding var profile: ConfigurationProfile
    let onExport: () -> Void
    let onAddPayload: () -> Void
    let onPreview: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Profile Editor")
                            .font(.system(size: 18, weight: .bold))
                        Text(profile.identifier)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    
                    Button(action: onPreview) {
                        HStack(spacing: 4) {
                            Image(systemName: "eye")
                                .font(.system(size: 10))
                            Text("Preview XML")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: onExport) {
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
                }
                
                // Profile info
                VStack(spacing: 12) {
                    SectionHeader(title: "Profile Information")
                    
                    VStack(spacing: 10) {
                        FieldRow(label: "Display Name", text: $profile.displayName)
                        FieldRow(label: "Identifier", text: $profile.identifier)
                        FieldRow(label: "Organization", text: $profile.organization)
                        FieldRow(label: "Description", text: $profile.description)
                        
                        HStack {
                            Text("Scope")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 100, alignment: .trailing)
                            Picker("", selection: $profile.scope) {
                                ForEach(ProfileScope.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            .labelsHidden()
                            .controlSize(.small)
                            .frame(width: 150)
                            Spacer()
                        }
                        
                        HStack {
                            Text("Removal")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 100, alignment: .trailing)
                            Picker("", selection: $profile.removalPolicy) {
                                ForEach(RemovalPolicy.allCases, id: \.self) { Text($0.displayName).tag($0) }
                            }
                            .labelsHidden()
                            .controlSize(.small)
                            Spacer()
                        }
                    }
                    .padding(14)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(10)
                }
                
                // Payloads
                VStack(spacing: 12) {
                    HStack {
                        SectionHeader(title: "Payloads (\(profile.payloads.count))")
                        Spacer()
                        Button(action: onAddPayload) {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 10))
                                Text("Add Payload")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    if profile.payloads.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "tray")
                                .font(.system(size: 24))
                                .foregroundColor(.secondary.opacity(0.4))
                            Text("No payloads configured")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(10)
                    } else {
                        ForEach(Array(profile.payloads.enumerated()), id: \.element.id) { index, payload in
                            PayloadCard(payload: $profile.payloads[index]) {
                                profile.payloads.remove(at: index)
                            }
                        }
                    }
                }
                
                // UUID
                HStack {
                    Text("UUID:")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(profile.uuid)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.secondary)
                        .textSelection(.enabled)
                }
            }
            .padding(20)
        }
    }
}

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.secondary)
            .tracking(0.5)
    }
}

struct FieldRow: View {
    let label: String
    @Binding var text: String
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .trailing)
            TextField(label, text: $text)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
        }
    }
}

// MARK: - Payload Card
struct PayloadCard: View {
    @Binding var payload: ProfilePayload
    let onDelete: () -> Void
    @State private var isExpanded = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.accentColor.opacity(0.12))
                        .frame(width: 28, height: 28)
                    Image(systemName: payload.payloadType.icon)
                        .font(.system(size: 12))
                        .foregroundColor(.accentColor)
                }
                
                VStack(alignment: .leading, spacing: 1) {
                    Text(payload.displayName)
                        .font(.system(size: 12, weight: .semibold))
                    Text(payload.payloadType.rawValue)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button { withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() } } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 10))
                        .foregroundColor(.red.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(12)
            
            if isExpanded {
                Divider().padding(.horizontal, 12)
                
                VStack(spacing: 8) {
                    ForEach(Array(payload.settings.enumerated()), id: \.element.id) { index, _ in
                        PayloadSettingRow(setting: $payload.settings[index])
                    }
                    if payload.settings.isEmpty {
                        Text("No settings configured")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                .padding(12)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(10)
    }
}

struct PayloadSettingRow: View {
    @Binding var setting: PayloadSetting
    
    var body: some View {
        HStack {
            Text(setting.displayName)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 180, alignment: .trailing)
            
            switch setting.value {
            case .bool(let val):
                Toggle("", isOn: Binding(
                    get: { val },
                    set: { setting.value = .bool($0) }
                ))
                .labelsHidden()
                .controlSize(.small)
            case .string(let val):
                TextField("", text: Binding(
                    get: { val },
                    set: { setting.value = .string($0) }
                ))
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
            case .integer(let val):
                TextField("", value: Binding(
                    get: { val },
                    set: { setting.value = .integer($0) }
                ), format: .number)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .frame(width: 100)
            default:
                Text("Complex value")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text(setting.key)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(.secondary.opacity(0.6))
        }
    }
}

// MARK: - Sheets

struct NewProfileSheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var displayName = ""
    @State private var identifier = "com.organization.profile"
    @State private var organization = ""
    @State private var description = ""
    let onCreate: (ConfigurationProfile) -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("New Configuration Profile")
                .font(.system(size: 18, weight: .bold))
            
            VStack(spacing: 10) {
                FieldRow(label: "Display Name", text: $displayName)
                FieldRow(label: "Identifier", text: $identifier)
                FieldRow(label: "Organization", text: $organization)
                FieldRow(label: "Description", text: $description)
            }
            
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Create") {
                    onCreate(ConfigurationProfile(
                        displayName: displayName.isEmpty ? "New Profile" : displayName,
                        identifier: identifier,
                        organization: organization,
                        description: description
                    ))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}

struct AddPayloadSheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedType: PayloadType = .restrictions
    let onAdd: (ProfilePayload) -> Void
    
    var groupedTypes: [(String, [PayloadType])] {
        Dictionary(grouping: PayloadType.allCases, by: { $0.category })
            .sorted { $0.key < $1.key }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Add Payload")
                .font(.system(size: 18, weight: .bold))
            
            List(selection: $selectedType) {
                ForEach(groupedTypes, id: \.0) { category, types in
                    Section(category) {
                        ForEach(types) { type in
                            Label(type.displayName, systemImage: type.icon).tag(type)
                        }
                    }
                }
            }
            .listStyle(.bordered)
            .frame(height: 350)
            
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Add") {
                    onAdd(ProfilePayload(payloadType: selectedType))
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}

struct ProfilePreviewSheet: View {
    @Environment(\.dismiss) var dismiss
    let profile: ConfigurationProfile
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("XML Preview")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(profile.toMobileConfig(), forType: .string)
                }
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            
            ScrollView {
                Text(profile.toMobileConfig())
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .cornerRadius(8)
        }
        .padding(20)
        .frame(width: 700, height: 550)
    }
}
