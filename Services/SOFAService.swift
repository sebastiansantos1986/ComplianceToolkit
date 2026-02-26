import Foundation
import SwiftUI

@MainActor
class SOFAService: ObservableObject {
    static let feedURL = "https://sofafeed.macadmins.io/v1/macos_data_feed.json"
    
    @Published var feed: SOFAFeed?
    @Published var localSystem: LocalSystemInfo?
    @Published var isLoading = false
    @Published var lastFetched: Date?
    @Published var error: String?
    
    // MARK: - Fetch Feed
    func fetchFeed() async {
        isLoading = true
        error = nil
        
        do {
            guard let url = URL(string: SOFAService.feedURL) else {
                error = "Invalid SOFA feed URL"
                isLoading = false
                return
            }
            
            var request = URLRequest(url: url)
            request.setValue("ComplianceToolkit/1.0", forHTTPHeaderField: "User-Agent")
            request.timeoutInterval = 15
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                error = "SOFA feed returned non-200 status"
                isLoading = false
                return
            }
            
            let decoder = JSONDecoder()
            let feedData = try decoder.decode(SOFAFeed.self, from: data)
            
            feed = feedData
            lastFetched = Date()
            
            // Now gather local info and compute exposure
            await gatherLocalSystemInfo()
            
        } catch {
            self.error = "Failed to fetch SOFA feed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Local System Info
    func gatherLocalSystemInfo() async {
        let osVersion = await shellOutput("sw_vers -productVersion")
        let osBuild = await shellOutput("sw_vers -buildVersion")
        let hwModel = await shellOutput("sysctl -n hw.model")
        
        // Determine major version number from product version
        let majorStr = osVersion.split(separator: ".").first.map(String.init) ?? "0"
        let majorVersion = Int(majorStr) ?? 0
        
        // Get XProtect version
        let xProtectVersion = await shellOutput(
            "defaults read /Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Info.plist CFBundleShortVersionString 2>/dev/null"
        )
        let xProtectDate = await shellOutput(
            "stat -f '%Sm' -t '%Y-%m-%d' /Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Info.plist 2>/dev/null"
        )
        
        // Map OS name
        let osName: String
        switch majorVersion {
        case 26: osName = "macOS 16 Tahoe"
        case 15: osName = "macOS 15 Sequoia"
        case 14: osName = "macOS 14 Sonoma"
        case 13: osName = "macOS 13 Ventura"
        case 12: osName = "macOS 12 Monterey"
        default: osName = "macOS \(majorVersion)"
        }
        
        var sysInfo = LocalSystemInfo(
            osVersion: osVersion.trimmingCharacters(in: .whitespacesAndNewlines),
            osBuild: osBuild.trimmingCharacters(in: .whitespacesAndNewlines),
            osName: osName,
            majorVersion: majorVersion,
            hardwareModel: hwModel.trimmingCharacters(in: .whitespacesAndNewlines),
            xProtectVersion: xProtectVersion.isEmpty ? nil : xProtectVersion.trimmingCharacters(in: .whitespacesAndNewlines),
            xProtectDate: xProtectDate.isEmpty ? nil : xProtectDate.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        
        // Match against SOFA feed
        if let feed = feed {
            let matched = feed.osVersions.first { $0.majorVersion == majorVersion }
            sysInfo.matchedOSVersion = matched
            
            if let matched = matched {
                let isLatest = sysInfo.osVersion == matched.latest.productVersion
                sysInfo.isUpToDate = isLatest
                
                // Compute CVE exposure
                if !isLatest {
                    // Find which release the user is on
                    let currentRelease = matched.securityReleases.first {
                        $0.productVersion == sysInfo.osVersion
                    }
                    
                    // All CVEs fixed in newer releases but not in the user's version
                    var exposedCVEs: Set<String> = []
                    var activelyExploited: [String] = []
                    var daysBehind = 0
                    
                    // Collect CVEs from releases newer than the user's
                    for release in matched.securityReleases {
                        if release.productVersion > sysInfo.osVersion {
                            if let cves = release.cves {
                                exposedCVEs.formUnion(cves.keys)
                            }
                            if let exploited = release.activelyExploitedCVEs {
                                activelyExploited.append(contentsOf: exploited)
                            }
                        }
                    }
                    
                    // Also include latest release CVEs
                    if let cves = matched.latest.cves {
                        exposedCVEs.formUnion(cves.keys)
                    }
                    if let exploited = matched.latest.activelyExploitedCVEs {
                        activelyExploited.append(contentsOf: exploited)
                    }
                    
                    // Calculate days behind
                    if let currentDate = currentRelease?.releaseDateParsed,
                       let latestDate = matched.latest.releaseDateParsed {
                        daysBehind = Calendar.current.dateComponents([.day], from: currentDate, to: latestDate).day ?? 0
                    } else {
                        daysBehind = matched.latest.daysSinceRelease
                    }
                    
                    let uniqueExploited = Array(Set(activelyExploited))
                    
                    sysInfo.cveExposure = CVEExposure(
                        totalCVEs: exposedCVEs.count,
                        activelyExploited: uniqueExploited,
                        isLatest: false,
                        latestAvailable: matched.latest.productVersion,
                        daysBehind: daysBehind
                    )
                } else {
                    sysInfo.cveExposure = CVEExposure(
                        totalCVEs: 0,
                        activelyExploited: [],
                        isLatest: true,
                        latestAvailable: matched.latest.productVersion,
                        daysBehind: 0
                    )
                }
            }
        }
        
        localSystem = sysInfo
    }
    
    // MARK: - Shell Helper
    private func shellOutput(_ command: String) async -> String {
        return await withCheckedContinuation { continuation in
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-c", command]
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            
            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: output.trimmingCharacters(in: .whitespacesAndNewlines))
            } catch {
                continuation.resume(returning: "")
            }
        }
    }
    
    // MARK: - Summary Helpers
    
    var patchStatus: PatchStatus {
        guard let sys = localSystem else { return .unknown }
        guard let isUpToDate = sys.isUpToDate else { return .unknown }
        if isUpToDate { return .current }
        if let exposure = sys.cveExposure, !exposure.activelyExploited.isEmpty {
            return .critical
        }
        return .behind
    }
    
    var osVersionsAvailable: [SOFAOSVersion] {
        feed?.osVersions ?? []
    }
    
    enum PatchStatus {
        case current, behind, critical, unknown
        
        var color: Color {
            switch self {
            case .current: return .green
            case .behind: return .orange
            case .critical: return .red
            case .unknown: return .gray
            }
        }
        
        var icon: String {
            switch self {
            case .current: return "checkmark.shield.fill"
            case .behind: return "exclamationmark.shield.fill"
            case .critical: return "xmark.shield.fill"
            case .unknown: return "questionmark.diamond.fill"
            }
        }
        
        var label: String {
            switch self {
            case .current: return "Up to Date"
            case .behind: return "Update Available"
            case .critical: return "Critical — Actively Exploited"
            case .unknown: return "Unknown"
            }
        }
    }
}
