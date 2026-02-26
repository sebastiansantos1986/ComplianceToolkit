import SwiftUI

// MARK: - Computer Detail Panel
struct JamfComputerDetail: View {
    let computer: JamfComputer
    @ObservedObject var jamf: JamfService
    @ObservedObject var abm: ABMService
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                if abm.isAuthenticated {
                    warrantySection
                }
                securitySection
                hardwareSection
                userSection
                managementSection
                actionSection
                commandHistorySection
            }
            .padding(16)
        }
        .frame(width: 300)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
        .onAppear {
            Task { await jamf.fetchCommandHistory(for: computer) }
            if abm.isAuthenticated && !computer.displaySerial.isEmpty {
                Task { _ = await abm.lookupDevice(serial: computer.displaySerial) }
            }
        }
        .id(computer.computerId) // Forces refresh when computer changes
    }
    
    // MARK: Warranty
    @ViewBuilder
    private var warrantySection: some View {
        let serial = computer.displaySerial
        let device = abm.deviceCache[serial]
        
        JamfDetailSection(title: "Warranty", icon: "shield.checkered") {
            if let device = device {
                VStack(spacing: 8) {
                    warrantyStatusRow(device: device)
                    
                    ForEach(device.coverage) { cov in
                        coverageRow(cov: cov)
                    }
                    
                    if device.coverage.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.shield.fill").font(.system(size: 10)).foregroundColor(.red)
                            Text("No AppleCare coverage found").font(.system(size: 10)).foregroundColor(.secondary)
                        }
                    }
                    
                    if let added = device.addedToOrg {
                        DetailRow(label: "Added to ABM", value: added.formatted(date: .abbreviated, time: .omitted))
                    }
                    
                    if !device.partNumber.isEmpty {
                        DetailRow(label: "Part Number", value: device.partNumber)
                    }
                }
            } else if serial.isEmpty {
                Text("No serial number").font(.system(size: 10)).foregroundColor(.secondary)
            } else {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small).scaleEffect(0.7)
                    Text("Loading warranty…").font(.system(size: 10)).foregroundColor(.secondary)
                }
            }
        }
    }
    
    private func warrantyStatusRow(device: ABMDevice) -> some View {
        let ws = device.warrantyStatus
        return HStack(spacing: 8) {
            Image(systemName: ws.icon).font(.system(size: 16)).foregroundColor(ws.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(ws.shortLabel).font(.system(size: 12, weight: .bold)).foregroundColor(ws.color)
                if !ws.coverageName.isEmpty {
                    Text(ws.coverageName).font(.system(size: 9)).foregroundColor(.secondary).lineLimit(1)
                }
                Text(ws.label).font(.system(size: 9)).foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(8)
        .background(ws.color.opacity(0.06))
        .cornerRadius(6)
    }
    
    private func coverageRow(cov: ABMCoverage) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Circle().fill(cov.isActive ? Color.green : Color.red).frame(width: 5, height: 5)
                Text(cov.description).font(.system(size: 10, weight: .medium)).lineLimit(1)
            }
            HStack(spacing: 8) {
                if let start = cov.startDate {
                    Text("From: \(start.formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 9)).foregroundColor(.secondary)
                }
                if let end = cov.endDate {
                    Text("To: \(end.formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 9)).foregroundColor(.secondary)
                }
            }
            if !cov.agreementNumber.isEmpty {
                Text(cov.agreementNumber).font(.system(size: 8, design: .monospaced)).foregroundColor(.secondary)
            }
            if cov.isCanceled {
                Text("CANCELED").font(.system(size: 8, weight: .bold)).foregroundColor(.red)
            }
        }
        .padding(6)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
        .cornerRadius(4)
    }
    
    // MARK: Header
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 22))
                    .foregroundColor(.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(computer.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(2)
                    Text(computer.displaySerial.isEmpty ? "No Serial" : computer.displaySerial)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
            HStack(spacing: 6) {
                StatusBadge(status: computer.checkInStatus)
                if let days = computer.daysSinceCheckIn {
                    Text("\(days)d ago")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    // MARK: Security
    private var securitySection: some View {
        JamfDetailSection(title: "Security", icon: "shield.checkered") {
            VStack(spacing: 6) {
                SecurityRow(label: "FileVault", enabled: computer.isFileVaultEnabled)
                SecurityRow(label: "SIP", enabled: computer.isSIPEnabled)
                SecurityRow(label: "Gatekeeper", enabled: computer.isGatekeeperEnabled)
                SecurityRow(label: "Firewall", enabled: computer.isFirewallEnabled)
                complianceBar
            }
        }
    }
    
    private var complianceBar: some View {
        let score = computer.complianceScore
        let color: Color = score >= 75 ? .green : score >= 50 ? .orange : score >= 0 ? .red : .gray
        return VStack(spacing: 3) {
            HStack {
                Text("Compliance")
                    .font(.system(size: 10, weight: .medium))
                Spacer()
                Text(score >= 0 ? "\(score)%" : "N/A")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(color)
            }
            if score >= 0 {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(nsColor: .separatorColor).opacity(0.3))
                            .frame(height: 4)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(color)
                            .frame(width: geo.size.width * CGFloat(score) / 100, height: 4)
                    }
                }
                .frame(height: 4)
            }
        }
        .padding(.top, 4)
    }
    
    // MARK: Hardware
    private var hardwareSection: some View {
        JamfDetailSection(title: "Hardware", icon: "cpu") {
            VStack(spacing: 4) {
                DetailRow(label: "Model", value: computer.hardware?.model ?? "—")
                DetailRow(label: "Chip", value: computer.isAppleSilicon ? "Apple Silicon" : "Intel")
                DetailRow(label: "RAM", value: computer.hardware?.ramGB ?? "—")
                DetailRow(label: "OS", value: computer.operatingSystem?.displayVersion ?? "—")
                DetailRow(label: "Build", value: computer.operatingSystem?.build ?? "—")
            }
        }
    }
    
    // MARK: User
    private var userSection: some View {
        JamfDetailSection(title: "User & Location", icon: "person.fill") {
            VStack(spacing: 4) {
                DetailRow(label: "User", value: computer.userAndLocation?.realname ?? computer.userAndLocation?.username ?? "—")
                DetailRow(label: "Email", value: computer.userAndLocation?.email ?? "—")
                DetailRow(label: "Department", value: computer.userAndLocation?.department ?? "—")
                DetailRow(label: "Building", value: computer.userAndLocation?.building ?? "—")
                DetailRow(label: "IP", value: computer.general?.lastIpAddress ?? "—")
            }
        }
    }
    
    // MARK: Management
    private var managementSection: some View {
        JamfDetailSection(title: "Management", icon: "gear") {
            VStack(spacing: 6) {
                SecurityRow(label: "MDM Capable", enabled: computer.isMDMCapable)
                SecurityRow(label: "Supervised", enabled: computer.isSupervised)
                DetailRow(label: "Jamf Binary", value: computer.general?.jamfBinaryVersion ?? "—")
                DetailRow(label: "Last Check-in", value: computer.lastCheckIn?.formatted(date: .abbreviated, time: .shortened) ?? "Never")
            }
        }
    }
    
    // MARK: Actions
    private var actionSection: some View {
        JamfDetailSection(title: "Actions", icon: "bolt.fill") {
            VStack(spacing: 8) {
                ActionButton(label: "Flush & Redeploy", icon: "arrow.triangle.2.circlepath", color: .blue) {
                    Task {
                        _ = await jamf.flushCommands(computer: computer)
                        await jamf.redeployWithTracking(computer: computer)
                    }
                }
                ActionButton(label: "Flush Pending Commands", icon: "xmark.bin", color: .orange) {
                    Task {
                        _ = await jamf.flushCommands(computer: computer)
                        await jamf.fetchCommandHistory(for: computer)
                    }
                }
                ActionButton(label: "Renew MDM Profile", icon: "arrow.triangle.2.circlepath.doc.on.clipboard", color: .purple) {
                    Task { await jamf.renewMDMProfile(computer: computer) }
                }
                ActionButton(label: "Open in Jamf Pro", icon: "safari", color: .accentColor) {
                    if let url = jamf.jamfProURL(for: computer) {
                        NSWorkspace.shared.open(url)
                    }
                }
                ActionButton(label: "Copy Serial", icon: "doc.on.doc", color: .secondary) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(computer.displaySerial, forType: .string)
                }
                
                // CA Cert warning for stale/inactive
                if computer.checkInStatus == .inactive || computer.checkInStatus == .stale {
                    caCertWarning
                }
            }
        }
    }
    
    private var caCertWarning: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 9)).foregroundColor(.orange)
                Text("May not receive MDM commands")
                    .font(.system(size: 9, weight: .bold)).foregroundColor(.orange)
            }
            Text("If the CA certificate expired, this machine can't communicate with Jamf. Run locally:\n\nsudo jamf manage\nsudo profiles renew -type enrollment")
                .font(.system(size: 9))
                .foregroundColor(.secondary)
                .padding(6)
                .background(Color.orange.opacity(0.06))
                .cornerRadius(4)
        }
        .padding(.top, 4)
    }
    
    // MARK: Command History
    private var commandHistorySection: some View {
        JamfDetailSection(title: "MDM Commands", icon: "terminal") {
            VStack(spacing: 6) {
                cmdHistoryHeader
                if jamf.commandHistoryLoading {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small).scaleEffect(0.7)
                        Text("Loading commands…").font(.system(size: 10)).foregroundColor(.secondary)
                    }
                } else if jamf.commandHistory.isEmpty {
                    Text("No command history available")
                        .font(.system(size: 10)).foregroundColor(.secondary)
                        .padding(.vertical, 4)
                } else {
                    cmdSummary
                    ForEach(jamf.commandHistory.prefix(20)) { cmd in
                        CommandHistoryRow(command: cmd)
                    }
                    if jamf.commandHistory.count > 20 {
                        Text("+ \(jamf.commandHistory.count - 20) more")
                            .font(.system(size: 9)).foregroundColor(.secondary)
                    }
                }
            }
        }
    }
    
    private var cmdHistoryHeader: some View {
        HStack {
            Spacer()
            Button {
                Task { await jamf.fetchCommandHistory(for: computer) }
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.clockwise").font(.system(size: 8))
                    Text("Refresh").font(.system(size: 9))
                }
            }
            .buttonStyle(.plain).foregroundColor(.accentColor)
        }
    }
    
    private var cmdSummary: some View {
        let pending = jamf.commandHistory.filter { $0.status == .pending }.count
        let completed = jamf.commandHistory.filter { $0.status == .acknowledged }.count
        let failed = jamf.commandHistory.filter { $0.status == .failed || $0.status == .error }.count
        
        return HStack(spacing: 10) {
            cmdCount(value: pending, label: "Pending", color: .orange)
            cmdCount(value: completed, label: "Done", color: .green)
            cmdCount(value: failed, label: "Failed", color: .red)
        }
        .padding(.vertical, 4)
    }
    
    private func cmdCount(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 1) {
            Text("\(value)").font(.system(size: 14, weight: .bold, design: .rounded)).foregroundColor(value > 0 ? color : .secondary)
            Text(label).font(.system(size: 8, weight: .medium)).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Context Menu
struct JamfContextMenu: View {
    let computer: JamfComputer
    let jamf: JamfService
    var onRunPolicy: ((JamfComputer) -> Void)? = nil
    
    var body: some View {
        Group {
            infoSection
            Divider()
            actionSection
            Divider()
            copySection
        }
    }
    
    private var infoSection: some View {
        Group {
            Text(computer.displayName).font(.headline)
            if !computer.displaySerial.isEmpty {
                Text("S/N: \(computer.displaySerial)").font(.subheadline)
            }
        }
    }
    
    private var actionSection: some View {
        Group {
            Button {
                Task { await jamf.redeployFramework(computer: computer) }
            } label: {
                Label("Redeploy Jamf Framework", systemImage: "arrow.triangle.2.circlepath")
            }
            
            Button {
                Task {
                    _ = await jamf.flushCommands(computer: computer)
                    await jamf.redeployFramework(computer: computer)
                }
            } label: {
                Label("Flush Commands & Redeploy", systemImage: "arrow.clockwise")
            }
            
            Divider()
            
            Button {
                Task { _ = await jamf.flushCommands(computer: computer) }
            } label: {
                Label("Flush Pending/Failed Commands", systemImage: "xmark.bin")
            }
            
            Button {
                Task { await jamf.sendBlankPush(computer: computer) }
            } label: {
                Label("Send Blank Push (Force Check-in)", systemImage: "bell.badge")
            }
            
            Button {
                Task { await jamf.renewMDMProfile(computer: computer) }
            } label: {
                Label("Renew MDM Profile", systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard")
            }
            
            if let onRunPolicy = onRunPolicy {
                Divider()
                Button {
                    onRunPolicy(computer)
                } label: {
                    Label("Run Policy…", systemImage: "play.circle")
                }
            }
            
            Divider()
            
            Button {
                if let url = jamf.jamfProURL(for: computer) {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Label("Open in Jamf Pro", systemImage: "safari")
            }
        }
    }
    
    private var copySection: some View {
        Group {
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(computer.displaySerial, forType: .string)
            } label: {
                Label("Copy Serial Number", systemImage: "doc.on.doc")
            }
            
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(computer.displayName, forType: .string)
            } label: {
                Label("Copy Computer Name", systemImage: "doc.on.doc")
            }
            
            if let ip = computer.general?.lastIpAddress, !ip.isEmpty {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(ip, forType: .string)
                } label: {
                    Label("Copy IP Address", systemImage: "network")
                }
            }
        }
    }
}

// MARK: - Security Overview Bar
struct JamfSecurityOverview: View {
    let summary: FleetSummary
    
    var body: some View {
        HStack(spacing: 12) {
            securityStat(label: "FileVault", on: summary.fileVaultEnabled, off: summary.fileVaultDisabled)
            miniDivider
            securityStat(label: "SIP", on: summary.sipEnabled, off: summary.sipDisabled)
            miniDivider
            securityStat(label: "Gatekeeper", on: summary.gatekeeperEnabled, off: summary.gatekeeperDisabled)
            miniDivider
            securityStat(label: "Firewall", on: summary.firewallEnabled, off: summary.firewallDisabled)
            miniDivider
            chipStat
            miniDivider
            orphanStat
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
    }
    
    private func securityStat(label: String, on: Int, off: Int) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 3) {
                Circle().fill(off > 0 ? Color.orange : Color.green).frame(width: 5, height: 5)
                Text(label).font(.system(size: 9, weight: .semibold)).foregroundColor(.secondary)
            }
            HStack(spacing: 2) {
                Text("\(on)").font(.system(size: 11, weight: .bold)).foregroundColor(.green)
                Text("/").font(.system(size: 9)).foregroundColor(.secondary)
                Text("\(on + off)").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    private var chipStat: some View {
        VStack(spacing: 2) {
            Text("Apple Silicon").font(.system(size: 9, weight: .semibold)).foregroundColor(.secondary)
            Text("\(summary.appleSilicon)").font(.system(size: 11, weight: .bold)).foregroundColor(.purple)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var orphanStat: some View {
        VStack(spacing: 2) {
            HStack(spacing: 3) {
                Circle().fill(summary.noAssignedUser > 0 ? Color.orange : Color.green).frame(width: 5, height: 5)
                Text("No User").font(.system(size: 9, weight: .semibold)).foregroundColor(.secondary)
            }
            Text("\(summary.noAssignedUser)").font(.system(size: 11, weight: .bold))
                .foregroundColor(summary.noAssignedUser > 0 ? .orange : .green)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var miniDivider: some View {
        Divider().frame(height: 24)
    }
}

// MARK: - Action Result Banner
struct JamfActionBanner: View {
    let result: JamfService.ActionResult
    let onDismiss: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(result.success ? .green : .red)
            VStack(alignment: .leading, spacing: 1) {
                Text(result.computerName).font(.system(size: 11, weight: .semibold))
                Text(result.message).font(.system(size: 10)).foregroundColor(.secondary)
            }
            Spacer()
            Button { onDismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundColor(.secondary)
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(result.success ? Color.green.opacity(0.08) : Color.red.opacity(0.08))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(result.success ? Color.green.opacity(0.2) : Color.red.opacity(0.2), lineWidth: 0.5))
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
}

// MARK: - Reusable Detail Components

struct JamfDetailSection<Content: View>: View {
    let title: String
    let icon: String
    let content: () -> Content
    
    init(title: String, icon: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 10)).foregroundColor(.secondary)
                Text(title).font(.system(size: 11, weight: .bold)).foregroundColor(.secondary).textCase(.uppercase).tracking(0.5)
            }
            content()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))
        .cornerRadius(8)
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack {
            Text(label).font(.system(size: 10, weight: .medium)).foregroundColor(.secondary).frame(width: 75, alignment: .leading)
            Text(value).font(.system(size: 10)).lineLimit(1)
            Spacer()
        }
    }
}

struct SecurityRow: View {
    let label: String
    let enabled: Bool?
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: iconName).font(.system(size: 10)).foregroundColor(iconColor)
            Text(label).font(.system(size: 10, weight: .medium))
            Spacer()
            Text(statusText).font(.system(size: 9, weight: .semibold)).foregroundColor(iconColor)
        }
    }
    private var iconName: String {
        switch enabled {
        case true: return "checkmark.shield.fill"
        case false: return "xmark.shield.fill"
        case nil: return "questionmark.diamond"
        }
    }
    private var iconColor: Color {
        switch enabled {
        case true: return .green
        case false: return .red
        case nil: return .gray
        }
    }
    private var statusText: String {
        switch enabled {
        case true: return "Enabled"
        case false: return "Disabled"
        case nil: return "Unknown"
        }
    }
}

struct StatusBadge: View {
    let status: JamfComputer.CheckInStatus
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(status.rawValue).font(.system(size: 10, weight: .medium)).foregroundColor(color)
        }
        .padding(.horizontal, 8).padding(.vertical, 3)
        .background(color.opacity(0.1)).cornerRadius(4)
    }
    private var color: Color {
        switch status {
        case .active: return .green; case .recent: return .blue; case .stale: return .orange
        case .inactive: return .red; case .unknown: return .gray
        }
    }
}

struct ActionButton: View {
    let label: String
    let icon: String
    let color: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 10))
                Text(label).font(.system(size: 11, weight: .medium))
                Spacer()
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(color.opacity(0.08))
            .foregroundColor(color)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }
}

struct CommandHistoryRow: View {
    let command: JamfMDMCommand
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: command.status.icon)
                .font(.system(size: 9))
                .foregroundColor(command.status.color)
                .frame(width: 14)
            
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(command.displayType)
                        .font(.system(size: 10, weight: .medium))
                        .lineLimit(1)
                    Text(command.status.rawValue)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(command.status.color)
                        .padding(.horizontal, 4).padding(.vertical, 1)
                        .background(command.status.color.opacity(0.1))
                        .cornerRadius(3)
                }
                HStack(spacing: 6) {
                    Text(command.dateSentFormatted)
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundColor(.secondary)
                    if let dur = command.duration {
                        Text("→ \(dur)")
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundColor(.green)
                    }
                }
            }
            Spacer()
        }
        .padding(.vertical, 3).padding(.horizontal, 6)
        .background(rowBG)
        .cornerRadius(4)
    }
    
    private var rowBG: Color {
        switch command.status {
        case .pending: return Color.orange.opacity(0.04)
        case .failed, .error: return Color.red.opacity(0.04)
        default: return Color.clear
        }
    }
}

// MARK: - Bulk Progress Bar
struct JamfBulkProgressBar: View {
    let progress: JamfService.BulkProgress
    
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.7)
                Text("Processing: \(progress.currentName)")
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                Spacer()
                Text("\(progress.completed)/\(progress.total)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                HStack(spacing: 4) {
                    Circle().fill(Color.green).frame(width: 5, height: 5)
                    Text("\(progress.succeeded)").font(.system(size: 10, weight: .bold)).foregroundColor(.green)
                    Circle().fill(Color.red).frame(width: 5, height: 5)
                    Text("\(progress.failed)").font(.system(size: 10, weight: .bold)).foregroundColor(.red)
                }
            }
            ProgressView(value: progress.progress)
                .progressViewStyle(.linear)
                .tint(.accentColor)
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.accentColor.opacity(0.04))
    }
}

// MARK: - Policy Picker Sheet
struct JamfPolicyPicker: View {
    @ObservedObject var jamf: JamfService
    @Binding var searchText: String
    let onSelect: (JamfPolicy) -> Void
    let onCancel: () -> Void
    @State private var filterSelfService = false
    @State private var filterEnabled = true
    
    private var filteredPolicies: [JamfPolicy] {
        var result = jamf.policies
        if filterEnabled { result = result.filter { $0.enabled } }
        if filterSelfService { result = result.filter { $0.isSelfService } }
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            result = result.filter {
                $0.name.lowercased().contains(q) ||
                $0.category.lowercased().contains(q) ||
                String($0.id).contains(q)
            }
        }
        return result
    }
    
    var body: some View {
        VStack(spacing: 0) {
            pickerHeader
            Divider()
            filterRow
            Divider()
            policyList
        }
        .frame(width: 560, height: 500)
    }
    
    private var pickerHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Select Policy").font(.system(size: 15, weight: .bold))
                Text("Choose a policy to trigger on selected computers")
                    .font(.system(size: 11)).foregroundColor(.secondary)
            }
            Spacer()
            if jamf.policiesLoading {
                ProgressView().controlSize(.small)
                Text("Loading…").font(.system(size: 11)).foregroundColor(.secondary)
            }
            Button("Cancel") { onCancel() }.keyboardShortcut(.escape)
        }
        .padding(16)
    }
    
    private var filterRow: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundColor(.secondary)
                TextField("Search policies…", text: $searchText).textFieldStyle(.plain).font(.system(size: 12))
            }
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(Color(nsColor: .textBackgroundColor)).cornerRadius(6)
            
            Toggle("Self Service", isOn: $filterSelfService).controlSize(.small).toggleStyle(.switch)
            Toggle("Enabled", isOn: $filterEnabled).controlSize(.small).toggleStyle(.switch)
            
            Text("\(filteredPolicies.count) policies").font(.system(size: 10)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }
    
    private var policyList: some View {
        VStack(spacing: 0) {
            // Show any errors from loading
            if let lastError = jamf.actionLog.last(where: { $0.computerName == "Policies" && !$0.success }) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundColor(.orange)
                    Text(lastError.message).font(.system(size: 10)).foregroundColor(.secondary).lineLimit(2)
                    Spacer()
                    Button("Retry") { Task { await jamf.fetchPolicies() } }
                        .font(.system(size: 10)).buttonStyle(.borderless)
                }
                .padding(.horizontal, 16).padding(.vertical, 6)
                .background(Color.orange.opacity(0.06))
            }
            
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(filteredPolicies) { policy in
                        JamfPolicyRow(policy: policy, onSelect: onSelect, jamf: jamf)
                    }
                    if filteredPolicies.isEmpty && !jamf.policiesLoading {
                        VStack(spacing: 8) {
                            Image(systemName: "doc.questionmark").font(.system(size: 24)).foregroundColor(.secondary.opacity(0.4))
                            Text("No policies found").font(.system(size: 13)).foregroundColor(.secondary)
                            Text("Make sure your API client has 'Read Policies' permission").font(.system(size: 10)).foregroundColor(.secondary.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity).padding(.top, 40)
                    }
                }.padding(4)
            }
        }
    }
}

struct JamfPolicyRow: View {
    let policy: JamfPolicy
    let onSelect: (JamfPolicy) -> Void
    var jamf: JamfService? = nil
    @State private var isHovered = false
    @State private var detailLoaded = false
    
    var body: some View {
        HStack(spacing: 10) {
            policyIcon
            policyInfo
            Spacer()
            policyActions
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(isHovered ? Color(nsColor: .selectedContentBackgroundColor).opacity(0.05) : Color.clear)
        .cornerRadius(4)
        .onHover { isHovered = $0 }
        .onAppear {
            if !detailLoaded, let jamf = jamf {
                detailLoaded = true
                Task { await jamf.fetchPolicyDetail(id: policy.id) }
            }
        }
    }
    
    private var policyIcon: some View {
        Image(systemName: policy.isSelfService ? "person.crop.square" : "gearshape")
            .font(.system(size: 14))
            .foregroundColor(policy.isSelfService ? .purple : .accentColor)
            .frame(width: 24)
    }
    
    private var policyInfo: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Text(policy.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                if !policy.enabled {
                    Text("DISABLED").font(.system(size: 8, weight: .bold))
                        .foregroundColor(.red).padding(.horizontal, 4).padding(.vertical, 1)
                        .background(Color.red.opacity(0.1)).cornerRadius(3)
                }
            }
            HStack(spacing: 8) {
                Text("ID: \(policy.id)").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary)
                Text(policy.category).font(.system(size: 9)).foregroundColor(.secondary)
                if !policy.customTrigger.isEmpty {
                    Text("trigger: \(policy.customTrigger)").font(.system(size: 9, design: .monospaced)).foregroundColor(.orange)
                }
                if policy.isSelfService {
                    Text("Self Service").font(.system(size: 9, weight: .medium)).foregroundColor(.purple)
                }
            }
        }
    }
    
    private var policyActions: some View {
        HStack(spacing: 6) {
            if policy.isSelfService {
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(policy.selfServiceURL, forType: .string)
                } label: {
                    Image(systemName: "link")
                        .font(.system(size: 10)).foregroundColor(.secondary)
                        .padding(4).background(Color(nsColor: .controlBackgroundColor)).cornerRadius(4)
                }
                .buttonStyle(.plain)
                .help("Copy Self Service URL: \(policy.selfServiceURL)")
            }
            
            Button { onSelect(policy) } label: {
                Text("Run").font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 12).padding(.vertical, 4)
                    .background(Color.accentColor).foregroundColor(.white).cornerRadius(6)
            }.buttonStyle(.plain)
        }
    }
}

// MARK: - Action Log Panel
struct JamfActionLogPanel: View {
    let log: [JamfService.ActionResult]
    let onClear: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            logHeader
            Divider()
            logBody
        }
        .frame(width: 280)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
    }
    
    private var logHeader: some View {
        HStack {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 11)).foregroundColor(.purple)
            Text("Action Log")
                .font(.system(size: 13, weight: .bold))
            Spacer()
            logSummary
            Button { onClear() } label: {
                Image(systemName: "trash")
                    .font(.system(size: 10)).foregroundColor(.secondary)
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
    }
    
    private var logSummary: some View {
        let s = log.filter(\.success).count
        let f = log.count - s
        return HStack(spacing: 4) {
            Text("\(s)").font(.system(size: 10, weight: .bold)).foregroundColor(.green)
            Text("/").font(.system(size: 9)).foregroundColor(.secondary)
            Text("\(f)").font(.system(size: 10, weight: .bold)).foregroundColor(f > 0 ? .red : .secondary)
        }
    }
    
    private var logBody: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                ForEach(log.reversed()) { entry in
                    logRow(entry)
                }
            }.padding(4)
        }
    }
    
    private func logRow(_ entry: JamfService.ActionResult) -> some View {
        HStack(spacing: 6) {
            Image(systemName: entry.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 9))
                .foregroundColor(entry.success ? .green : .red)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.computerName)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
                Text(entry.message)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                .font(.system(size: 8, design: .monospaced))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Color(nsColor: .controlBackgroundColor).opacity(entry.success ? 0.2 : 0.4))
        .cornerRadius(4)
    }
}

// MARK: - ABM Credentials Popover
struct ABMCredentialsPopover: View {
    @ObservedObject var abm: ABMService
    @ObservedObject var jamf: JamfService
    @Binding var showPopover: Bool
    @State private var showKey = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerRow
            
            if abm.isAuthenticated {
                connectedView
            } else {
                credentialFields
            }
            
            if let err = abm.error {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 10)).foregroundColor(.red)
                    Text(err).font(.system(size: 10)).foregroundColor(.red)
                }
            }
            
            actionButtons
        }
        .padding(16)
        .frame(width: 400)
    }
    
    private var headerRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "applelogo").font(.system(size: 16)).foregroundColor(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("Apple Business Manager").font(.system(size: 14, weight: .bold))
                Text("Warranty & AppleCare coverage lookup").font(.system(size: 10)).foregroundColor(.secondary)
            }
            Spacer()
            if abm.isAuthenticated {
                HStack(spacing: 3) {
                    Circle().fill(Color.green).frame(width: 6, height: 6)
                    Text("Connected").font(.system(size: 10, weight: .medium)).foregroundColor(.green)
                }
            }
        }
    }
    
    private var connectedView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.shield.fill").foregroundColor(.green)
                Text("\(abm.deviceCache.count) devices cached").font(.system(size: 11))
            }
            
            if !jamf.computers.isEmpty {
                Button {
                    let serials = jamf.computers.map(\.displaySerial).filter { !$0.isEmpty }
                    Task { await abm.lookupFleet(serials: serials) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 10))
                        Text("Sync Fleet Warranties (\(jamf.computers.count) devices)").font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Color.accentColor).foregroundColor(.white).cornerRadius(6)
                }
                .buttonStyle(.plain)
                .disabled(abm.isLoading || jamf.isLoading)
                
                if abm.deviceCache.count > 0 {
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Push warranty data to Jamf Extension Attributes so it shows in inventory even for offline Macs.")
                            .font(.system(size: 9)).foregroundColor(.secondary)
                        
                        Text("Auto-creates 3 EAs if they don't exist: \"Warranty Status\", \"AppleCare Coverage\", \"Warranty Expiration\"")
                            .font(.system(size: 9)).foregroundColor(.secondary.opacity(0.7))
                        
                        Button {
                            Task {
                                await jamf.syncWarrantyEAs(computers: jamf.computers, deviceCache: abm.deviceCache)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.up").font(.system(size: 10))
                                Text("Push to Jamf EAs (\(abm.deviceCache.count) devices)").font(.system(size: 11, weight: .medium))
                            }
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Color.green).foregroundColor(.white).cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                        .disabled(abm.isLoading || jamf.isLoading || jamf.bulkProgress?.isRunning == true)
                    }
                }
            }
            
            if abm.isLoading {
                ProgressView(value: abm.progress)
                    .progressViewStyle(.linear)
                Text(abm.statusMessage).font(.system(size: 9)).foregroundColor(.secondary)
            }
            
            if let bp = jamf.bulkProgress, bp.isRunning {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        ProgressView().controlSize(.small)
                        Text("Writing EAs: \(bp.completed)/\(bp.total)")
                            .font(.system(size: 10, weight: .medium))
                    }
                    ProgressView(value: bp.progress)
                        .progressViewStyle(.linear)
                    Text("\(bp.currentName) — \(bp.succeeded) ✓  \(bp.failed) ✗")
                        .font(.system(size: 9)).foregroundColor(.secondary)
                }
            } else if let bp = jamf.bulkProgress, !bp.isRunning && bp.total > 0 && bp.succeeded > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 10)).foregroundColor(.green)
                    Text("EA sync complete: \(bp.succeeded) updated, \(bp.failed) failed")
                        .font(.system(size: 10)).foregroundColor(.green)
                }
            }
        }
    }
    
    private var credentialFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("From ABM: Settings → API Integrations → Generate Key")
                .font(.system(size: 9)).foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Client ID").font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
                TextField("BUSINESSAPI.xxxx-xxxx-xxxx", text: $abm.credentials.clientID)
                    .textFieldStyle(.roundedBorder).font(.system(size: 11))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Key ID").font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
                TextField("xxxx-xxxx-xxxx-xxxx", text: $abm.credentials.keyID)
                    .textFieldStyle(.roundedBorder).font(.system(size: 11))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Private Key (PEM)").font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
                    Spacer()
                    Button(showKey ? "Hide" : "Show") { showKey.toggle() }
                        .font(.system(size: 9)).buttonStyle(.borderless)
                }
                if showKey {
                    TextEditor(text: $abm.credentials.privateKey)
                        .font(.system(size: 9, design: .monospaced))
                        .frame(height: 100)
                        .border(Color(nsColor: .separatorColor), width: 0.5)
                    Text("Paste the full PEM including BEGIN/END lines")
                        .font(.system(size: 8)).foregroundColor(.secondary)
                } else {
                    SecureField("Paste PEM key here", text: $abm.credentials.privateKey)
                        .textFieldStyle(.roundedBorder).font(.system(size: 11))
                }
            }
        }
    }
    
    private var actionButtons: some View {
        HStack {
            if abm.isAuthenticated {
                Button("Disconnect") {
                    abm.disconnect()
                }
                .font(.system(size: 11))
                .foregroundColor(.red)
            }
            Spacer()
            Button("Close") { showPopover = false }
                .font(.system(size: 11))
            if !abm.isAuthenticated {
                Button {
                    Task { await abm.authenticate() }
                } label: {
                    Text("Connect").font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 14).padding(.vertical, 5)
                        .background(abm.credentials.isValid ? Color.accentColor : Color.gray)
                        .foregroundColor(.white).cornerRadius(6)
                }
                .buttonStyle(.plain)
                .disabled(!abm.credentials.isValid || abm.isLoading)
            }
        }
    }
}
