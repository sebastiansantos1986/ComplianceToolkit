import Foundation

// MARK: - Shell Executor
class ShellExecutor {
    
    struct ShellResult {
        let output: String
        let error: String
        let exitCode: Int32
    }
    
    /// Execute a shell command and return the result
    static func execute(_ command: String) async -> ShellResult {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let outputPipe = Pipe()
                let errorPipe = Pipe()
                
                process.executableURL = URL(fileURLWithPath: "/bin/zsh")
                process.arguments = ["-c", command]
                process.standardOutput = outputPipe
                process.standardError = errorPipe
                
                do {
                    try process.run()
                    process.waitUntilExit()
                    
                    let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                    let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                    
                    let output = String(data: outputData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let error = String(data: errorData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    
                    continuation.resume(returning: ShellResult(
                        output: output,
                        error: error,
                        exitCode: process.terminationStatus
                    ))
                } catch {
                    continuation.resume(returning: ShellResult(
                        output: "",
                        error: error.localizedDescription,
                        exitCode: -1
                    ))
                }
            }
        }
    }
    
    /// Execute a command and return just the trimmed output
    static func quickRun(_ command: String) async -> String {
        let result = await execute(command)
        return result.output
    }
    
    /// Read a defaults/plist value
    static func readDefaults(domain: String, key: String) async -> String {
        return await quickRun("defaults read \(domain) \(key) 2>/dev/null")
    }
    
    /// Read a system profiler value
    static func systemProfiler(dataType: String) async -> String {
        return await quickRun("system_profiler \(dataType) 2>/dev/null")
    }
    
    /// Get code signing info for an app
    static func codeSignInfo(path: String) async -> ShellResult {
        return await execute("codesign -dr - \"\(path)\" 2>&1")
    }
    
    /// Get bundle identifier from app
    static func bundleIdentifier(path: String) async -> String {
        return await quickRun("/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' '\(path)/Contents/Info.plist' 2>/dev/null")
    }
    
    /// Get team identifier from code signing
    static func teamIdentifier(path: String) async -> String {
        let output = await quickRun("codesign -dv \"\(path)\" 2>&1 | grep 'TeamIdentifier=' | cut -d= -f2")
        return output
    }
    
    /// Get code requirement
    static func codeRequirement(path: String) async -> String {
        let result = await execute("codesign -dr - \"\(path)\" 2>&1")
        let output = result.output + result.error
        
        if let range = output.range(of: "designated => ") {
            return String(output[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }
    
    /// Check if SIP is enabled
    static func sipStatus() async -> Bool {
        let output = await quickRun("csrutil status")
        return output.contains("enabled")
    }
    
    /// Get macOS version
    static func macOSVersion() async -> (major: Int, minor: Int, patch: Int) {
        let output = await quickRun("sw_vers -productVersion")
        let components = output.split(separator: ".").compactMap { Int($0) }
        return (
            major: components.count > 0 ? components[0] : 0,
            minor: components.count > 1 ? components[1] : 0,
            patch: components.count > 2 ? components[2] : 0
        )
    }
}
