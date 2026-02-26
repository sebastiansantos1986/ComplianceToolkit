import Foundation
import Security
import SwiftUI
import CryptoKit

@MainActor
class ABMService: ObservableObject {
    @Published var credentials = ABMCredentials()
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var statusMessage = ""
    @Published var error: String?
    @Published var deviceCache: [String: ABMDevice] = [:] // serial -> device
    @Published var progress: Double = 0
    
    private var accessToken: String?
    private var tokenExpiry: Date?
    
    // MARK: - Authentication (JWT ES256 → OAuth token)
    func authenticate() async {
        guard credentials.isValid else {
            error = "ABM credentials incomplete"
            return
        }
        
        isLoading = true
        error = nil
        statusMessage = "Authenticating with Apple Business Manager…"
        
        do {
            let jwt = try buildJWT()
            let token = try await exchangeJWTForToken(jwt: jwt)
            accessToken = token
            tokenExpiry = Date().addingTimeInterval(3500) // ~1hr, refresh early
            isAuthenticated = true
            statusMessage = "ABM authenticated"
        } catch {
            self.error = "ABM auth failed: \(error.localizedDescription)"
            isAuthenticated = false
        }
        
        isLoading = false
    }
    
    func disconnect() {
        accessToken = nil
        tokenExpiry = nil
        isAuthenticated = false
        deviceCache = [:]
        statusMessage = ""
        error = nil
    }
    
    private func ensureAuth() async -> Bool {
        if let expiry = tokenExpiry, Date() < expiry, accessToken != nil {
            return true
        }
        await authenticate()
        return isAuthenticated
    }
    
    // MARK: - JWT Building (ES256)
    private func buildJWT() throws -> String {
        let now = Int(Date().timeIntervalSince1970)
        let exp = now + (86400 * 180) // 180 days
        let jti = UUID().uuidString
        
        let header: [String: Any] = [
            "alg": "ES256",
            "kid": credentials.keyID,
            "typ": "JWT"
        ]
        
        let payload: [String: Any] = [
            "sub": credentials.clientID,
            "aud": "https://account.apple.com/auth/oauth2/v2/token",
            "iat": now,
            "exp": exp,
            "jti": jti,
            "iss": credentials.clientID
        ]
        
        let headerB64 = try base64urlEncode(json: header)
        let payloadB64 = try base64urlEncode(json: payload)
        let signingInput = "\(headerB64).\(payloadB64)"
        
        let signature = try signES256(data: signingInput.data(using: .utf8)!)
        let sigB64 = base64urlEncode(data: signature)
        
        return "\(signingInput).\(sigB64)"
    }
    
    private func base64urlEncode(json: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        return base64urlEncode(data: data)
    }
    
    private func base64urlEncode(data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    
    // MARK: - ES256 Signing via CryptoKit
    private func signES256(data: Data) throws -> Data {
        let privateKey = try loadPrivateKey()
        let signature = try privateKey.signature(for: data)
        return signature.rawRepresentation // Already r||s (64 bytes)
    }
    
    private func loadPrivateKey() throws -> P256.Signing.PrivateKey {
        let pem = credentials.privateKey.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try PEM import directly (handles both SEC1 and PKCS8)
        if let key = try? P256.Signing.PrivateKey(pemRepresentation: pem) {
            return key
        }
        
        // Try stripping and re-adding headers
        var raw = pem
        let headers = [
            "-----BEGIN EC PRIVATE KEY-----", "-----END EC PRIVATE KEY-----",
            "-----BEGIN PRIVATE KEY-----", "-----END PRIVATE KEY-----",
        ]
        for h in headers { raw = raw.replacingOccurrences(of: h, with: "") }
        raw = raw.replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: " ", with: "")
        
        // Try as SEC1
        let sec1PEM = "-----BEGIN EC PRIVATE KEY-----\n\(raw)\n-----END EC PRIVATE KEY-----"
        if let key = try? P256.Signing.PrivateKey(pemRepresentation: sec1PEM) {
            return key
        }
        
        // Try as PKCS8
        let pkcs8PEM = "-----BEGIN PRIVATE KEY-----\n\(raw)\n-----END PRIVATE KEY-----"
        if let key = try? P256.Signing.PrivateKey(pemRepresentation: pkcs8PEM) {
            return key
        }
        
        // Try raw DER bytes
        if let derData = Data(base64Encoded: raw) {
            if let key = try? P256.Signing.PrivateKey(derRepresentation: derData) {
                return key
            }
            if let key = try? P256.Signing.PrivateKey(x963Representation: derData) {
                return key
            }
        }
        
        throw ABMError.invalidKey("Could not parse key. Paste the full PEM file contents including BEGIN/END lines.")
    }
    
    // MARK: - Token Exchange
    private func exchangeJWTForToken(jwt: String) async throws -> String {
        var components = URLComponents(string: "https://account.apple.com/auth/oauth2/token")!
        components.queryItems = [
            URLQueryItem(name: "grant_type", value: "client_credentials"),
            URLQueryItem(name: "client_id", value: credentials.clientID),
            URLQueryItem(name: "client_assertion_type", value: "urn:ietf:params:oauth:client-assertion-type:jwt-bearer"),
            URLQueryItem(name: "client_assertion", value: jwt),
            URLQueryItem(name: "scope", value: "business.api"),
        ]
        
        guard let url = components.url else { throw ABMError.invalidURL }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("account.apple.com", forHTTPHeaderField: "Host")
        request.timeoutInterval = 30
        
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        
        guard code == 200 else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ABMError.authFailed("HTTP \(code): \(body.prefix(200))")
        }
        
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let token = json["access_token"] as? String, !token.isEmpty else {
            throw ABMError.authFailed("No access_token in response")
        }
        
        return token
    }
    
    // MARK: - Device Lookup
    func lookupDevice(serial: String) async -> ABMDevice? {
        guard await ensureAuth(), let token = accessToken else { return nil }
        
        // Check cache
        if let cached = deviceCache[serial] { return cached }
        
        let deviceURL = "https://api-business.apple.com/v1/orgDevices/\(serial)"
        guard let url = URL(string: deviceURL) else { return nil }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let deviceData = json["data"] as? [String: Any],
                  let attrs = deviceData["attributes"] as? [String: Any] else { return nil }
            
            var device = ABMDevice(serial: serial)
            device.model = attrs["deviceModel"] as? String ?? ""
            device.productFamily = attrs["productFamily"] as? String ?? ""
            device.productType = attrs["productType"] as? String ?? ""
            device.color = attrs["color"] as? String ?? ""
            device.storage = attrs["deviceCapacity"] as? String ?? ""
            device.partNumber = attrs["partNumber"] as? String ?? ""
            device.status = attrs["status"] as? String ?? ""
            device.addedToOrg = parseISO8601(attrs["addedToOrgDateTime"] as? String)
            
            // Fetch coverage
            device.coverage = await fetchCoverage(serial: serial, token: token)
            
            deviceCache[serial] = device
            return device
        } catch {
            return nil
        }
    }
    
    // MARK: - Coverage Lookup
    private func fetchCoverage(serial: String, token: String) async -> [ABMCoverage] {
        let coverageURL = "https://api-business.apple.com/v1/orgDevices/\(serial)/appleCareCoverage"
        guard let url = URL(string: coverageURL) else { return [] }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let items = json["data"] as? [[String: Any]] else { return [] }
            
            return items.compactMap { item -> ABMCoverage? in
                guard let attrs = item["attributes"] as? [String: Any] else { return nil }
                
                var cov = ABMCoverage()
                cov.description = attrs["description"] as? String ?? ""
                cov.agreementNumber = attrs["agreementNumber"] as? String ?? ""
                cov.startDate = parseISO8601(attrs["startDateTime"] as? String)
                cov.endDate = parseISO8601(attrs["endDateTime"] as? String)
                cov.status = attrs["status"] as? String ?? ""
                cov.isCanceled = attrs["isCanceled"] as? Bool ?? false
                cov.paymentType = attrs["paymentType"] as? String ?? ""
                cov.cancelDate = parseISO8601(attrs["contractCancelDateTime"] as? String)
                return cov
            }
        } catch {
            return []
        }
    }
    
    // MARK: - Bulk Lookup (cross-reference with Jamf fleet)
    func lookupFleet(serials: [String]) async {
        guard await ensureAuth() else { return }
        
        isLoading = true
        statusMessage = "Looking up \(serials.count) devices in ABM…"
        progress = 0
        
        let total = serials.count
        let batchSize = 5 // Don't hammer Apple's API
        
        for batchStart in stride(from: 0, to: total, by: batchSize) {
            let batchEnd = min(batchStart + batchSize, total)
            let batch = Array(serials[batchStart..<batchEnd])
            
            await withTaskGroup(of: Void.self) { group in
                for serial in batch where !serial.isEmpty {
                    group.addTask {
                        _ = await self.lookupDevice(serial: serial)
                    }
                }
            }
            
            progress = Double(batchEnd) / Double(total)
            statusMessage = "ABM lookup: \(batchEnd)/\(total)"
            
            // Rate limit
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        
        statusMessage = "ABM: \(deviceCache.count) devices loaded"
        isLoading = false
    }
    
    // MARK: - Helpers
    private func parseISO8601(_ str: String?) -> Date? {
        guard let str = str, !str.isEmpty else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = formatter.date(from: str) { return d }
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: str)
    }
}

// MARK: - Errors
enum ABMError: LocalizedError {
    case invalidKey(String)
    case signingFailed(String)
    case authFailed(String)
    case invalidURL
    
    var errorDescription: String? {
        switch self {
        case .invalidKey(let msg): return "Invalid private key: \(msg)"
        case .signingFailed(let msg): return "JWT signing failed: \(msg)"
        case .authFailed(let msg): return "ABM auth failed: \(msg)"
        case .invalidURL: return "Invalid URL"
        }
    }
}
