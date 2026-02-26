import SwiftUI

// MARK: - Sort Order
enum JamfSortOrder: String, CaseIterable {
    case name = "Name"
    case lastCheckIn = "Last Check-in"
    case os = "OS Version"
    case model = "Model"
    case user = "User"
}

// MARK: - Main View
struct JamfFleetView: View {
    @StateObject private var jamf = JamfService()
    @StateObject private var abm = ABMService()
    @State private var showCredentials = true
    @State private var showABMCredentials = false
    @State private var searchText = ""
    @State private var filterYear: Int? = nil
    @State private var filterStatus: JamfComputer.CheckInStatus? = nil
    @State private var filterOS: String? = nil
    @State private var sortOrder = JamfSortOrder.name
    @State private var sortAscending = true
    @State private var selectedComputerID: String? = nil
    @State private var showSecretField = false
    @State private var selectedIDs: Set<String> = []
    @State private var showBulkConfirm = false
    @State private var bulkAction: BulkAction = .flushAndRedeploy
    @State private var showActionLog = false
    @State private var showPolicyPicker = false
    @State private var policySearchText = ""
    @State private var selectedPolicy: JamfPolicy? = nil
    @State private var policyMode: PolicyMode = .bulk
    
    enum BulkAction: String {
        case flushAndRedeploy = "Flush & Redeploy"
        case flushOnly = "Flush Commands Only"
        case redeployOnly = "Redeploy Only"
    }
    
    enum PolicyMode {
        case single(JamfComputer)
        case bulk
    }
    
    var body: some View {
        VStack(spacing: 0) {
            JamfHeaderBar(jamf: jamf, abm: abm, showCredentials: $showCredentials, showABMCredentials: $showABMCredentials)
            mainContent
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showPolicyPicker) {
            JamfPolicyPicker(
                jamf: jamf,
                searchText: $policySearchText,
                onSelect: { policy in
                    showPolicyPicker = false
                    switch policyMode {
                    case .single(let computer):
                        Task { await jamf.runPolicy(policy, on: computer) }
                    case .bulk:
                        Task {
                            await jamf.bulkRunPolicy(policy, on: selectedComputers)
                            showActionLog = true
                            selectedComputerID = nil
                        }
                    }
                },
                onCancel: { showPolicyPicker = false }
            )
        }
    }
    
    @ViewBuilder
    private var mainContent: some View {
        if !jamf.isAuthenticated && jamf.computers.isEmpty {
            if showCredentials {
                JamfCredentialsPanel(jamf: jamf, showCredentials: $showCredentials, showSecretField: $showSecretField)
            } else {
                JamfEmptyState(showCredentials: $showCredentials)
            }
        } else {
            HSplitView {
                VStack(spacing: 0) {
                    if !jamf.computers.isEmpty {
                        JamfSummaryBar(summary: jamf.fleetSummary)
                        JamfSecurityOverview(summary: jamf.fleetSummary)
                    }
                    if let bp = jamf.bulkProgress, bp.isRunning {
                        JamfBulkProgressBar(progress: bp)
                    }
                    if let result = jamf.actionResult {
                        JamfActionBanner(result: result) { jamf.actionResult = nil }
                    }
                    if !selectedIDs.isEmpty {
                        bulkToolbar
                    }
                    if jamf.isLoading {
                        JamfLoadingBar(progress: jamf.progress, message: jamf.statusMessage)
                    }
                    if !jamf.computers.isEmpty {
                        JamfFilterBar(
                            searchText: $searchText,
                            filterYear: $filterYear,
                            filterStatus: $filterStatus,
                            filterOS: $filterOS,
                            sortOrder: $sortOrder,
                            sortAscending: $sortAscending,
                            availableYears: jamf.fleetSummary.availableYears,
                            availableOSVersions: jamf.fleetSummary.availableOSVersions,
                            filteredCount: filteredComputers.count,
                            totalCount: jamf.computers.count,
                            onExport: exportCSV
                        )
                    }
                    JamfComputerTable(computers: filteredComputers, selectedID: $selectedComputerID, selectedIDs: $selectedIDs, isLoading: jamf.isLoading, jamf: jamf, abm: abm) { computer in
                        policyMode = .single(computer)
                        if jamf.policies.isEmpty { Task { await jamf.fetchPolicies() } }
                        showPolicyPicker = true
                    }
                }.frame(maxHeight: .infinity)
                
                if let selID = selectedComputerID, let comp = jamf.computers.first(where: { $0.computerId == selID }) {
                    JamfComputerDetail(computer: comp, jamf: jamf, abm: abm)
                } else if showActionLog && !jamf.actionLog.isEmpty {
                    JamfActionLogPanel(log: jamf.actionLog, onClear: { jamf.clearLog(); showActionLog = false })
                }
            }
        }
    }
    
    var filteredComputers: [JamfComputer] {
        var result = jamf.computers
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            result = result.filter { c in
                let name = c.displayName.lowercased()
                let serial = c.displaySerial.lowercased()
                let model = (c.hardware?.model ?? "").lowercased()
                let user = (c.userAndLocation?.realname ?? "").lowercased()
                let dept = (c.userAndLocation?.department ?? "").lowercased()
                let ip = (c.general?.lastIpAddress ?? "").lowercased()
                let osv = (c.operatingSystem?.version ?? "").lowercased()
                return name.contains(q) || serial.contains(q) || model.contains(q) || user.contains(q) || dept.contains(q) || ip.contains(q) || osv.contains(q)
            }
        }
        if let year = filterYear {
            result = result.filter { $0.lastCheckInYear == year }
        }
        if let status = filterStatus {
            result = result.filter { $0.checkInStatus == status }
        }
        if let os = filterOS {
            result = result.filter { $0.operatingSystem?.version == os }
        }
        result.sort { a, b in
            let cmp: Bool
            switch sortOrder {
            case .name: cmp = a.displayName < b.displayName
            case .lastCheckIn: cmp = (a.lastCheckIn ?? .distantPast) > (b.lastCheckIn ?? .distantPast)
            case .os: cmp = (a.operatingSystem?.version ?? "") > (b.operatingSystem?.version ?? "")
            case .model: cmp = (a.hardware?.model ?? "") < (b.hardware?.model ?? "")
            case .user: cmp = (a.userAndLocation?.realname ?? "") < (b.userAndLocation?.realname ?? "")
            }
            return sortAscending ? cmp : !cmp
        }
        return result
    }
    
    // MARK: - Bulk Toolbar
    private var bulkToolbar: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 12)).foregroundColor(.accentColor)
            Text("\(selectedIDs.count) selected")
                .font(.system(size: 12, weight: .semibold))
            
            Divider().frame(height: 20)
            
            Button {
                bulkAction = .flushAndRedeploy
                showBulkConfirm = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 9))
                    Text("Flush & Redeploy").font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.blue.opacity(0.1)).foregroundColor(.blue).cornerRadius(6)
            }.buttonStyle(.plain)
            
            Button {
                bulkAction = .flushOnly
                showBulkConfirm = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "xmark.bin").font(.system(size: 9))
                    Text("Flush Only").font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.orange.opacity(0.1)).foregroundColor(.orange).cornerRadius(6)
            }.buttonStyle(.plain)
            
            Button {
                Task { await jamf.bulkBlankPush(computers: selectedComputers) }
                showActionLog = true
                selectedComputerID = nil
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "bell.badge").font(.system(size: 9))
                    Text("Blank Push").font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.green.opacity(0.1)).foregroundColor(.green).cornerRadius(6)
            }.buttonStyle(.plain)
            
            Button {
                policyMode = .bulk
                if jamf.policies.isEmpty {
                    Task { await jamf.fetchPolicies() }
                }
                showPolicyPicker = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "play.circle").font(.system(size: 9))
                    Text("Run Policy").font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Color.purple.opacity(0.1)).foregroundColor(.purple).cornerRadius(6)
            }.buttonStyle(.plain)
            
            Divider().frame(height: 20)
            
            Button {
                selectedIDs = Set(filteredComputers.map(\.computerId))
            } label: {
                Text("Select All (\(filteredComputers.count))").font(.system(size: 10, weight: .medium))
            }.buttonStyle(.plain)
            
            Button {
                selectedIDs = []
            } label: {
                Text("Deselect All").font(.system(size: 10, weight: .medium)).foregroundColor(.red)
            }.buttonStyle(.plain)
            
            if !jamf.actionLog.isEmpty {
                Button {
                    showActionLog.toggle()
                    selectedComputerID = nil
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "list.bullet.rectangle").font(.system(size: 9))
                        Text("Log (\(jamf.actionLog.count))").font(.system(size: 10, weight: .medium))
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.purple.opacity(0.1)).foregroundColor(.purple).cornerRadius(5)
                }.buttonStyle(.plain)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.accentColor.opacity(0.04))
        .alert("Confirm Bulk Action", isPresented: $showBulkConfirm) {
            Button("Cancel", role: .cancel) {}
            Button(bulkAction.rawValue, role: .destructive) { executeBulk() }
        } message: {
            let names = selectedComputers.prefix(3).map(\.displayName).joined(separator: ", ")
            let extra = selectedIDs.count > 3 ? " and \(selectedIDs.count - 3) more" : ""
            Text("\(bulkAction.rawValue) on \(selectedIDs.count) computers?\n\n\(names)\(extra)\n\nNote: Computers with expired CA certs that haven't checked in cannot receive MDM commands remotely. Those machines need local intervention (sudo jamf manage).")
        }
    }
    
    private var selectedComputers: [JamfComputer] {
        jamf.computers.filter { selectedIDs.contains($0.computerId) }
    }
    
    private func executeBulk() {
        let targets = selectedComputers
        Task {
            switch bulkAction {
            case .flushAndRedeploy:
                await jamf.bulkFlushAndRedeploy(computers: targets, flushFirst: true)
            case .flushOnly:
                await jamf.bulkFlushOnly(computers: targets)
            case .redeployOnly:
                await jamf.bulkFlushAndRedeploy(computers: targets, flushFirst: false)
            }
            showActionLog = true
            selectedComputerID = nil
        }
    }
    
    private func exportCSV() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        panel.nameFieldStringValue = "jamf_fleet_\(df.string(from: Date())).csv"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            var csv = "Name,Serial,OS,Model,User,Department,Last Check-in,Status,IP\n"
            for c in filteredComputers {
                let ci = c.lastCheckIn?.formatted(date: .abbreviated, time: .shortened) ?? "Never"
                let row = [c.displayName, c.displaySerial, c.operatingSystem?.displayVersion ?? "",
                           c.hardware?.model ?? "", c.userAndLocation?.realname ?? "",
                           c.userAndLocation?.department ?? "", ci, c.checkInStatus.rawValue,
                           c.general?.lastIpAddress ?? ""]
                csv += row.map { "\"\($0)\"" }.joined(separator: ",") + "\n"
            }
            try? csv.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - Header Bar
struct JamfHeaderBar: View {
    @ObservedObject var jamf: JamfService
    @ObservedObject var abm: ABMService
    @Binding var showCredentials: Bool
    @Binding var showABMCredentials: Bool
    
    var body: some View {
        ZStack {
            headerBG
            HStack {
                leftSide
                Spacer()
                rightSide
            }
            .padding(.horizontal, 24)
        }
    }
    
    private var headerBG: some View {
        let c1 = jamf.isAuthenticated ? Color.blue.opacity(0.06) : Color(nsColor: .controlBackgroundColor).opacity(0.3)
        let c2 = Color(nsColor: .windowBackgroundColor)
        return LinearGradient(colors: [c1, c2], startPoint: .top, endPoint: .bottom).frame(height: 100)
    }
    
    private var leftSide: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                iconSquare
                titleBlock
            }
            statusText
        }
    }
    
    private var iconSquare: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [.blue, .blue.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                .frame(width: 36, height: 36)
            Image(systemName: "desktopcomputer").font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
        }
    }
    
    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Jamf Fleet").font(.system(size: 24, weight: .bold))
            if jamf.isAuthenticated {
                Text(jamf.credentials.normalizedURL).font(.system(size: 11)).foregroundColor(.secondary)
            }
        }
    }
    
    @ViewBuilder
    private var statusText: some View {
        if !jamf.statusMessage.isEmpty {
            Text(jamf.statusMessage).font(.system(size: 10)).foregroundColor(.secondary)
        }
    }
    
    @ViewBuilder
    private var rightSide: some View {
        if jamf.isAuthenticated {
            HStack(spacing: 8) {
                abmBtn
                connBadge
                refreshBtn
                gearBtn
            }
        } else {
            cfgBtn
        }
    }
    
    private var connBadge: some View {
        HStack(spacing: 4) {
            Circle().fill(Color.green).frame(width: 6, height: 6)
            Text("Connected").font(.system(size: 10, weight: .medium)).foregroundColor(.green)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Color.green.opacity(0.08)).cornerRadius(6)
    }
    
    private var refreshBtn: some View {
        Button { Task { await jamf.fetchComputers() } } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.clockwise").font(.system(size: 10))
                Text("Refresh").font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(Color.accentColor).foregroundColor(.white).cornerRadius(8)
        }
        .buttonStyle(.plain).disabled(jamf.isLoading)
    }
    
    private var gearBtn: some View {
        Button { showCredentials.toggle() } label: {
            Image(systemName: "gearshape").font(.system(size: 12)).padding(7)
                .background(Color(nsColor: .controlBackgroundColor)).cornerRadius(6)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showCredentials) {
            JamfCredentialsPopover(jamf: jamf, showCredentials: $showCredentials)
        }
    }
    
    private var cfgBtn: some View {
        Button { showCredentials = true } label: {
            HStack(spacing: 4) {
                Image(systemName: "key.fill").font(.system(size: 10))
                Text("Configure").font(.system(size: 12, weight: .semibold))
            }
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(Color.accentColor).foregroundColor(.white).cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
    
    private var abmBtn: some View {
        Button { showABMCredentials.toggle() } label: {
            HStack(spacing: 4) {
                Image(systemName: "applelogo").font(.system(size: 10))
                Text(abm.isAuthenticated ? "ABM" : "ABM Setup")
                    .font(.system(size: 10, weight: .medium))
                if abm.isAuthenticated {
                    Circle().fill(Color.green).frame(width: 5, height: 5)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(abm.isAuthenticated ? Color.green.opacity(0.08) : Color(nsColor: .controlBackgroundColor))
            .foregroundColor(abm.isAuthenticated ? .green : .secondary)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showABMCredentials) {
            ABMCredentialsPopover(abm: abm, jamf: jamf, showPopover: $showABMCredentials)
        }
    }
}

// MARK: - Credentials Panel
struct JamfCredentialsPanel: View {
    @ObservedObject var jamf: JamfService
    @Binding var showCredentials: Bool
    @Binding var showSecretField: Bool
    
    var body: some View {
        VStack { Spacer(); innerContent; Spacer() }
    }
    
    private var innerContent: some View {
        VStack(spacing: 20) {
            iconArea
            titleArea
            fieldsArea
            errorArea
            connectBtn
            Text("Credentials are stored securely in your Mac's Keychain")
                .font(.system(size: 10)).foregroundColor(.secondary.opacity(0.7))
        }
    }
    
    private var iconArea: some View {
        ZStack {
            Circle().fill(Color.blue.opacity(0.08)).frame(width: 80, height: 80)
            Image(systemName: "key.fill").font(.system(size: 32)).foregroundColor(.blue.opacity(0.5))
        }
    }
    
    private var titleArea: some View {
        VStack(spacing: 4) {
            Text("Connect to Jamf Pro").font(.system(size: 20, weight: .bold))
            Text("Enter your API client credentials to view fleet status").font(.system(size: 13)).foregroundColor(.secondary)
        }
    }
    
    private var fieldsArea: some View {
        VStack(spacing: 10) {
            JamfCredentialField(label: "Server URL", placeholder: "https://yourcompany.jamfcloud.com", text: $jamf.credentials.serverURL, isSecure: false)
            JamfCredentialField(label: "Client ID", placeholder: "your-client-id", text: $jamf.credentials.clientID, isSecure: false)
            JamfCredentialField(label: "Client Secret", placeholder: "your-client-secret", text: $jamf.credentials.clientSecret, isSecure: !showSecretField)
            HStack { Spacer(); Toggle("Show secret", isOn: $showSecretField).controlSize(.small).toggleStyle(.switch) }
        }
        .frame(width: 400)
    }
    
    @ViewBuilder
    private var errorArea: some View {
        if let err = jamf.error {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11))
                Text(err).font(.system(size: 11))
            }
            .foregroundColor(.red).padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color.red.opacity(0.08)).cornerRadius(8)
        }
    }
    
    private var connectBtn: some View {
        Button {
            Task {
                await jamf.authenticate()
                if jamf.isAuthenticated { showCredentials = false; await jamf.fetchComputers() }
            }
        } label: {
            HStack(spacing: 6) {
                if jamf.isLoading { ProgressView().controlSize(.small).scaleEffect(0.8) }
                Text(jamf.isLoading ? "Connecting…" : "Connect & Scan").font(.system(size: 14, weight: .semibold))
            }
            .frame(width: 200).padding(.vertical, 10)
            .background(jamf.credentials.isValid ? Color.accentColor : Color.gray)
            .foregroundColor(.white).cornerRadius(10)
        }
        .buttonStyle(.plain).disabled(!jamf.credentials.isValid || jamf.isLoading)
    }
}

// MARK: - Credentials Popover
struct JamfCredentialsPopover: View {
    @ObservedObject var jamf: JamfService
    @Binding var showCredentials: Bool
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Jamf Pro Credentials").font(.system(size: 14, weight: .bold))
            fields
            buttons
        }
        .padding(16).frame(width: 400)
    }
    
    private var fields: some View {
        VStack(spacing: 8) {
            JamfCredentialField(label: "Server", placeholder: "https://yourcompany.jamfcloud.com", text: $jamf.credentials.serverURL, isSecure: false)
            JamfCredentialField(label: "Client ID", placeholder: "client-id", text: $jamf.credentials.clientID, isSecure: false)
            JamfCredentialField(label: "Secret", placeholder: "client-secret", text: $jamf.credentials.clientSecret, isSecure: true)
        }
    }
    
    private var buttons: some View {
        HStack(spacing: 8) {
            Button("Disconnect") { jamf.disconnect(); showCredentials = false }.foregroundColor(.red)
            Spacer()
            Button("Clear All") { jamf.clearCredentials(); showCredentials = false }.foregroundColor(.orange)
            Button("Save & Reconnect") {
                Task { await jamf.authenticate(); if jamf.isAuthenticated { showCredentials = false; await jamf.fetchComputers() } }
            }.buttonStyle(.borderedProminent).disabled(!jamf.credentials.isValid)
        }
    }
}

// MARK: - Empty State
struct JamfEmptyState: View {
    @Binding var showCredentials: Bool
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle().fill(Color.blue.opacity(0.06)).frame(width: 100, height: 100)
                Image(systemName: "desktopcomputer").font(.system(size: 40)).foregroundColor(.blue.opacity(0.4))
            }
            Text("Jamf Fleet Manager").font(.system(size: 18, weight: .bold))
            Text("View all Mac computers checking in to your\nJamf Pro instance with real-time status.")
                .font(.system(size: 13)).foregroundColor(.secondary).multilineTextAlignment(.center)
            Button("Configure Credentials") { showCredentials = true }.buttonStyle(.borderedProminent)
            Spacer()
        }
    }
}

// MARK: - Summary Bar
struct JamfSummaryBar: View {
    let summary: FleetSummary
    var body: some View {
        HStack(spacing: 0) {
            FleetStatCard(value: "\(summary.total)", label: "Total", color: .primary)
            Divider().frame(height: 32)
            FleetStatCard(value: "\(summary.active)", label: "Active (24h)", color: .green)
            Divider().frame(height: 32)
            FleetStatCard(value: "\(summary.recent)", label: "Recent (7d)", color: .blue)
            Divider().frame(height: 32)
            FleetStatCard(value: "\(summary.stale)", label: "Stale (30d)", color: .orange)
            Divider().frame(height: 32)
            FleetStatCard(value: "\(summary.inactive)", label: "Inactive (30d+)", color: .red)
        }
        .padding(.vertical, 10).background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }
}

// MARK: - Loading Bar
struct JamfLoadingBar: View {
    let progress: Double
    let message: String
    var body: some View {
        VStack(spacing: 4) {
            ProgressView(value: progress).progressViewStyle(.linear).tint(.accentColor)
            Text(message).font(.system(size: 10)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 24).padding(.vertical, 6)
    }
}

// MARK: - Filter Bar
struct JamfFilterBar: View {
    @Binding var searchText: String
    @Binding var filterYear: Int?
    @Binding var filterStatus: JamfComputer.CheckInStatus?
    @Binding var filterOS: String?
    @Binding var sortOrder: JamfSortOrder
    @Binding var sortAscending: Bool
    let availableYears: [Int]
    let availableOSVersions: [String]
    let filteredCount: Int
    let totalCount: Int
    let onExport: () -> Void
    
    var body: some View {
        HStack(spacing: 10) {
            searchBox
            yearMenu
            statusMenu
            osMenu
            sortMenu
            sortBtn
            Spacer()
            cntLabel
            expBtn
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color(nsColor: .windowBackgroundColor))
    }
    
    private var searchBox: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").font(.system(size: 11)).foregroundColor(.secondary)
            TextField("Search name, serial, user…", text: $searchText).textFieldStyle(.plain).font(.system(size: 12))
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 10)).foregroundColor(.secondary)
                }.buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(Color(nsColor: .textBackgroundColor)).cornerRadius(6).frame(maxWidth: 260)
    }
    
    private var yearMenu: some View {
        Picker("Year", selection: $filterYear) {
            Text("All Years").tag(nil as Int?)
            ForEach(availableYears, id: \.self) { yr in
                Text(String(yr)).tag(Optional(yr))
            }
        }.controlSize(.small).frame(width: 110)
    }
    
    private var statusMenu: some View {
        Picker("Status", selection: $filterStatus) {
            Text("All Status").tag(nil as JamfComputer.CheckInStatus?)
            Text("Active (24h)").tag(Optional(JamfComputer.CheckInStatus.active))
            Text("Recent (7d)").tag(Optional(JamfComputer.CheckInStatus.recent))
            Text("Stale (30d)").tag(Optional(JamfComputer.CheckInStatus.stale))
            Text("Inactive (30d+)").tag(Optional(JamfComputer.CheckInStatus.inactive))
        }.controlSize(.small).frame(width: 130)
    }
    
    private var sortMenu: some View {
        Picker("Sort", selection: $sortOrder) {
            ForEach(JamfSortOrder.allCases, id: \.self) { o in Text(o.rawValue).tag(o) }
        }.controlSize(.small).frame(width: 120)
    }
    
    private var osMenu: some View {
        Picker("OS", selection: $filterOS) {
            Text("All OS").tag(nil as String?)
            ForEach(availableOSVersions, id: \.self) { ver in
                Text(ver).tag(Optional(ver))
            }
        }.controlSize(.small).frame(width: 110)
    }
    
    private var sortBtn: some View {
        Button { sortAscending.toggle() } label: {
            Image(systemName: sortAscending ? "chevron.up" : "chevron.down")
                .font(.system(size: 9, weight: .bold)).padding(5)
                .background(Color(nsColor: .controlBackgroundColor)).cornerRadius(4)
        }.buttonStyle(.plain)
    }
    
    private var cntLabel: some View {
        Text("\(filteredCount) of \(totalCount)").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
    }
    
    private var expBtn: some View {
        Button { onExport() } label: {
            HStack(spacing: 3) {
                Image(systemName: "square.and.arrow.up").font(.system(size: 9))
                Text("Export").font(.system(size: 10, weight: .medium))
            }.padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color(nsColor: .controlBackgroundColor)).cornerRadius(5)
        }.buttonStyle(.plain)
    }
}

// MARK: - Computer Table
// MARK: - Column Widths
class ColumnWidths: ObservableObject {
    @Published var status: CGFloat = 62
    @Published var name: CGFloat = 180
    @Published var serial: CGFloat = 100
    @Published var warranty: CGFloat = 75
    @Published var coverageType: CGFloat = 120
    @Published var coverageEnd: CGFloat = 90
    @Published var os: CGFloat = 100
    @Published var model: CGFloat = 140
    @Published var user: CGFloat = 120
    @Published var dept: CGFloat = 90
    @Published var checkin: CGFloat = 130
    @Published var ip: CGFloat = 105
}

struct ResizableDivider: View {
    @Binding var leftWidth: CGFloat
    let minWidth: CGFloat
    
    var body: some View {
        Rectangle()
            .fill(Color(nsColor: .separatorColor).opacity(0.3))
            .frame(width: 1, height: 14)
            .frame(width: 7) // wider hit target
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        let new = leftWidth + value.translation.width
                        leftWidth = max(minWidth, new)
                    }
            )
            .onHover { hovering in
                if hovering { NSCursor.resizeLeftRight.push() }
                else { NSCursor.pop() }
            }
    }
}

struct JamfComputerTable: View {
    let computers: [JamfComputer]
    @Binding var selectedID: String?
    @Binding var selectedIDs: Set<String>
    let isLoading: Bool
    let jamf: JamfService
    var abm: ABMService? = nil
    var onRunPolicy: ((JamfComputer) -> Void)? = nil
    @StateObject private var colW = ColumnWidths()
    
    private var showABM: Bool { abm?.isAuthenticated == true }
    
    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if computers.isEmpty && !isLoading {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "magnifyingglass").font(.system(size: 24)).foregroundColor(.secondary.opacity(0.4))
                    Text("No computers match your filters").font(.system(size: 13)).foregroundColor(.secondary)
                    Spacer()
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(computers.enumerated()), id: \.element.computerId) { idx, comp in
                            let isChecked = selectedIDs.contains(comp.computerId)
                            JamfComputerRow(computer: comp, isEven: idx % 2 == 0, isSelected: selectedID == comp.computerId, isChecked: isChecked, abmDevice: abm?.deviceCache[comp.displaySerial], showWarranty: showABM, colW: colW)
                                .onTapGesture { selectedID = comp.computerId }
                                .contextMenu {
                                    JamfContextMenu(computer: comp, jamf: jamf, onRunPolicy: onRunPolicy)
                                }
                                .gesture(TapGesture().modifiers(.command).onEnded {
                                    if selectedIDs.contains(comp.computerId) {
                                        selectedIDs.remove(comp.computerId)
                                    } else {
                                        selectedIDs.insert(comp.computerId)
                                    }
                                })
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
    
    private var header: some View {
        HStack(spacing: 0) {
            Image(systemName: selectedIDs.count == computers.count && !computers.isEmpty ? "checkmark.square.fill" : "square")
                .font(.system(size: 11)).foregroundColor(.secondary)
                .frame(width: 28)
                .onTapGesture {
                    if selectedIDs.count == computers.count { selectedIDs = [] }
                    else { selectedIDs = Set(computers.map(\.computerId)) }
                }
            hCol("Status", w: $colW.status, min: 50)
            hCol("Computer Name", w: $colW.name, min: 100)
            hCol("Serial", w: $colW.serial, min: 60)
            if showABM {
                hCol("Warranty", w: $colW.warranty, min: 55)
                hCol("Coverage", w: $colW.coverageType, min: 70)
                hCol("Expires", w: $colW.coverageEnd, min: 60)
            }
            hCol("OS Version", w: $colW.os, min: 60)
            hCol("Model", w: $colW.model, min: 80)
            hCol("User", w: $colW.user, min: 60)
            hCol("Dept", w: $colW.dept, min: 50)
            hCol("Last Check-in", w: $colW.checkin, min: 80)
            hCol("IP Address", w: $colW.ip, min: 60)
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
        .fixedSize(horizontal: false, vertical: true)
    }
    
    private func hCol(_ title: String, w: Binding<CGFloat>, min: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text(title).font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).tracking(0.3)
                .frame(width: w.wrappedValue, alignment: .leading).lineLimit(1)
            ResizableDivider(leftWidth: w, minWidth: min)
        }
    }
}

// MARK: - Small Components

struct JamfCredentialField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let isSecure: Bool
    var body: some View {
        HStack {
            Text(label).font(.system(size: 11, weight: .medium)).foregroundColor(.secondary).frame(width: 80, alignment: .trailing)
            if isSecure {
                SecureField(placeholder, text: $text).textFieldStyle(.roundedBorder).controlSize(.regular)
            } else {
                TextField(placeholder, text: $text).textFieldStyle(.roundedBorder).controlSize(.regular)
            }
        }
    }
}

struct FleetStatCard: View {
    let value: String
    let label: String
    let color: Color
    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(color == .primary ? .primary : color)
            Text(label).font(.system(size: 9, weight: .medium)).foregroundColor(.secondary)
        }.frame(maxWidth: .infinity)
    }
}

// MARK: - Computer Row
struct JamfComputerRow: View {
    let computer: JamfComputer
    let isEven: Bool
    let isSelected: Bool
    var isChecked: Bool = false
    var abmDevice: ABMDevice? = nil
    var showWarranty: Bool = false
    @ObservedObject var colW: ColumnWidths
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 0) {
            checkboxCell
            statusCell; nameCell; serialCell
            if showWarranty { warrantyCell; coverageTypeCell; coverageEndCell }
            osCell; modelCell; userCell; deptCell; checkinCell; ipCell
        }
        .padding(.horizontal, 8).padding(.vertical, 7)
        .background(bgColor).overlay(bar, alignment: .leading)
        .onHover { isHovered = $0 }
    }
    
    private var checkboxCell: some View {
        Image(systemName: isChecked ? "checkmark.square.fill" : "square")
            .font(.system(size: 11))
            .foregroundColor(isChecked ? .accentColor : .secondary.opacity(0.4))
            .frame(width: 28)
    }
    
    private var statusCell: some View {
        HStack(spacing: 4) {
            Circle().fill(sColor).frame(width: 7, height: 7)
            Text(computer.checkInStatus.rawValue).font(.system(size: 9, weight: .medium)).foregroundColor(sColor)
        }.frame(width: colW.status, alignment: .leading)
    }
    private var nameCell: some View {
        Text(computer.displayName).font(.system(size: 12, weight: .medium)).lineLimit(1).frame(width: colW.name, alignment: .leading)
    }
    private var serialCell: some View {
        Text(computer.displaySerial.isEmpty ? "—" : computer.displaySerial).font(.system(size: 10, design: .monospaced)).foregroundColor(.secondary).frame(width: colW.serial, alignment: .leading).lineLimit(1)
    }
    private var warrantyCell: some View {
        Group {
            if let device = abmDevice {
                let ws = device.warrantyStatus
                HStack(spacing: 3) {
                    Image(systemName: ws.icon).font(.system(size: 8)).foregroundColor(ws.color)
                    Text(ws.shortLabel).font(.system(size: 9, weight: .medium)).foregroundColor(ws.color)
                }
            } else {
                Text("—").font(.system(size: 10)).foregroundColor(.secondary)
            }
        }
        .frame(width: colW.warranty, alignment: .leading)
    }
    private var coverageTypeCell: some View {
        Group {
            if let device = abmDevice {
                let best = device.coverage.filter({ !$0.isCanceled }).sorted(by: { ($0.endDate ?? .distantPast) > ($1.endDate ?? .distantPast) }).first
                if let cov = best {
                    Text(cov.description).font(.system(size: 9)).foregroundColor(cov.isActive ? .primary : .secondary).lineLimit(1)
                } else {
                    Text("None").font(.system(size: 9)).foregroundColor(.red)
                }
            } else {
                Text("—").font(.system(size: 10)).foregroundColor(.secondary)
            }
        }
        .frame(width: colW.coverageType, alignment: .leading)
    }
    private var coverageEndCell: some View {
        Group {
            if let device = abmDevice {
                let best = device.coverage.filter({ !$0.isCanceled }).sorted(by: { ($0.endDate ?? .distantPast) > ($1.endDate ?? .distantPast) }).first
                if let end = best?.endDate {
                    let expired = end < Date()
                    Text(end.formatted(date: .numeric, time: .omitted))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(expired ? .red : .green)
                } else {
                    Text("—").font(.system(size: 9)).foregroundColor(.secondary)
                }
            } else {
                Text("—").font(.system(size: 10)).foregroundColor(.secondary)
            }
        }
        .frame(width: colW.coverageEnd, alignment: .leading)
    }
    private var osCell: some View {
        Text(computer.operatingSystem?.displayVersion ?? "—").font(.system(size: 10)).foregroundColor(.secondary).frame(width: colW.os, alignment: .leading).lineLimit(1)
    }
    private var modelCell: some View {
        Text(computer.hardware?.model ?? "—").font(.system(size: 10)).foregroundColor(.secondary).frame(width: colW.model, alignment: .leading).lineLimit(1)
    }
    private var userCell: some View {
        let n = computer.userAndLocation?.realname ?? computer.userAndLocation?.username ?? "—"
        return Text(n).font(.system(size: 10)).foregroundColor(.secondary).frame(width: colW.user, alignment: .leading).lineLimit(1)
    }
    private var deptCell: some View {
        Text(computer.userAndLocation?.department ?? "—").font(.system(size: 10)).foregroundColor(.secondary).frame(width: colW.dept, alignment: .leading).lineLimit(1)
    }
    private var checkinCell: some View {
        Group {
            if let d = computer.lastCheckIn {
                Text(d.formatted(date: .numeric, time: .shortened)).font(.system(size: 10, design: .monospaced)).foregroundColor(ciColor)
            } else {
                Text("Never").font(.system(size: 10)).foregroundColor(.red)
            }
        }.frame(width: colW.checkin, alignment: .leading)
    }
    private var ipCell: some View {
        Text(computer.general?.lastIpAddress ?? "—").font(.system(size: 10, design: .monospaced)).foregroundColor(.secondary).frame(width: colW.ip, alignment: .leading).lineLimit(1)
    }
    
    private var bgColor: Color {
        if isSelected { return Color.accentColor.opacity(0.1) }
        if isHovered { return Color(nsColor: .selectedContentBackgroundColor).opacity(0.05) }
        return isEven ? Color.clear : Color(nsColor: .controlBackgroundColor).opacity(0.2)
    }
    @ViewBuilder private var bar: some View {
        if isSelected { Rectangle().fill(Color.accentColor).frame(width: 3) }
    }
    private var sColor: Color {
        switch computer.checkInStatus {
        case .active: return .green; case .recent: return .blue; case .stale: return .orange; case .inactive: return .red; case .unknown: return .gray
        }
    }
    private var ciColor: Color {
        guard let d = computer.daysSinceCheckIn else { return .red }
        if d <= 1 { return .green }; if d <= 7 { return .primary }; if d <= 30 { return .orange }; return .red
    }
}
