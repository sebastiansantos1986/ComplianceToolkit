import Foundation
import Combine

// MARK: - CIS Scanner
@MainActor
class CISScanner: ObservableObject {
    @Published var results: [CISCheckResult] = []
    @Published var isScanning = false
    @Published var progress: Double = 0
    @Published var currentCheck: String = ""
    @Published var scanDuration: TimeInterval = 0
    
    private var startTime: Date?
    
    /// Run all applicable CIS checks
    func runScan(version: BenchmarkVersion, level: CISLevel) async {
        isScanning = true
        results = []
        progress = 0
        startTime = Date()
        
        let checks = CISBenchmarkDatabase.checks(for: version, level: level)
        let total = Double(checks.count)
        
        for (index, check) in checks.enumerated() {
            currentCheck = "\(check.id) - \(check.title)"
            
            let result = await runCheck(check)
            results.append(result)
            
            progress = Double(index + 1) / total
        }
        
        if let start = startTime {
            scanDuration = Date().timeIntervalSince(start)
        }
        
        currentCheck = ""
        isScanning = false
    }
    
    /// Run a single CIS check
    func runCheck(_ check: CISCheck) async -> CISCheckResult {
        let shellResult = await ShellExecutor.execute(check.checkCommand)
        
        let status: ComplianceStatus
        let actualValue: String
        
        if shellResult.exitCode == -1 {
            status = .error
            actualValue = "Error: \(shellResult.error)"
        } else {
            actualValue = shellResult.output.isEmpty ? shellResult.error : shellResult.output
            status = evaluateResult(
                actual: actualValue,
                expected: check.expectedValue,
                comparison: check.comparisonType
            )
        }
        
        return CISCheckResult(
            id: check.id,
            check: check,
            status: status,
            actualValue: actualValue,
            timestamp: Date(),
            details: shellResult.error.isEmpty ? nil : shellResult.error
        )
    }
    
    /// Evaluate a check result against expected value
    private func evaluateResult(actual: String, expected: String, comparison: ComparisonType) -> ComplianceStatus {
        let trimmedActual = actual.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExpected = expected.trimmingCharacters(in: .whitespacesAndNewlines)
        
        switch comparison {
        case .equals:
            return trimmedActual == trimmedExpected ? .pass : .fail
            
        case .contains:
            return trimmedActual.contains(trimmedExpected) ? .pass : .fail
            
        case .notContains:
            return !trimmedActual.contains(trimmedExpected) ? .pass : .fail
            
        case .greaterThanOrEqual:
            guard let actualNum = Double(trimmedActual),
                  let expectedNum = Double(trimmedExpected) else {
                return trimmedActual.isEmpty ? .fail : .unknown
            }
            return actualNum >= expectedNum ? .pass : .fail
            
        case .lessThanOrEqual:
            guard let actualNum = Double(trimmedActual),
                  let expectedNum = Double(trimmedExpected) else {
                return trimmedActual.isEmpty ? .fail : .unknown
            }
            return actualNum <= expectedNum && actualNum > 0 ? .pass : .fail
            
        case .regex:
            guard let regex = try? NSRegularExpression(pattern: trimmedExpected) else { return .unknown }
            let range = NSRange(trimmedActual.startIndex..., in: trimmedActual)
            return regex.firstMatch(in: trimmedActual, range: range) != nil ? .pass : .fail
            
        case .boolTrue:
            let trueValues = ["1", "true", "yes", "on", "enabled"]
            return trueValues.contains(trimmedActual.lowercased()) ? .pass : .fail
            
        case .boolFalse:
            let falseValues = ["0", "false", "no", "off", "disabled", ""]
            return falseValues.contains(trimmedActual.lowercased()) ? .pass : .fail
            
        case .exists:
            return !trimmedActual.isEmpty ? .pass : .fail
            
        case .notExists:
            return trimmedActual.isEmpty ? .pass : .fail
        }
    }
    
    /// Generate remediation profiles for failed checks
    func generateRemediationProfiles() -> [ConfigurationProfile] {
        let failedChecks = results.filter { $0.status == .fail && $0.check.remediationProfile != nil }
        
        // Group by payload type to consolidate profiles
        var payloadsByType: [PayloadType: [ProfilePayload]] = [:]
        
        for result in failedChecks {
            if let payload = result.check.remediationProfile {
                if payloadsByType[payload.payloadType] != nil {
                    payloadsByType[payload.payloadType]?.append(payload)
                } else {
                    payloadsByType[payload.payloadType] = [payload]
                }
            }
        }
        
        var profiles: [ConfigurationProfile] = []
        
        for (payloadType, payloads) in payloadsByType {
            // Merge settings from all payloads of the same type
            var mergedSettings: [PayloadSetting] = []
            for payload in payloads {
                mergedSettings.append(contentsOf: payload.settings)
            }
            
            let consolidatedPayload = ProfilePayload(
                payloadType: payloadType,
                displayName: "CIS Remediation - \(payloadType.displayName)",
                identifier: "com.compliancetoolkit.remediation.\(payloadType.rawValue.replacingOccurrences(of: ".", with: "-"))",
                settings: mergedSettings
            )
            
            let profile = ConfigurationProfile(
                displayName: "CIS Remediation - \(payloadType.displayName)",
                identifier: "com.compliancetoolkit.remediation.\(payloadType.rawValue.replacingOccurrences(of: ".", with: "-"))",
                organization: "Compliance Toolkit",
                description: "Auto-generated remediation profile for CIS benchmark compliance",
                payloads: [consolidatedPayload],
                scope: .system,
                removalPolicy: .withAuth
            )
            
            profiles.append(profile)
        }
        
        return profiles
    }
    
    /// Export scan results as JSON
    func exportResultsJSON() -> Data? {
        let exportData = results.map { result -> [String: Any] in
            return [
                "id": result.check.id,
                "title": result.check.title,
                "level": result.check.level.rawValue,
                "category": result.check.category.shortName,
                "status": result.status.rawValue,
                "actualValue": result.actualValue,
                "expectedValue": result.check.expectedValue,
                "timestamp": ISO8601DateFormatter().string(from: result.timestamp),
                "canRemediate": result.canRemediate,
                "rationale": result.check.rationale ?? "",
                "impact": result.check.impact ?? ""
            ]
        }
        
        let report: [String: Any] = [
            "scanDate": ISO8601DateFormatter().string(from: Date()),
            "scanDuration": scanDuration,
            "totalChecks": results.count,
            "passed": results.filter { $0.status == .pass }.count,
            "failed": results.filter { $0.status == .fail }.count,
            "unknown": results.filter { $0.status == .unknown }.count,
            "complianceScore": results.isEmpty ? 0 : (Double(results.filter { $0.status == .pass }.count) / Double(results.count) * 100),
            "results": exportData
        ]
        
        return try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
    }
    
    /// Export scan results as CSV
    func exportResultsCSV() -> String {
        var csv = "Check ID,Title,Level,Category,Status,Actual Value,Expected Value,Can Remediate,Rationale\n"
        
        for result in results {
            let row = [
                result.check.id,
                result.check.title.replacingOccurrences(of: ",", with: ";"),
                result.check.level.rawValue,
                result.check.category.shortName.replacingOccurrences(of: ",", with: ";"),
                result.status.rawValue,
                result.actualValue.replacingOccurrences(of: ",", with: ";").replacingOccurrences(of: "\n", with: " "),
                result.check.expectedValue,
                result.canRemediate ? "Yes" : "No",
                (result.check.rationale ?? "").replacingOccurrences(of: ",", with: ";")
            ].joined(separator: ",")
            csv += row + "\n"
        }
        
        return csv
    }
}
