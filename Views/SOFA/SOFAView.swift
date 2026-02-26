import SwiftUI

struct SOFAView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var sofa = SOFAService()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                sofaHeader
                
                if sofa.isLoading {
                    loadingView
                } else if let error = sofa.error {
                    errorView(error)
                } else if sofa.feed != nil {
                    VStack(spacing: 20) {
                        // System status card
                        systemStatusCard
                            .padding(.top, 20)
                        
                        // CVE exposure
                        if let exposure = sofa.localSystem?.cveExposure, !exposure.isLatest {
                            cveExposureCard(exposure)
                        }
                        
                        // XProtect status
                        xProtectCard
                        
                        // OS release timeline
                        releaseTimelineSection
                        
                        // All tracked OS versions
                        allVersionsSection
                    }
                    .padding(.bottom, 24)
                } else {
                    emptyState
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .task {
            await sofa.fetchFeed()
        }
    }
    
    // MARK: - Header
    private var sofaHeader: some View {
        ZStack {
            LinearGradient(
                colors: [
                    sofa.patchStatus.color.opacity(0.08),
                    Color(nsColor: .windowBackgroundColor)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 140)
            
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.linearGradient(
                                colors: [.orange, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("SOFA Feed")
                                .font(.system(size: 28, weight: .bold))
                            Text("Simple Organized Feed for Apple Software Updates")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if let fetched = sofa.lastFetched {
                        Text("Last updated: \(fetched.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Button {
                    Task { await sofa.fetchFeed() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11))
                        Text("Refresh")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(9)
                }
                .buttonStyle(.plain)
                .disabled(sofa.isLoading)
            }
            .padding(.horizontal, 28)
        }
    }
    
    // MARK: - System Status Card
    private var systemStatusCard: some View {
        HStack(spacing: 0) {
            // Left: status indicator
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(sofa.patchStatus.color.opacity(0.12))
                        .frame(width: 72, height: 72)
                    
                    Image(systemName: sofa.patchStatus.icon)
                        .font(.system(size: 32))
                        .foregroundColor(sofa.patchStatus.color)
                }
                
                Text(sofa.patchStatus.label)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(sofa.patchStatus.color)
            }
            .frame(width: 180)
            .padding(.vertical, 20)
            
            Divider().padding(.vertical, 12)
            
            // Right: system details
            VStack(alignment: .leading, spacing: 10) {
                if let sys = sofa.localSystem {
                    SystemInfoRow(label: "Installed", value: "\(sys.osName) \(sys.osVersion)", highlight: true)
                    SystemInfoRow(label: "Build", value: sys.osBuild, highlight: false)
                    SystemInfoRow(label: "Hardware", value: sys.hardwareModel, highlight: false)
                    
                    if let matched = sys.matchedOSVersion {
                        Divider()
                        SystemInfoRow(
                            label: "Latest Available",
                            value: "\(matched.versionName) \(matched.latest.productVersion) (\(matched.latest.build))",
                            highlight: sys.isUpToDate != true
                        )
                        SystemInfoRow(
                            label: "Released",
                            value: "\(matched.latest.daysSinceRelease) days ago",
                            highlight: false
                        )
                        if let days = matched.latest.daysUntilExpiration {
                            SystemInfoRow(
                                label: "Signing Expires",
                                value: days > 0 ? "in \(days) days" : "Expired",
                                highlight: days <= 14
                            )
                        }
                        if let count = matched.latest.uniqueCVEsCount {
                            SystemInfoRow(label: "CVEs Addressed", value: "\(count)", highlight: false)
                        }
                        if let exploited = matched.latest.activelyExploitedCVEs, !exploited.isEmpty {
                            HStack(alignment: .top, spacing: 8) {
                                Text("Actively Exploited")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .frame(width: 110, alignment: .trailing)
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    ForEach(exploited, id: \.self) { cve in
                                        HStack(spacing: 4) {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .font(.system(size: 8))
                                                .foregroundColor(.red)
                                            Text(cve)
                                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                                .foregroundColor(.red)
                                        }
                                    }
                                }
                            }
                        }
                    }
                } else {
                    Text("Gathering system information…")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            .padding(20)
            
            Spacer()
        }
        .background(cardBackground)
        .cornerRadius(12)
        .padding(.horizontal, 24)
    }
    
    // MARK: - CVE Exposure Card
    private func cveExposureCard(_ exposure: CVEExposure) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "lock.open.trianglebadge.exclamationmark.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.red)
                Text("Vulnerability Exposure")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
            }
            
            HStack(spacing: 16) {
                ExposureStat(
                    value: "\(exposure.daysBehind)",
                    label: "Days Behind",
                    color: exposure.daysBehind > 30 ? .red : .orange
                )
                
                ExposureStat(
                    value: "\(exposure.totalCVEs)",
                    label: "Unpatched CVEs",
                    color: exposure.totalCVEs > 20 ? .red : .orange
                )
                
                ExposureStat(
                    value: "\(exposure.activelyExploited.count)",
                    label: "Actively Exploited",
                    color: exposure.activelyExploited.isEmpty ? .green : .red
                )
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Update to")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(exposure.latestAvailable)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.accentColor)
                }
            }
            
            if !exposure.activelyExploited.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 6) {
                    Text("ACTIVELY EXPLOITED CVES")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.red)
                        .tracking(0.5)
                    
                    FlowLayout(spacing: 6) {
                        ForEach(exposure.activelyExploited, id: \.self) { cve in
                            CVEBadge(cve: cve, isExploited: true)
                        }
                    }
                    
                    Text("These vulnerabilities are known to be actively exploited in the wild. Update immediately.")
                        .font(.system(size: 11))
                        .foregroundColor(.red.opacity(0.8))
                        .padding(.top, 4)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.red.opacity(0.25), lineWidth: 1)
                )
        )
        .padding(.horizontal, 24)
    }
    
    // MARK: - XProtect Card
    private var xProtectCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled.badge.checkmark")
                    .font(.system(size: 16))
                    .foregroundColor(.blue)
                Text("XProtect Status")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
            }
            
            HStack(spacing: 20) {
                if let sys = sofa.localSystem {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("Installed Version")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                            Text(sys.xProtectVersion ?? "Unknown")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        }
                        if let date = sys.xProtectDate {
                            HStack(spacing: 6) {
                                Text("Last Updated")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                                Text(date)
                                    .font(.system(size: 12, design: .monospaced))
                            }
                        }
                    }
                } else {
                    Text("Checking XProtect status…")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let xp = sofa.feed?.xProtectPayloads {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Feed Version")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text(xp.latestVersion ?? "N/A")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                    }
                }
            }
        }
        .padding(16)
        .background(cardBackground)
        .cornerRadius(12)
        .padding(.horizontal, 24)
    }
    
    // MARK: - Release Timeline
    private var releaseTimelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Release Timeline")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 28)
            
            if let matched = sofa.localSystem?.matchedOSVersion {
                VStack(spacing: 1) {
                    ForEach(Array(matched.securityReleases.prefix(8).enumerated()), id: \.element.id) { index, release in
                        ReleaseTimelineRow(
                            release: release,
                            isInstalled: release.productVersion == sofa.localSystem?.osVersion,
                            isLatest: index == 0
                        )
                    }
                }
                .background(cardBackground)
                .cornerRadius(12)
                .padding(.horizontal, 24)
            } else {
                Text("Connect to SOFA feed to view release history")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 28)
            }
        }
    }
    
    // MARK: - All Versions
    private var allVersionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("All Tracked Versions")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
            }
            .padding(.horizontal, 28)
            
            HStack(spacing: 12) {
                ForEach(sofa.osVersionsAvailable) { osVer in
                    OSVersionCard(
                        osVersion: osVer,
                        isCurrent: osVer.majorVersion == sofa.localSystem?.majorVersion
                    )
                }
            }
            .padding(.horizontal, 24)
        }
    }
    
    // MARK: - Loading / Error / Empty
    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .controlSize(.large)
            Text("Fetching SOFA feed…")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            Text("Connecting to sofafeed.macadmins.io")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.7))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 40))
                .foregroundColor(.orange)
            Text("Failed to Load SOFA Feed")
                .font(.system(size: 16, weight: .bold))
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task { await sofa.fetchFeed() }
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
    
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 100, height: 100)
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 40))
                    .foregroundColor(.orange.opacity(0.5))
            }
            Text("SOFA Feed")
                .font(.system(size: 20, weight: .bold))
            Text("Checks your macOS version, XProtect, and security\npatches against the live SOFA community feed.")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Connect to SOFA") {
                Task { await sofa.fetchFeed() }
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color(nsColor: .controlBackgroundColor))
    }
}

// MARK: - Subviews

struct SystemInfoRow: View {
    let label: String
    let value: String
    let highlight: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 110, alignment: .trailing)
            Text(value)
                .font(.system(size: 12, weight: highlight ? .bold : .regular, design: .monospaced))
                .foregroundColor(highlight ? .primary : .secondary)
                .textSelection(.enabled)
        }
    }
}

struct ExposureStat: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(color)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
        }
        .frame(minWidth: 80)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(color.opacity(0.06))
        .cornerRadius(10)
    }
}

struct CVEBadge: View {
    let cve: String
    let isExploited: Bool
    
    var body: some View {
        HStack(spacing: 3) {
            if isExploited {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 7))
            }
            Text(cve)
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            Capsule().fill(isExploited ? Color.red.opacity(0.12) : Color.orange.opacity(0.12))
        )
        .foregroundColor(isExploited ? .red : .orange)
    }
}

struct ReleaseTimelineRow: View {
    let release: SOFASecurityRelease
    let isInstalled: Bool
    let isLatest: Bool
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Timeline dot
            ZStack {
                Circle()
                    .fill(isInstalled ? Color.accentColor : (isLatest ? Color.green : Color(nsColor: .separatorColor)))
                    .frame(width: 10, height: 10)
                if isInstalled {
                    Circle()
                        .strokeBorder(Color.accentColor.opacity(0.3), lineWidth: 3)
                        .frame(width: 18, height: 18)
                }
            }
            .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(release.updateName)
                        .font(.system(size: 12, weight: .semibold))
                    
                    if isInstalled {
                        Text("INSTALLED")
                            .font(.system(size: 8, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.accentColor))
                            .foregroundColor(.white)
                    }
                    if isLatest {
                        Text("LATEST")
                            .font(.system(size: 8, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.green.opacity(0.15)))
                            .foregroundColor(.green)
                    }
                }
                
                HStack(spacing: 10) {
                    if let date = release.releaseDateParsed {
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    if let days = release.daysSincePreviousRelease {
                        Text("\(days)d since prev")
                            .font(.system(size: 9))
                            .foregroundColor(.secondary.opacity(0.7))
                    }
                }
            }
            
            Spacer()
            
            // CVE info
            VStack(alignment: .trailing, spacing: 2) {
                if let count = release.uniqueCVEsCount {
                    Text("\(count) CVEs")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                if let exploited = release.activelyExploitedCVEs, !exploited.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 8))
                        Text("\(exploited.count) exploited")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(isHovered ? Color(nsColor: .selectedContentBackgroundColor).opacity(0.06) : Color.clear)
        .onHover { isHovered = $0 }
    }
}

struct OSVersionCard: View {
    let osVersion: SOFAOSVersion
    let isCurrent: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(osVersion.versionName)
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                if isCurrent {
                    Text("Current")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                        .foregroundColor(.accentColor)
                }
            }
            
            Text("macOS \(osVersion.majorVersion)")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Latest:")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(osVersion.latest.productVersion)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                }
                
                HStack {
                    Text("Releases:")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text("\(osVersion.securityReleases.count)")
                        .font(.system(size: 10, weight: .medium))
                }
                
                if let count = osVersion.latest.uniqueCVEsCount {
                    HStack {
                        Text("CVEs:")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text("\(count)")
                            .font(.system(size: 10, weight: .medium))
                    }
                }
                
                if let exploited = osVersion.latest.activelyExploitedCVEs, !exploited.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 8))
                        Text("\(exploited.count) actively exploited")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            isCurrent ? Color.accentColor.opacity(0.3) : Color.clear,
                            lineWidth: 1.5
                        )
                )
        )
    }
}

// MARK: - Flow Layout (for CVE badges)
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(proposal: proposal, subviews: subviews)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }
    
    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }
        
        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}
