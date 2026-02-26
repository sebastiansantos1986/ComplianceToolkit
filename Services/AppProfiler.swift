import Foundation
import AppKit

// MARK: - App Profiler
@MainActor
class AppProfiler: ObservableObject {
    @Published var entries: [PPPCEntry] = []
    @Published var backgroundItems: [BackgroundItemEntry] = []
    @Published var isProcessing = false
    @Published var lastError: String?
    
    /// Profile an application from a file URL (drag & drop)
    func profileApp(at url: URL) async -> PPPCEntry? {
        isProcessing = true
        lastError = nil
        
        defer { isProcessing = false }
        
        let path = url.path
        
        // Get bundle identifier
        let bundleID = await ShellExecutor.bundleIdentifier(path: path)
        guard !bundleID.isEmpty else {
            lastError = "Could not determine bundle identifier for \(url.lastPathComponent)"
            return nil
        }
        
        // Get display name
        let displayName = url.deletingPathExtension().lastPathComponent
        
        // Get code requirement
        let codeReq = await ShellExecutor.codeRequirement(path: path)
        
        // Get team identifier
        let teamID = await ShellExecutor.teamIdentifier(path: path)
        
        // Get signing identity
        let signingInfo = await ShellExecutor.execute("codesign -dv \"\(path)\" 2>&1 | grep 'Authority=' | head -1 | cut -d= -f2")
        let signingIdentifier = signingInfo.output
        
        // Check notarization
        let notarizationResult = await ShellExecutor.execute("spctl -a -vv \"\(path)\" 2>&1")
        let isNotarized = notarizationResult.output.contains("Notarized") || notarizationResult.error.contains("Notarized")
        
        // Get version
        let version = await ShellExecutor.quickRun("/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' '\(path)/Contents/Info.plist' 2>/dev/null")
        
        // Get icon path
        let iconName = await ShellExecutor.quickRun("/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' '\(path)/Contents/Info.plist' 2>/dev/null")
        var iconPath: String? = nil
        if !iconName.isEmpty {
            let iconFile = iconName.hasSuffix(".icns") ? iconName : "\(iconName).icns"
            iconPath = "\(path)/Contents/Resources/\(iconFile)"
        }
        
        let appInfo = AppInfo(
            bundleIdentifier: bundleID,
            displayName: displayName,
            path: path,
            codeRequirement: codeReq,
            signingIdentifier: signingIdentifier,
            teamIdentifier: teamID,
            iconPath: iconPath,
            version: version.isEmpty ? nil : version,
            isNotarized: isNotarized
        )
        
        // Create entry with common services unchecked
        let entry = PPPCEntry(
            appInfo: appInfo,
            services: []
        )
        
        return entry
    }
    
    /// Profile multiple apps
    func profileApps(at urls: [URL]) async {
        for url in urls {
            if let entry = await profileApp(at: url) {
                entries.append(entry)
            }
        }
    }
    
    /// Discover installed applications that might need PPPC profiles
    func discoverInstalledApps() async -> [URL] {
        let paths = ["/Applications", "/Applications/Utilities"]
        var appURLs: [URL] = []
        
        for path in paths {
            let result = await ShellExecutor.quickRun("ls -d \"\(path)\"/*.app 2>/dev/null")
            let apps = result.split(separator: "\n").map { String($0) }
            appURLs.append(contentsOf: apps.map { URL(fileURLWithPath: $0) })
        }
        
        return appURLs
    }
    
    /// Generate a PPPC configuration profile from entries
    func generatePPPCProfile(
        displayName: String = "PPPC Configuration",
        organization: String = ""
    ) -> ConfigurationProfile {
        return PPPCProfileGenerator.generateProfile(
            entries: entries,
            displayName: displayName,
            identifier: "com.compliancetoolkit.pppc.\(UUID().uuidString.prefix(8))",
            organization: organization
        )
    }
    
    /// Generate a background items profile
    func generateBackgroundItemsProfile(
        displayName: String = "Background Items Management",
        organization: String = ""
    ) -> ConfigurationProfile {
        return PPPCProfileGenerator.generateBackgroundItemsProfile(
            items: backgroundItems,
            displayName: displayName,
            identifier: "com.compliancetoolkit.bgitems.\(UUID().uuidString.prefix(8))",
            organization: organization
        )
    }
    
    /// Get app icon as NSImage
    static func appIcon(for appInfo: AppInfo) -> NSImage? {
        if let iconPath = appInfo.iconPath {
            return NSImage(contentsOfFile: iconPath)
        }
        return NSWorkspace.shared.icon(forFile: appInfo.path)
    }
}
