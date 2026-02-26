import Foundation
import SwiftUI

// MARK: - ABM Credentials
struct ABMCredentials {
    var clientID: String = ""
    var keyID: String = ""
    var privateKey: String = ""
    
    var isValid: Bool {
        !clientID.isEmpty && !keyID.isEmpty && !privateKey.isEmpty
    }
}

// MARK: - ABM Device
struct ABMDevice {
    let serial: String
    var model: String = ""
    var productFamily: String = ""
    var productType: String = ""
    var color: String = ""
    var storage: String = ""
    var partNumber: String = ""
    var status: String = ""
    var addedToOrg: Date?
    var activationLock: Bool = false
    var coverage: [ABMCoverage] = []
    
    // MARK: Warranty Status
    var warrantyStatus: WarrantyStatus {
        guard !coverage.isEmpty else { return .unknown }
        
        let now = Date()
        
        // Check for active AppleCare (longest coverage)
        let activeCoverage = coverage.filter { !$0.isCanceled && $0.endDate != nil && $0.endDate! > now }
        
        if let best = activeCoverage.sorted(by: { ($0.endDate ?? .distantPast) > ($1.endDate ?? .distantPast) }).first {
            let daysRemaining = Calendar.current.dateComponents([.day], from: now, to: best.endDate!).day ?? 0
            if daysRemaining <= 90 {
                return .expiringSoon(daysRemaining, best.description)
            }
            return .active(best.endDate!, best.description)
        }
        
        // All coverage expired
        let expired = coverage.filter { !$0.isCanceled && $0.endDate != nil && $0.endDate! <= now }
        if let last = expired.sorted(by: { ($0.endDate ?? .distantPast) > ($1.endDate ?? .distantPast) }).first {
            return .expired(last.endDate!, last.description)
        }
        
        return .noCoverage
    }
    
    enum WarrantyStatus {
        case active(Date, String)
        case expiringSoon(Int, String)
        case expired(Date, String)
        case noCoverage
        case unknown
        
        var color: Color {
            switch self {
            case .active: return .green
            case .expiringSoon: return .orange
            case .expired: return .red
            case .noCoverage: return .red
            case .unknown: return .gray
            }
        }
        
        var icon: String {
            switch self {
            case .active: return "checkmark.shield.fill"
            case .expiringSoon: return "exclamationmark.shield.fill"
            case .expired: return "xmark.shield.fill"
            case .noCoverage: return "xmark.shield.fill"
            case .unknown: return "questionmark.diamond"
            }
        }
        
        var label: String {
            switch self {
            case .active(let date, _):
                return "Active until \(date.formatted(date: .abbreviated, time: .omitted))"
            case .expiringSoon(let days, _):
                return "Expires in \(days) days"
            case .expired(let date, _):
                return "Expired \(date.formatted(date: .abbreviated, time: .omitted))"
            case .noCoverage:
                return "No Coverage"
            case .unknown:
                return "Unknown"
            }
        }
        
        var shortLabel: String {
            switch self {
            case .active: return "Active"
            case .expiringSoon(let days, _): return "\(days)d left"
            case .expired: return "Expired"
            case .noCoverage: return "None"
            case .unknown: return "—"
            }
        }
        
        var coverageName: String {
            switch self {
            case .active(_, let name), .expiringSoon(_, let name), .expired(_, let name):
                return name
            default: return ""
            }
        }
    }
}

// MARK: - ABM Coverage
struct ABMCoverage: Identifiable {
    let id = UUID()
    var description: String = ""
    var agreementNumber: String = ""
    var startDate: Date?
    var endDate: Date?
    var status: String = ""
    var isCanceled: Bool = false
    var paymentType: String = ""
    var cancelDate: Date?
    
    var isActive: Bool {
        status.uppercased() == "ACTIVE" && !isCanceled
    }
}
