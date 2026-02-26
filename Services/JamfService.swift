import Foundation
import SwiftUI
import Security

@MainActor
class JamfService: ObservableObject {
    @Published var credentials = JamfCredentials.empty
    @Published var token: JamfOAuthToken?
    @Published var computers: [JamfComputer] = []
    @Published var fleetSummary = FleetSummary()
    @Published var isLoading = false
    @Published var isAuthenticated = false
    @Published var error: String?
    @Published var statusMessage: String = ""
    @Published var progress: Double = 0
    
    private let keychainService = "com.compliancetoolkit.jamf"
    
    init() {
        loadCredentials()
    }
    
    // MARK: - Authentication
    func authenticate() async {
        guard credentials.isValid else {
            error = "Please fill in all credential fields"
            return
        }
        
        isLoading = true
        error = nil
        statusMessage = "Authenticating with Jamf Pro…"
        
        do {
            let url = URL(string: "\(credentials.normalizedURL)/api/oauth/token")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            
            let body = "grant_type=client_credentials&client_id=\(credentials.clientID)&client_secret=\(credentials.clientSecret)"
            request.httpBody = body.data(using: .utf8)
            request.timeoutInterval = 15
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                error = "Invalid response from Jamf Pro"
                isLoading = false
                return
            }
            
            guard httpResponse.statusCode == 200 else {
                if httpResponse.statusCode == 401 {
                    error = "Authentication failed — check your Client ID and Secret"
                } else if httpResponse.statusCode == 404 {
                    error = "OAuth endpoint not found — check your Jamf URL"
                } else {
                    error = "Authentication failed (HTTP \(httpResponse.statusCode))"
                }
                isLoading = false
                return
            }
            
            var tokenResponse = try JSONDecoder().decode(JamfOAuthToken.self, from: data)
            tokenResponse.expiresAt = Date().addingTimeInterval(TimeInterval(tokenResponse.expiresIn - 30))
            token = tokenResponse
            isAuthenticated = true
            statusMessage = "Authenticated successfully"
            
            // Save credentials on successful auth
            saveCredentials()
            
        } catch {
            self.error = "Connection error: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Fetch Computers
    func fetchComputers() async {
        guard isAuthenticated, let token = token, !token.isExpired else {
            statusMessage = "Authenticating…"
            await authenticate()
            guard isAuthenticated else { return }
            return await fetchComputers()
        }
        
        isLoading = true
        error = nil
        computers = []
        progress = 0
        statusMessage = "Fetching computer inventory…"
        
        var allComputers: [JamfComputer] = []
        var page = 0
        let pageSize = 100
        var totalFetched = 0
        var totalCount = 0
        
        do {
            // Paginated fetch
            repeat {
                let sections = "GENERAL,HARDWARE,OPERATING_SYSTEM,USER_AND_LOCATION,SECURITY"
                let urlStr = "\(credentials.normalizedURL)/api/v1/computers-inventory?section=\(sections)&page=\(page)&page-size=\(pageSize)&sort=general.name%3Aasc"
                
                guard let url = URL(string: urlStr) else {
                    error = "Invalid URL"
                    isLoading = false
                    return
                }
                
                var request = URLRequest(url: url)
                request.setValue("Bearer \(token.accessToken)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Accept")
                request.timeoutInterval = 30
                
                let (data, response) = try await URLSession.shared.data(for: request)
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    error = "Invalid response"
                    isLoading = false
                    return
                }
                
                if httpResponse.statusCode == 401 {
                    // Token expired, re-auth
                    isAuthenticated = false
                    await authenticate()
                    guard isAuthenticated else { return }
                    continue
                }
                
                guard httpResponse.statusCode == 200 else {
                    error = "Failed to fetch computers (HTTP \(httpResponse.statusCode))"
                    isLoading = false
                    return
                }
                
                let inventoryResponse = try JSONDecoder().decode(JamfComputerInventoryResponse.self, from: data)
                
                if page == 0 {
                    totalCount = inventoryResponse.totalCount ?? inventoryResponse.results.count
                }
                
                allComputers.append(contentsOf: inventoryResponse.results)
                totalFetched += inventoryResponse.results.count
                
                if totalCount > 0 {
                    progress = Double(totalFetched) / Double(totalCount)
                }
                statusMessage = "Fetched \(totalFetched) of \(totalCount) computers…"
                
                // Update UI periodically
                if page % 3 == 0 {
                    computers = allComputers
                }
                
                page += 1
                
                // Stop if we got fewer results than page size
                if inventoryResponse.results.count < pageSize { break }
                
            } while totalFetched < totalCount
            
            computers = allComputers
            computeFleetSummary()
            statusMessage = "Loaded \(computers.count) computers"
            
        } catch {
            self.error = "Fetch error: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Fleet Summary
    private func computeFleetSummary() {
        var summary = FleetSummary()
        summary.total = computers.count
        
        var years = Set<Int>()
        var osVersions = Set<String>()
        var osCounts: [String: Int] = [:]
        var modelCounts: [String: Int] = [:]
        var deptCounts: [String: Int] = [:]
        
        for computer in computers {
            switch computer.checkInStatus {
            case .active: summary.active += 1
            case .recent: summary.recent += 1
            case .stale: summary.stale += 1
            case .inactive: summary.inactive += 1
            case .unknown: summary.unknown += 1
            }
            
            if let year = computer.lastCheckInYear {
                years.insert(year)
            }
            
            let os = computer.operatingSystem?.displayVersion ?? "Unknown"
            osCounts[os, default: 0] += 1
            if let ver = computer.operatingSystem?.version, !ver.isEmpty {
                osVersions.insert(ver)
            }
            
            let model = computer.hardware?.model ?? "Unknown"
            modelCounts[model, default: 0] += 1
            
            let dept = computer.userAndLocation?.department ?? "Unassigned"
            if !dept.isEmpty {
                deptCounts[dept, default: 0] += 1
            }
            
            // Security
            if computer.isFileVaultEnabled == true { summary.fileVaultEnabled += 1 }
            else if computer.isFileVaultEnabled == false { summary.fileVaultDisabled += 1 }
            if computer.isSIPEnabled == true { summary.sipEnabled += 1 }
            else if computer.isSIPEnabled == false { summary.sipDisabled += 1 }
            if computer.isGatekeeperEnabled == true { summary.gatekeeperEnabled += 1 }
            else if computer.isGatekeeperEnabled == false { summary.gatekeeperDisabled += 1 }
            if computer.isFirewallEnabled == true { summary.firewallEnabled += 1 }
            else if computer.isFirewallEnabled == false { summary.firewallDisabled += 1 }
            if computer.isSupervised == true { summary.supervised += 1 }
            if computer.isMDMCapable == true { summary.mdmCapable += 1 }
            if computer.isAppleSilicon { summary.appleSilicon += 1 }
            let userName = computer.userAndLocation?.username ?? ""
            let realName = computer.userAndLocation?.realname ?? ""
            if userName.isEmpty && realName.isEmpty { summary.noAssignedUser += 1 }
        }
        
        summary.availableYears = years.sorted(by: >)
        summary.availableOSVersions = osVersions.sorted(by: >)
        summary.osCounts = osCounts
        summary.modelCounts = modelCounts
        summary.departmentCounts = deptCounts
        
        fleetSummary = summary
    }
    
    // MARK: - Credential Storage (UserDefaults for URL/ID, Keychain for secret)
    func saveCredentials() {
        UserDefaults.standard.set(credentials.serverURL, forKey: "\(keychainService).serverURL")
        UserDefaults.standard.set(credentials.clientID, forKey: "\(keychainService).clientID")
        
        // Save secret to Keychain
        let secretData = credentials.clientSecret.data(using: .utf8)!
        
        // Delete existing
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "clientSecret"
        ]
        SecItemDelete(deleteQuery as CFDictionary)
        
        // Add new
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "clientSecret",
            kSecValueData as String: secretData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
    }
    
    func loadCredentials() {
        credentials.serverURL = UserDefaults.standard.string(forKey: "\(keychainService).serverURL") ?? ""
        credentials.clientID = UserDefaults.standard.string(forKey: "\(keychainService).clientID") ?? ""
        
        // Load secret from Keychain
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "clientSecret",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data,
           let secret = String(data: data, encoding: .utf8) {
            credentials.clientSecret = secret
        }
    }
    
    func clearCredentials() {
        credentials = .empty
        token = nil
        isAuthenticated = false
        computers = []
        
        UserDefaults.standard.removeObject(forKey: "\(keychainService).serverURL")
        UserDefaults.standard.removeObject(forKey: "\(keychainService).clientID")
        
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: "clientSecret"
        ]
        SecItemDelete(deleteQuery as CFDictionary)
    }
    
    // MARK: - Disconnect
    func disconnect() {
        token = nil
        isAuthenticated = false
        computers = []
        fleetSummary = FleetSummary()
        statusMessage = ""
        error = nil
    }
    
    // MARK: - MDM Commands
    @Published var actionResult: ActionResult?
    @Published var bulkProgress: BulkProgress?
    @Published var actionLog: [ActionResult] = []
    
    struct ActionResult: Identifiable {
        let id = UUID()
        let success: Bool
        let message: String
        let computerName: String
        let timestamp = Date()
    }
    
    struct BulkProgress {
        var total: Int
        var completed: Int
        var succeeded: Int
        var failed: Int
        var currentName: String
        var isRunning: Bool
        
        var progress: Double {
            total > 0 ? Double(completed) / Double(total) : 0
        }
    }
    
    // MARK: - Helper: Make Authenticated Request
    private func makeRequest(url: URL, method: String = "POST", body: Data? = nil, contentType: String = "application/json") async throws -> (Data, Int) {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(self.token?.accessToken ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body = body {
            request.httpBody = body
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        request.timeoutInterval = 15
        
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        return (data, code)
    }
    
    private func ensureAuth() async -> Bool {
        if let token = token, !token.isExpired { return true }
        await authenticate()
        return isAuthenticated
    }
    
    // MARK: - Flush Pending/Failed Commands (Classic API)
    func flushCommands(computer: JamfComputer, status: String = "Pending+Failed") async -> Bool {
        guard await ensureAuth() else { return false }
        
        let compID = computer.computerId
        // Classic API endpoint for flushing commands
        let urlStr = "\(credentials.normalizedURL)/JSSResource/commandflush/computers/id/\(compID)/status/\(status)"
        guard let url = URL(string: urlStr) else { return false }
        
        do {
            let (_, code) = try await makeRequest(url: url, method: "DELETE")
            return code >= 200 && code < 300
        } catch {
            return false
        }
    }
    
    // MARK: - Redeploy Framework (single)
    func redeployFramework(computer: JamfComputer) async {
        guard await ensureAuth() else { return }
        
        let compID = computer.computerId
        let urlStr = "\(credentials.normalizedURL)/api/v1/jamf-management-framework/redeploy/\(compID)"
        guard let url = URL(string: urlStr) else {
            logAction(success: false, message: "Invalid URL", name: computer.displayName)
            return
        }
        
        do {
            let (_, code) = try await makeRequest(url: url)
            if code == 200 || code == 202 {
                logAction(success: true, message: "Redeploy sent (HTTP \(code))", name: computer.displayName)
            } else {
                logAction(success: false, message: "Redeploy failed (HTTP \(code))", name: computer.displayName)
            }
        } catch {
            logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
        }
    }
    
    // MARK: - Renew MDM Profile
    func renewMDMProfile(computer: JamfComputer) async {
        guard await ensureAuth() else { return }
        
        // Uses the MDM command to renew the profile
        let urlStr = "\(credentials.normalizedURL)/api/v1/mdm/commands"
        guard let url = URL(string: urlStr) else { return }
        
        let body: [String: Any] = [
            "clientData": [
                "managementId": computer.general?.managementId ?? computer.computerId
            ],
            "commandData": [
                "commandType": "ProfileRenewal"
            ]
        ]
        let bodyData = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, code) = try await makeRequest(url: url, body: bodyData)
            if code >= 200 && code < 300 {
                logAction(success: true, message: "MDM Profile renewal sent (HTTP \(code))", name: computer.displayName)
            } else {
                logAction(success: false, message: "Profile renewal failed (HTTP \(code))", name: computer.displayName)
            }
        } catch {
            logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
        }
    }
    
    // MARK: - Bulk Operations
    func bulkFlushAndRedeploy(computers: [JamfComputer], flushFirst: Bool = true) async {
        guard await ensureAuth() else { return }
        
        let total = computers.count
        bulkProgress = BulkProgress(total: total, completed: 0, succeeded: 0, failed: 0, currentName: "", isRunning: true)
        actionLog = []
        
        for (index, computer) in computers.enumerated() {
            bulkProgress?.currentName = computer.displayName
            bulkProgress?.completed = index
            
            // Step 1: Flush pending/failed commands
            if flushFirst {
                let flushed = await flushCommands(computer: computer)
                if flushed {
                    logAction(success: true, message: "Flushed pending commands", name: computer.displayName)
                }
                // Small delay to not hammer the API
                try? await Task.sleep(nanoseconds: 300_000_000) // 0.3s
            }
            
            // Step 2: Redeploy framework
            let compID = computer.computerId
            let urlStr = "\(credentials.normalizedURL)/api/v1/jamf-management-framework/redeploy/\(compID)"
            guard let url = URL(string: urlStr) else {
                bulkProgress?.failed += 1
                logAction(success: false, message: "Invalid URL", name: computer.displayName)
                continue
            }
            
            do {
                let (_, code) = try await makeRequest(url: url)
                if code == 200 || code == 202 {
                    bulkProgress?.succeeded += 1
                    logAction(success: true, message: "Redeploy sent (HTTP \(code))", name: computer.displayName)
                } else {
                    bulkProgress?.failed += 1
                    logAction(success: false, message: "Redeploy failed (HTTP \(code))", name: computer.displayName)
                }
            } catch {
                bulkProgress?.failed += 1
                logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
            }
            
            // Rate limit: 0.5s between requests
            try? await Task.sleep(nanoseconds: 500_000_000)
        }
        
        bulkProgress?.completed = total
        bulkProgress?.isRunning = false
        
        let s = bulkProgress?.succeeded ?? 0
        let f = bulkProgress?.failed ?? 0
        actionResult = ActionResult(success: f == 0, message: "Bulk complete: \(s) succeeded, \(f) failed out of \(total)", computerName: "Bulk Operation")
    }
    
    func bulkFlushOnly(computers: [JamfComputer]) async {
        guard await ensureAuth() else { return }
        
        let total = computers.count
        bulkProgress = BulkProgress(total: total, completed: 0, succeeded: 0, failed: 0, currentName: "", isRunning: true)
        actionLog = []
        
        for (index, computer) in computers.enumerated() {
            bulkProgress?.currentName = computer.displayName
            bulkProgress?.completed = index
            
            let flushed = await flushCommands(computer: computer)
            if flushed {
                bulkProgress?.succeeded += 1
                logAction(success: true, message: "Commands flushed", name: computer.displayName)
            } else {
                bulkProgress?.failed += 1
                logAction(success: false, message: "Flush failed", name: computer.displayName)
            }
            
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        
        bulkProgress?.completed = total
        bulkProgress?.isRunning = false
        
        let s = bulkProgress?.succeeded ?? 0
        let f = bulkProgress?.failed ?? 0
        actionResult = ActionResult(success: f == 0, message: "Flush complete: \(s) succeeded, \(f) failed out of \(total)", computerName: "Bulk Flush")
    }
    
    // MARK: - Send MDM Command
    func sendMDMCommand(computer: JamfComputer, command: String) async {
        guard await ensureAuth() else { return }
        
        let urlStr = "\(credentials.normalizedURL)/api/v1/mdm/commands"
        guard let url = URL(string: urlStr) else { return }
        
        let body: [String: Any] = [
            "clientData": [
                "managementId": computer.general?.managementId ?? computer.computerId
            ],
            "commandData": [
                "commandType": command
            ]
        ]
        let bodyData = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, code) = try await makeRequest(url: url, body: bodyData)
            if code >= 200 && code < 300 {
                logAction(success: true, message: "\(command) sent (HTTP \(code))", name: computer.displayName)
            } else {
                logAction(success: false, message: "\(command) failed (HTTP \(code))", name: computer.displayName)
            }
        } catch {
            logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
        }
    }
    
    private func logAction(success: Bool, message: String, name: String) {
        let result = ActionResult(success: success, message: message, computerName: name)
        actionResult = result
        actionLog.append(result)
    }
    
    func jamfProURL(for computer: JamfComputer) -> URL? {
        URL(string: "\(credentials.normalizedURL)/computers.html?id=\(computer.computerId)&o=r")
    }
    
    func clearLog() {
        actionLog = []
        bulkProgress = nil
        actionResult = nil
    }
    
    // MARK: - Warranty EA Sync (write ABM data → Jamf EAs via Classic API)
    
    /// Ensures the 3 warranty Extension Attributes exist in Jamf. Creates them if missing.
    func ensureWarrantyEAsExist() async -> Bool {
        guard await ensureAuth() else { return false }
        
        // Fetch existing EAs
        let listURL = "\(credentials.normalizedURL)/JSSResource/computerextensionattributes"
        guard let url = URL(string: listURL) else { return false }
        
        var existingNames: Set<String> = []
        do {
            var req = URLRequest(url: url)
            req.httpMethod = "GET"
            req.setValue("Bearer \(self.token?.accessToken ?? "")", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
            req.timeoutInterval = 15
            
            let (data, _) = try await URLSession.shared.data(for: req)
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let eas = json["computer_extension_attributes"] as? [[String: Any]] {
                for ea in eas {
                    if let name = ea["name"] as? String {
                        existingNames.insert(name)
                    }
                }
            }
        } catch {
            // If we can't list EAs, try creating anyway — the create will fail gracefully if they exist
        }
        
        let requiredEAs: [(name: String, dataType: String, description: String)] = [
            ("Warranty Status", "String", "AppleCare warranty status: Active, Expired, Expiring Soon, No Coverage"),
            ("AppleCare Coverage", "String", "AppleCare coverage type: AppleCare+, AppleCare for Enterprise, Limited Warranty"),
            ("Warranty Expiration", "Date", "Warranty/AppleCare coverage expiration date")
        ]
        
        var allGood = true
        for ea in requiredEAs {
            if existingNames.contains(ea.name) {
                logAction(success: true, message: "EA already exists: \"\(ea.name)\"", name: "Setup")
                continue
            }
            
            let eaName = ea.name
            let xml = "<computer_extension_attribute><name>\(eaName)</name><enabled>true</enabled><description>\(ea.description)</description><data_type>\(ea.dataType)</data_type><input_type><type>Text Field</type></input_type><inventory_display>Extension Attributes</inventory_display></computer_extension_attribute>"
            
            guard let createURL = URL(string: "\(credentials.normalizedURL)/JSSResource/computerextensionattributes/id/0") else {
                allGood = false
                continue
            }
            
            do {
                let (_, code) = try await makeRequest(url: createURL, method: "POST", body: xml.data(using: .utf8), contentType: "text/xml")
                if code >= 200 && code < 300 {
                    logAction(success: true, message: "Created EA: \"\(ea.name)\"", name: "Setup")
                } else {
                    logAction(success: false, message: "Failed to create EA: \"\(ea.name)\" (HTTP \(code))", name: "Setup")
                    allGood = false
                }
            } catch {
                logAction(success: false, message: "Error creating EA: \"\(ea.name)\": \(error.localizedDescription)", name: "Setup")
                allGood = false
            }
        }
        
        return allGood
    }
    
    func updateWarrantyEA(serial: String, warrantyStatus: String, coverageType: String, expirationDate: String, computerName: String) async -> Bool {
        guard await ensureAuth() else { return false }
        
        let urlStr = "\(credentials.normalizedURL)/JSSResource/computers/serialnumber/\(serial)"
        guard let url = URL(string: urlStr) else { return false }
        
        let xml = """
        <computer>
        <extension_attributes>
          <extension_attribute>
            <n>Warranty Status</n>
            <value>\(warrantyStatus)</value>
          </extension_attribute>
          <extension_attribute>
            <n>AppleCare Coverage</n>
            <value>\(coverageType)</value>
          </extension_attribute>
          <extension_attribute>
            <n>Warranty Expiration</n>
            <value>\(expirationDate)</value>
          </extension_attribute>
        </extension_attributes>
        </computer>
        """
        
        do {
            let (_, code) = try await makeRequest(url: url, method: "PUT", body: xml.data(using: .utf8), contentType: "text/xml")
            return code >= 200 && code < 300
        } catch {
            return false
        }
    }
    
    func syncWarrantyEAs(computers: [JamfComputer], deviceCache: [String: ABMDevice]) async {
        guard await ensureAuth() else { return }
        
        let eligible = computers.filter { !$0.displaySerial.isEmpty }
        guard !eligible.isEmpty else { return }
        
        actionLog = []
        
        // Auto-create EAs if they don't exist
        statusMessage = "Checking Extension Attributes…"
        let easReady = await ensureWarrantyEAsExist()
        if !easReady {
            statusMessage = "Warning: Some EAs may not have been created. Attempting sync anyway…"
        }
        
        bulkProgress = BulkProgress(total: eligible.count, completed: 0, succeeded: 0, failed: 0, currentName: "", isRunning: true)
        
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        
        for (idx, comp) in eligible.enumerated() {
            let serial = comp.displaySerial
            let name = comp.displayName
            
            bulkProgress?.currentName = name
            
            // Get warranty data from ABM cache
            var warrantyStatus = "Unknown"
            var coverageType = ""
            var expirationDate = ""
            
            if let device = deviceCache[serial] {
                switch device.warrantyStatus {
                case .active(let date, let cov):
                    warrantyStatus = "Active"
                    coverageType = cov
                    expirationDate = dateFmt.string(from: date)
                case .expiringSoon(_, let cov):
                    warrantyStatus = "Expiring Soon"
                    coverageType = cov
                    // Find best end date from coverage
                    if let best = device.coverage.filter({ !$0.isCanceled && $0.endDate != nil }).sorted(by: { ($0.endDate ?? .distantPast) > ($1.endDate ?? .distantPast) }).first, let end = best.endDate {
                        expirationDate = dateFmt.string(from: end)
                    }
                case .expired(let date, let cov):
                    warrantyStatus = "Expired"
                    coverageType = cov
                    expirationDate = dateFmt.string(from: date)
                case .noCoverage:
                    warrantyStatus = "No Coverage"
                    coverageType = "No Coverage"
                case .unknown:
                    warrantyStatus = "Unknown"
                }
            } else {
                // Not in ABM cache — skip or mark unknown
                warrantyStatus = "Not in ABM"
            }
            
            let success = await updateWarrantyEA(
                serial: serial,
                warrantyStatus: warrantyStatus,
                coverageType: coverageType,
                expirationDate: expirationDate,
                computerName: name
            )
            
            if success {
                logAction(success: true, message: "EA updated: \(warrantyStatus) | \(coverageType) | \(expirationDate)", name: name)
                bulkProgress?.succeeded += 1
            } else {
                logAction(success: false, message: "Failed to update warranty EAs", name: name)
                bulkProgress?.failed += 1
            }
            
            bulkProgress?.completed = idx + 1
            
            // Rate limit
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        
        let p = bulkProgress
        bulkProgress?.isRunning = false
        statusMessage = "EA sync: \(p?.succeeded ?? 0) updated, \(p?.failed ?? 0) failed"
    }
    
    // MARK: - Policies
    @Published var policies: [JamfPolicy] = []
    @Published var policiesLoading = false
    
    func fetchPolicies() async {
        guard await ensureAuth() else { return }
        policiesLoading = true
        statusMessage = "Loading policies…"
        
        // Try Jamf Pro API first (v1), fall back to Classic API
        var fetched: [JamfPolicy]? = await fetchPoliciesV1()
        if fetched == nil {
            fetched = await fetchPoliciesClassic()
        }
        
        if let fetched = fetched {
            policies = fetched.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            statusMessage = "Loaded \(policies.count) policies"
        } else {
            logAction(success: false, message: "Failed to load policies — check API client permissions (need Read Policies)", name: "Policies")
            statusMessage = "Policy load failed"
        }
        
        policiesLoading = false
    }
    
    // Jamf Pro API v1 — paginated
    private func fetchPoliciesV1() async -> [JamfPolicy]? {
        let urlStr = "\(credentials.normalizedURL)/api/v1/policies?page-size=200&page=0"
        guard let url = URL(string: urlStr) else { return nil }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else { return nil }
            
            // V1 API returns { "results": [...], "totalCount": N }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]] {
                return results.compactMap { item -> JamfPolicy? in
                    guard let id = item["id"] as? String ?? (item["id"] as? Int).map({ String($0) }),
                          let intId = Int(id),
                          let name = item["name"] as? String else { return nil }
                    var policy = JamfPolicy(id: intId, name: name)
                    policy.enabled = item["enabled"] as? Bool ?? true
                    if let cat = item["category"] as? [String: Any] {
                        policy.category = cat["name"] as? String ?? ""
                    }
                    return policy
                }
            }
            return nil
        } catch {
            return nil
        }
    }
    
    // Classic API — fallback
    private func fetchPoliciesClassic() async -> [JamfPolicy]? {
        let urlStr = "\(credentials.normalizedURL)/JSSResource/policies"
        guard let url = URL(string: urlStr) else { return nil }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else {
                // Log the actual response for debugging
                let body = String(data: data, encoding: .utf8) ?? "empty"
                logAction(success: false, message: "Classic API HTTP \(code): \(body.prefix(200))", name: "Policies")
                return nil
            }
            
            // Classic API JSON: {"policies": [{"id": 1, "name": "Policy Name"}, ...]}
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let policyList = json["policies"] as? [[String: Any]] {
                return policyList.compactMap { item -> JamfPolicy? in
                    guard let id = item["id"] as? Int,
                          let name = item["name"] as? String else { return nil }
                    return JamfPolicy(id: id, name: name)
                }
            }
            
            // Maybe it's the Codable structure
            if let listResponse = try? JSONDecoder().decode(JamfPolicyListResponse.self, from: data),
               let items = listResponse.policies {
                return items.map { JamfPolicy(id: $0.id, name: $0.name) }
            }
            
            // Log what we got for debugging
            let body = String(data: data, encoding: .utf8) ?? "empty"
            logAction(success: false, message: "Unexpected policy response format: \(body.prefix(300))", name: "Policies")
            return nil
            
        } catch {
            logAction(success: false, message: "Policy fetch error: \(error.localizedDescription)", name: "Policies")
            return nil
        }
    }
    
    // Fetch detail for a single policy (lazy, on-demand)
    func fetchPolicyDetail(id: Int) async {
        guard await ensureAuth() else { return }
        
        let urlStr = "\(credentials.normalizedURL)/JSSResource/policies/id/\(id)"
        guard let url = URL(string: urlStr) else { return }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else { return }
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let policyData = json["policy"] as? [String: Any] {
                
                let general = policyData["general"] as? [String: Any]
                let selfService = policyData["self_service"] as? [String: Any]
                
                if let idx = policies.firstIndex(where: { $0.id == id }) {
                    policies[idx].enabled = general?["enabled"] as? Bool ?? true
                    policies[idx].category = (general?["category"] as? [String: Any])?["name"] as? String ?? ""
                    policies[idx].isSelfService = selfService?["use_for_self_service"] as? Bool ?? false
                    policies[idx].customTrigger = general?["trigger_other"] as? String ?? ""
                    policies[idx].frequency = general?["frequency"] as? String ?? ""
                }
            }
        } catch {
            // Silently fail for detail fetch
        }
    }
    
    // MARK: - Blank Push (Force Check-in)
    func sendBlankPush(computer: JamfComputer) async {
        guard await ensureAuth() else { return }
        
        let urlStr = "\(credentials.normalizedURL)/api/v1/mdm/commands"
        guard let url = URL(string: urlStr) else { return }
        
        let body: [String: Any] = [
            "clientData": [
                "managementId": computer.general?.managementId ?? computer.computerId
            ],
            "commandData": [
                "commandType": "BlankPush"
            ]
        ]
        let bodyData = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, code) = try await makeRequest(url: url, body: bodyData)
            if code >= 200 && code < 300 {
                logAction(success: true, message: "Blank push sent — forcing check-in (HTTP \(code))", name: computer.displayName)
            } else {
                logAction(success: false, message: "Blank push failed (HTTP \(code))", name: computer.displayName)
            }
        } catch {
            logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
        }
    }
    
    // MARK: - Run Policy on Computer (via custom trigger)
    func runPolicy(_ policy: JamfPolicy, on computer: JamfComputer) async {
        guard await ensureAuth() else { return }
        
        // If policy has a custom trigger, we can invoke it directly
        // Otherwise, send a blank push so the computer checks in and picks up scoped policies
        if !policy.customTrigger.isEmpty {
            // Use the Classic API to run the custom trigger
            let urlStr = "\(credentials.normalizedURL)/api/v1/mdm/commands"
            guard let url = URL(string: urlStr) else { return }
            
            // InstallEnterpriseApplication won't work here, so we use blank push
            // and note the custom trigger for reference
            let body: [String: Any] = [
                "clientData": [
                    "managementId": computer.general?.managementId ?? computer.computerId
                ],
                "commandData": [
                    "commandType": "BlankPush"
                ]
            ]
            let bodyData = try? JSONSerialization.data(withJSONObject: body)
            
            do {
                let (_, code) = try await makeRequest(url: url, body: bodyData)
                if code >= 200 && code < 300 {
                    logAction(success: true, message: "Check-in forced for policy '\(policy.name)' (trigger: \(policy.customTrigger))", name: computer.displayName)
                } else {
                    logAction(success: false, message: "Failed to trigger policy (HTTP \(code))", name: computer.displayName)
                }
            } catch {
                logAction(success: false, message: "Error: \(error.localizedDescription)", name: computer.displayName)
            }
        } else {
            // No custom trigger — just force check-in
            await sendBlankPush(computer: computer)
            logAction(success: true, message: "Check-in forced — '\(policy.name)' will run if scoped", name: computer.displayName)
        }
    }
    
    // MARK: - Bulk Run Policy
    func bulkRunPolicy(_ policy: JamfPolicy, on computers: [JamfComputer]) async {
        guard await ensureAuth() else { return }
        
        let total = computers.count
        bulkProgress = BulkProgress(total: total, completed: 0, succeeded: 0, failed: 0, currentName: "", isRunning: true)
        actionLog = []
        
        for (index, computer) in computers.enumerated() {
            bulkProgress?.currentName = computer.displayName
            bulkProgress?.completed = index
            
            await runPolicy(policy, on: computer)
            
            // Check last log entry for success
            if let last = actionLog.last, last.success {
                bulkProgress?.succeeded += 1
            } else {
                bulkProgress?.failed += 1
            }
            
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        
        bulkProgress?.completed = total
        bulkProgress?.isRunning = false
        
        let s = bulkProgress?.succeeded ?? 0
        let f = bulkProgress?.failed ?? 0
        actionResult = ActionResult(success: f == 0, message: "Policy '\(policy.name)': \(s) pushed, \(f) failed out of \(total)", computerName: "Bulk Policy")
    }
    
    // MARK: - Bulk Blank Push
    func bulkBlankPush(computers: [JamfComputer]) async {
        guard await ensureAuth() else { return }
        
        let total = computers.count
        bulkProgress = BulkProgress(total: total, completed: 0, succeeded: 0, failed: 0, currentName: "", isRunning: true)
        actionLog = []
        
        for (index, computer) in computers.enumerated() {
            bulkProgress?.currentName = computer.displayName
            bulkProgress?.completed = index
            
            await sendBlankPush(computer: computer)
            
            if let last = actionLog.last, last.success {
                bulkProgress?.succeeded += 1
            } else {
                bulkProgress?.failed += 1
            }
            
            try? await Task.sleep(nanoseconds: 300_000_000)
        }
        
        bulkProgress?.completed = total
        bulkProgress?.isRunning = false
        
        let s = bulkProgress?.succeeded ?? 0
        let f = bulkProgress?.failed ?? 0
        actionResult = ActionResult(success: f == 0, message: "Blank push: \(s) sent, \(f) failed out of \(total)", computerName: "Bulk Push")
    }
    
    // MARK: - MDM Command History
    @Published var commandHistory: [JamfMDMCommand] = []
    @Published var commandHistoryLoading = false
    
    func fetchCommandHistory(for computer: JamfComputer) async {
        guard await ensureAuth() else { return }
        commandHistoryLoading = true
        commandHistory = []
        
        // Try v2 API first, then v1, then Classic
        let managementId = computer.general?.managementId ?? computer.computerId
        
        if let commands = await fetchCommandsV2(managementId: managementId) {
            commandHistory = commands
        } else if let commands = await fetchCommandsV1(computerId: computer.computerId) {
            commandHistory = commands
        } else if let commands = await fetchCommandsClassic(computerId: computer.computerId) {
            commandHistory = commands
        }
        
        commandHistoryLoading = false
    }
    
    // Jamf Pro API v2
    private func fetchCommandsV2(managementId: String) async -> [JamfMDMCommand]? {
        let encoded = managementId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? managementId
        let urlStr = "\(credentials.normalizedURL)/api/v2/mdm/commands?filter=clientManagementId%3D%3D%22\(encoded)%22&sort=dateSent%3Adesc&pageSize=50"
        guard let url = URL(string: urlStr) else { return nil }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else { return nil }
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = json["results"] as? [[String: Any]] else { return nil }
            
            return results.compactMap { parseCommandV2($0) }
        } catch { return nil }
    }
    
    private func parseCommandV2(_ item: [String: Any]) -> JamfMDMCommand? {
        guard let uuid = item["uuid"] as? String else { return nil }
        let cmdType = item["commandType"] as? String ?? "Unknown"
        let statusStr = item["status"] as? String ?? "Unknown"
        let clientName = (item["client"] as? [String: Any])?["name"] as? String ?? ""
        
        let dateSent = parseDate(item["dateSent"] as? String)
        let dateCompleted = parseDate(item["dateCompleted"] as? String)
        
        let status: JamfMDMCommand.CommandStatus
        switch statusStr.lowercased() {
        case "pending": status = .pending
        case "acknowledged": status = .acknowledged
        case "notnow", "not now": status = .notNow
        case "error": status = .error
        case "failed": status = .failed
        default: status = .unknown
        }
        
        return JamfMDMCommand(id: uuid, commandType: cmdType, status: status, dateSent: dateSent, dateCompleted: dateCompleted, clientName: clientName)
    }
    
    // Jamf Pro API v1
    private func fetchCommandsV1(computerId: String) async -> [JamfMDMCommand]? {
        let urlStr = "\(credentials.normalizedURL)/api/v1/mdm/commands?clientType=COMPUTER&clientId=\(computerId)&sort=dateSent%3Adesc&pageSize=50"
        guard let url = URL(string: urlStr) else { return nil }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else { return nil }
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let results = json["results"] as? [[String: Any]] else {
                // V1 might return array directly
                guard let results = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
                return results.compactMap { parseCommandV2($0) }
            }
            
            return results.compactMap { parseCommandV2($0) }
        } catch { return nil }
    }
    
    // Classic API fallback
    private func fetchCommandsClassic(computerId: String) async -> [JamfMDMCommand]? {
        let urlStr = "\(credentials.normalizedURL)/JSSResource/computerhistory/id/\(computerId)/subset/Commands"
        guard let url = URL(string: urlStr) else { return nil }
        
        do {
            let (data, code) = try await makeRequest(url: url, method: "GET")
            guard code == 200 else { return nil }
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let history = json["computer_history"] as? [String: Any],
                  let commands = history["commands"] as? [String: Any] else { return nil }
            
            var result: [JamfMDMCommand] = []
            
            // Parse pending
            if let pending = commands["pending"] as? [[String: Any]] {
                for cmd in pending {
                    if let c = parseClassicCommand(cmd, status: .pending) { result.append(c) }
                }
            }
            // Parse completed
            if let completed = commands["completed"] as? [[String: Any]] {
                for cmd in completed {
                    if let c = parseClassicCommand(cmd, status: .acknowledged) { result.append(c) }
                }
            }
            // Parse failed
            if let failed = commands["failed"] as? [[String: Any]] {
                for cmd in failed {
                    if let c = parseClassicCommand(cmd, status: .failed) { result.append(c) }
                }
            }
            
            return result.sorted { ($0.dateSent ?? .distantPast) > ($1.dateSent ?? .distantPast) }
        } catch { return nil }
    }
    
    private func parseClassicCommand(_ item: [String: Any], status: JamfMDMCommand.CommandStatus) -> JamfMDMCommand? {
        let name = item["name"] as? String ?? item["command"] as? String ?? "Unknown"
        let dateStr = item["date_time"] as? String ?? item["date_completed"] as? String
        let date = parseDate(dateStr)
        let uuid = item["command_uuid"] as? String ?? UUID().uuidString
        
        let completed: Date? = status == .acknowledged ? (parseDate(item["date_completed"] as? String) ?? date) : nil
        let sent: Date? = status == .pending ? date : (parseDate(item["date_time"] as? String) ?? date)
        
        return JamfMDMCommand(id: uuid, commandType: name, status: status, dateSent: sent, dateCompleted: completed, clientName: "")
    }
    
    private func parseDate(_ str: String?) -> Date? {
        guard let str = str, !str.isEmpty else { return nil }
        return JamfDateParser.parse(str)
    }
    
    // MARK: - Redeploy with Status Tracking
    func redeployWithTracking(computer: JamfComputer) async {
        // Send redeploy
        await redeployFramework(computer: computer)
        
        // Wait a moment then refresh history
        try? await Task.sleep(nanoseconds: 2_000_000_000) // 2s
        await fetchCommandHistory(for: computer)
    }
}
