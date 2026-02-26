import SwiftUI

struct ScannerView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var scanner = CISScanner()
    @State private var searchText = ""
    @State private var selectedStatus: ComplianceStatus? = nil
    @State private var selectedCategory: CISCategory? = nil
    @State private var selectedResult: CISCheckResult? = nil
    @State private var showExportSheet = false
    
    var filteredResults: [CISCheckResult] {
        var results = appState.scanResults
        if let status = selectedStatus {
            results = results.filter { $0.status == status }
        }
        if let category = selectedCategory {
            results = results.filter { $0.check.category == category }
        }
        if !searchText.isEmpty {
            results = results.filter {
                $0.check.title.localizedCaseInsensitiveContains(searchText) ||
                $0.check.id.localizedCaseInsensitiveContains(searchText) ||
                $0.check.description.localizedCaseInsensitiveContains(searchText)
            }
        }
        return results
    }
    
    var body: some View {
        HSplitView {
            // Left: Results
            VStack(spacing: 0) {
                // Header bar
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("CIS Scanner")
                                .font(.system(size: 20, weight: .bold))
                            if !appState.scanResults.isEmpty {
                                Text("\(filteredResults.count) of \(appState.scanResults.count) checks")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        Button {
                            Task {
                                await scanner.runScan(version: appState.selectedBenchmarkVersion, level: appState.selectedLevel)
                                appState.scanResults = scanner.results
                                appState.lastScanDate = Date()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: scanner.isScanning ? "progress.indicator" : "play.fill")
                                    .font(.system(size: 10))
                                Text(scanner.isScanning ? "Scanning…" : "Run Scan")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        .disabled(scanner.isScanning)
                        
                        Button {
                            let profiles = scanner.generateRemediationProfiles()
                            appState.generatedProfiles = profiles
                            appState.selectedTab = .profileBuilder
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 10))
                                Text("Remediate")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        .disabled(appState.failedChecks.isEmpty)
                        
                        Menu {
                            Button("Export JSON") { exportJSON() }
                            Button("Export CSV") { exportCSV() }
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 12))
                                .padding(7)
                                .background(Color(nsColor: .controlBackgroundColor))
                                .cornerRadius(8)
                        }
                        .menuStyle(.borderlessButton)
                        .frame(width: 32)
                        .disabled(appState.scanResults.isEmpty)
                    }
                    
                    // Filter bar
                    HStack(spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                            TextField("Search checks…", text: $searchText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color(nsColor: .textBackgroundColor))
                        .cornerRadius(8)
                        
                        Picker("", selection: $selectedStatus) {
                            Text("All").tag(nil as ComplianceStatus?)
                            ForEach(ComplianceStatus.allCases, id: \.self) { s in
                                Label(s.rawValue, systemImage: s.icon).tag(s as ComplianceStatus?)
                            }
                        }
                        .frame(width: 100)
                        .controlSize(.small)
                        
                        Picker("", selection: $selectedCategory) {
                            Text("All Categories").tag(nil as CISCategory?)
                            ForEach(availableCategories, id: \.self) { c in
                                Text(c.shortName).tag(c as CISCategory?)
                            }
                        }
                        .frame(width: 160)
                        .controlSize(.small)
                    }
                    
                    // Status pills
                    if !appState.scanResults.isEmpty {
                        HStack(spacing: 6) {
                            StatusPill(label: "Pass", count: appState.passedChecks.count, color: .green)
                            StatusPill(label: "Fail", count: appState.failedChecks.count, color: .red)
                            StatusPill(label: "Unknown", count: appState.unknownChecks.count, color: .orange)
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                if scanner.isScanning {
                    ScanProgressCard(scanner: scanner)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
                
                Divider()
                
                // Results list
                if filteredResults.isEmpty && appState.scanResults.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("Click Run Scan to begin")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(filteredResults, selection: $selectedResult) { result in
                        ScanResultRow(result: result)
                            .tag(result)
                    }
                    .listStyle(.inset(alternatesRowBackgrounds: true))
                }
            }
            .frame(minWidth: 550)
            
            // Right: Detail
            if let selected = selectedResult {
                CheckDetailView(result: selected)
                    .frame(minWidth: 320, idealWidth: 380)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 32))
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("Select a check")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .frame(minWidth: 320, idealWidth: 380)
                .frame(maxHeight: .infinity)
            }
        }
    }
    
    private var availableCategories: [CISCategory] {
        let cats = Set(appState.scanResults.map { $0.check.category })
        return cats.sorted { $0.rawValue < $1.rawValue }
    }
    
    private func exportJSON() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "cis_scan_report.json"
        if panel.runModal() == .OK, let url = panel.url,
           let data = scanner.exportResultsJSON() {
            try? data.write(to: url)
        }
    }
    
    private func exportCSV() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "cis_scan_report.csv"
        if panel.runModal() == .OK, let url = panel.url {
            try? scanner.exportResultsCSV().write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - Result Row
struct ScanResultRow: View {
    let result: CISCheckResult
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: result.status.icon)
                .foregroundColor(statusColor)
                .font(.system(size: 14))
            
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(result.check.id)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.accentColor)
                    
                    Text(result.check.level.rawValue)
                        .font(.system(size: 8, weight: .bold))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(
                            result.check.level == .level1 ? Color.blue.opacity(0.1) : Color.purple.opacity(0.1)
                        ))
                        .foregroundColor(result.check.level == .level1 ? .blue : .purple)
                }
                
                Text(result.check.title)
                    .font(.system(size: 12))
                    .lineLimit(1)
            }
            
            Spacer()
            
            if result.canRemediate {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 9))
                    .foregroundColor(.orange)
            }
            
            Text(result.status.rawValue)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(statusColor.opacity(0.1))
                .cornerRadius(6)
        }
        .padding(.vertical, 3)
    }
    
    private var statusColor: Color {
        switch result.status {
        case .pass: return .green
        case .fail: return .red
        case .unknown: return .orange
        case .notApplicable: return .gray
        case .error: return .yellow
        }
    }
}

// MARK: - Detail View
struct CheckDetailView: View {
    let result: CISCheckResult
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(statusColor.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: result.status.icon)
                            .font(.system(size: 18))
                            .foregroundColor(statusColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(result.check.id)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                        Text(result.status.rawValue)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(statusColor)
                    }
                }
                
                Text(result.check.title)
                    .font(.system(size: 15, weight: .bold))
                
                // Tags
                HStack(spacing: 6) {
                    DetailTag(text: result.check.level.displayName, color: .blue)
                    DetailTag(text: result.check.category.shortName, color: .purple)
                    if result.canRemediate {
                        DetailTag(text: "Remediable", color: .orange)
                    }
                }
                
                Divider()
                
                // Description
                DetailSection(title: "Description") {
                    Text(result.check.description)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .lineSpacing(2)
                }
                
                // Values
                DetailSection(title: "Check Results") {
                    VStack(alignment: .leading, spacing: 6) {
                        ValueRow(label: "Expected", value: result.check.expectedValue, color: .green)
                        ValueRow(label: "Actual", value: result.actualValue, color: result.status == .pass ? .green : .red)
                        if let d = result.check.defaultValue {
                            ValueRow(label: "Default", value: d, color: .secondary)
                        }
                    }
                }
                
                if let rationale = result.check.rationale {
                    DetailSection(title: "Rationale") {
                        Text(rationale)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                    }
                }
                
                if let impact = result.check.impact {
                    DetailSection(title: "Impact") {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                            Text(impact)
                                .font(.system(size: 12))
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                if result.status == .fail {
                    DetailSection(title: "Remediation") {
                        VStack(alignment: .leading, spacing: 8) {
                            if result.check.remediationProfile != nil {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                        .font(.system(size: 12))
                                    Text("Configuration profile available")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.green)
                                }
                            }
                            if let cmd = result.check.remediationCommand {
                                Text("Terminal command:")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                                Text(cmd)
                                    .font(.system(size: 10, design: .monospaced))
                                    .textSelection(.enabled)
                                    .padding(8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color(nsColor: .textBackgroundColor))
                                    .cornerRadius(6)
                            }
                        }
                    }
                }
                
                // Check command
                DetailSection(title: "Check Command") {
                    Text(result.check.checkCommand)
                        .font(.system(size: 10, design: .monospaced))
                        .textSelection(.enabled)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(nsColor: .textBackgroundColor))
                        .cornerRadius(6)
                }
                
                Text("Checked: \(result.timestamp.formatted(date: .abbreviated, time: .standard))")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(16)
        }
    }
    
    private var statusColor: Color {
        switch result.status {
        case .pass: return .green
        case .fail: return .red
        case .unknown: return .orange
        case .notApplicable: return .gray
        case .error: return .yellow
        }
    }
}

struct DetailSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .tracking(0.5)
            content
        }
    }
}

struct DetailTag: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.1))
            .cornerRadius(6)
    }
}

struct ValueRow: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)
            Text(value)
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(color)
                .textSelection(.enabled)
        }
    }
}

struct StatusPill: View {
    let label: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(count)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
            Text(label)
                .font(.system(size: 11))
        }
        .foregroundColor(.primary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.08))
        .cornerRadius(8)
    }
}
