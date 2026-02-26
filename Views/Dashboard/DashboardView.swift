import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var scanner = CISScanner()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Hero header
                dashboardHeader
                
                if scanner.isScanning {
                    ScanProgressCard(scanner: scanner)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                }
                
                if !appState.scanResults.isEmpty {
                    // Stats grid
                    statsSection
                        .padding(.top, 24)
                    
                    // SOFA quick status
                    SOFAQuickStatus()
                        .padding(.horizontal, 24)
                        .padding(.top, 16)
                    
                    // Compliance by category
                    categorySection
                        .padding(.top, 20)
                    
                    // Failed checks
                    if !appState.failedChecks.isEmpty {
                        failedChecksSection
                            .padding(.top, 20)
                    }
                    
                    // Footer info
                    scanFooter
                        .padding(.top, 16)
                        .padding(.bottom, 24)
                    
                } else if !scanner.isScanning {
                    emptyState
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onReceive(appState.$triggerScan) { trigger in
            if trigger {
                appState.triggerScan = false
                startScan()
            }
        }
    }
    
    // MARK: - Header
    private var dashboardHeader: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color.accentColor.opacity(0.08),
                    Color(nsColor: .windowBackgroundColor)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 140)
            
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "shield.checkered")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.linearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        
                        Text("Compliance Dashboard")
                            .font(.system(size: 28, weight: .bold))
                    }
                    
                    Text("CIS Benchmark · \(appState.selectedBenchmarkVersion.displayName) · \(appState.selectedLevel.displayName)")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button {
                    startScan()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: scanner.isScanning ? "progress.indicator" : "play.fill")
                            .font(.system(size: 12))
                        Text(scanner.isScanning ? "Scanning…" : "Run Scan")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.85)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .shadow(color: Color.accentColor.opacity(0.3), radius: 8, y: 4)
                }
                .buttonStyle(.plain)
                .disabled(scanner.isScanning)
            }
            .padding(.horizontal, 28)
        }
    }
    
    // MARK: - Stats Section
    private var statsSection: some View {
        HStack(spacing: 16) {
            // Compliance Ring
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color(nsColor: .separatorColor).opacity(0.3), lineWidth: 10)
                        .frame(width: 100, height: 100)
                    
                    Circle()
                        .trim(from: 0, to: appState.complianceScore / 100)
                        .stroke(
                            complianceGradient,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.8), value: appState.complianceScore)
                    
                    VStack(spacing: 0) {
                        Text(String(format: "%.0f", appState.complianceScore))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(complianceColor)
                        Text("%")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                }
                
                Text("Compliance Score")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(cardBackground)
            .cornerRadius(12)
            
            // Stat cards
            StatCard(
                value: "\(appState.passedChecks.count)",
                label: "Passed",
                icon: "checkmark.circle.fill",
                color: .green,
                subtitle: "checks"
            )
            
            StatCard(
                value: "\(appState.failedChecks.count)",
                label: "Failed",
                icon: "xmark.circle.fill",
                color: .red,
                subtitle: "need attention"
            )
            
            StatCard(
                value: "\(appState.unknownChecks.count)",
                label: "Unknown",
                icon: "questionmark.circle.fill",
                color: .orange,
                subtitle: "checks"
            )
            
            StatCard(
                value: "\(appState.scanResults.count)",
                label: "Total",
                icon: "list.clipboard.fill",
                color: .blue,
                subtitle: "checks run"
            )
        }
        .padding(.horizontal, 24)
    }
    
    // MARK: - Category Section
    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Compliance by Category")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 28)
            
            VStack(spacing: 2) {
                ForEach(categoryResults, id: \.category) { item in
                    CategoryRow(
                        icon: item.category.icon,
                        name: item.category.shortName,
                        passed: item.passed,
                        total: item.total
                    )
                }
            }
            .padding(4)
            .background(cardBackground)
            .cornerRadius(12)
            .padding(.horizontal, 24)
        }
    }
    
    // MARK: - Failed Checks
    private var failedChecksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Failed Checks")
                    .font(.system(size: 16, weight: .bold))
                
                Text("\(appState.failedChecks.count)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.red))
                
                Spacer()
                
                Button {
                    let profiles = scanner.generateRemediationProfiles()
                    appState.generatedProfiles = profiles
                    appState.selectedTab = .profileBuilder
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 11))
                        Text("Auto-Remediate")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.15))
                    .foregroundColor(.orange)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 28)
            
            VStack(spacing: 1) {
                ForEach(appState.failedChecks.prefix(10), id: \.id) { result in
                    FailedCheckRow(result: result)
                }
                
                if appState.failedChecks.count > 10 {
                    HStack {
                        Spacer()
                        Button {
                            appState.selectedTab = .scanner
                        } label: {
                            Text("View all \(appState.failedChecks.count) failed checks →")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.accentColor)
                        }
                        .buttonStyle(.plain)
                        .padding(12)
                        Spacer()
                    }
                }
            }
            .background(cardBackground)
            .cornerRadius(12)
            .padding(.horizontal, 24)
        }
    }
    
    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.08))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "shield.checkered")
                    .font(.system(size: 48))
                    .foregroundStyle(.linearGradient(
                        colors: [.blue.opacity(0.5), .cyan.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
            }
            
            VStack(spacing: 8) {
                Text("Ready to Scan")
                    .font(.system(size: 22, weight: .bold))
                
                Text("Run a CIS compliance scan to assess your\nsystem's security posture against industry benchmarks.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
            
            Button {
                startScan()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11))
                    Text("Start Scan")
                        .font(.system(size: 14, weight: .semibold))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .buttonStyle(.plain)
            
            HStack(spacing: 16) {
                FeatureTag(icon: "checkmark.shield", text: "40+ CIS Checks")
                FeatureTag(icon: "doc.badge.gearshape", text: "Auto-Remediation")
                FeatureTag(icon: "square.and.arrow.up", text: "Export Reports")
            }
            .padding(.top, 8)
            
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
    
    private var scanFooter: some View {
        HStack {
            if scanner.scanDuration > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text("Completed in \(String(format: "%.1f", scanner.scanDuration))s")
                }
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 28)
    }
    
    // MARK: - Helpers
    
    private var complianceColor: Color {
        if appState.complianceScore >= 80 { return .green }
        if appState.complianceScore >= 60 { return .orange }
        return .red
    }
    
    private var complianceGradient: LinearGradient {
        if appState.complianceScore >= 80 {
            return LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
        } else if appState.complianceScore >= 60 {
            return LinearGradient(colors: [.orange, .yellow], startPoint: .leading, endPoint: .trailing)
        }
        return LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing)
    }
    
    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(nsColor: .controlBackgroundColor))
    }
    
    private struct CategoryResult {
        let category: CISCategory
        let passed: Int
        let failed: Int
        let total: Int
    }
    
    private var categoryResults: [CategoryResult] {
        let grouped = Dictionary(grouping: appState.scanResults, by: { $0.check.category })
        return grouped.map { (category, results) in
            CategoryResult(
                category: category,
                passed: results.filter { $0.status == .pass }.count,
                failed: results.filter { $0.status == .fail }.count,
                total: results.count
            )
        }.sorted { $0.category.rawValue < $1.category.rawValue }
    }
    
    private func startScan() {
        Task {
            await scanner.runScan(version: appState.selectedBenchmarkVersion, level: appState.selectedLevel)
            appState.scanResults = scanner.results
            appState.lastScanDate = Date()
        }
    }
}

// MARK: - Subviews

struct ScanProgressCard: View {
    @ObservedObject var scanner: CISScanner
    
    var body: some View {
        HStack(spacing: 16) {
            ProgressView()
                .controlSize(.small)
            
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Scanning…")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text("\(Int(scanner.progress * 100))%")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.accentColor)
                }
                
                ProgressView(value: scanner.progress)
                    .progressViewStyle(.linear)
                    .tint(.accentColor)
                
                Text(scanner.currentCheck)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .background(Color.accentColor.opacity(0.06))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.accentColor.opacity(0.15), lineWidth: 1)
        )
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    let subtitle: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
            
            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
            
            VStack(spacing: 2) {
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
    }
}

struct CategoryRow: View {
    let icon: String
    let name: String
    let passed: Int
    let total: Int
    
    var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(passed) / Double(total)
    }
    
    var color: Color {
        if percentage >= 0.8 { return .green }
        if percentage >= 0.5 { return .orange }
        return .red
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(.accentColor)
                .frame(width: 20)
            
            Text(name)
                .font(.system(size: 12, weight: .medium))
                .frame(width: 140, alignment: .leading)
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(nsColor: .separatorColor).opacity(0.2))
                    
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color)
                        .frame(width: geo.size.width * percentage)
                }
            }
            .frame(height: 6)
            
            Text("\(passed)/\(total)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 40, alignment: .trailing)
            
            Text(String(format: "%.0f%%", percentage * 100))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .frame(width: 40, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}

struct FailedCheckRow: View {
    let result: CISCheckResult
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(.red)
                .font(.system(size: 14))
            
            Text(result.check.id)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 45, alignment: .leading)
            
            Text(result.check.title)
                .font(.system(size: 12))
                .lineLimit(1)
            
            Spacer()
            
            Text(result.check.level.rawValue)
                .font(.system(size: 9, weight: .bold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule().fill(
                        result.check.level == .level1
                            ? Color.blue.opacity(0.12)
                            : Color.purple.opacity(0.12)
                    )
                )
                .foregroundColor(result.check.level == .level1 ? .blue : .purple)
            
            if result.canRemediate {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.orange)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(isHovered ? Color(nsColor: .selectedContentBackgroundColor).opacity(0.1) : Color.clear)
        .onHover { isHovered = $0 }
    }
}

struct FeatureTag: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 11, weight: .medium))
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }
}

// MARK: - SOFA Quick Status (Dashboard Card)
struct SOFAQuickStatus: View {
    @StateObject private var sofa = SOFAService()
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: sofa.patchStatus.icon)
                    .font(.system(size: 24))
                    .foregroundColor(sofa.patchStatus.color)
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Apple Software Updates")
                            .font(.system(size: 13, weight: .bold))
                        
                        Text("SOFA")
                            .font(.system(size: 8, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.orange.opacity(0.12)))
                            .foregroundColor(.orange)
                    }
                    
                    if sofa.isLoading {
                        HStack(spacing: 6) {
                            ProgressView().controlSize(.mini)
                            Text("Checking SOFA feed…")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    } else if let sys = sofa.localSystem {
                        HStack(spacing: 8) {
                            Text(sofa.patchStatus.label)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(sofa.patchStatus.color)
                            
                            Text("·")
                                .foregroundColor(.secondary)
                            
                            Text("\(sys.osName) \(sys.osVersion)")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                            
                            if let exposure = sys.cveExposure, !exposure.isLatest {
                                Text("·")
                                    .foregroundColor(.secondary)
                                Text("\(exposure.activelyExploited.count) actively exploited")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(.red)
                            }
                        }
                    } else if sofa.error != nil {
                        Text("Unable to reach SOFA feed")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Button {
                    appState.selectedTab = .sofa
                } label: {
                    Text("Details →")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(sofa.patchStatus.color.opacity(0.2), lineWidth: 1)
                )
        )
        .task {
            await sofa.fetchFeed()
        }
    }
}
