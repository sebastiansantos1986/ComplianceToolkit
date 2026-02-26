import Foundation

// MARK: - CIS Benchmark Database
struct CISBenchmarkDatabase {
    
    /// Returns all checks for a given version and level
    static func checks(for version: BenchmarkVersion, level: CISLevel) -> [CISCheck] {
        let allChecks = allBenchmarkChecks()
        
        return allChecks.filter { check in
            let versionMatch = check.supportedVersions.contains(version)
            let levelMatch: Bool
            switch level {
            case .both:
                levelMatch = true
            case .level1:
                levelMatch = check.level == .level1
            case .level2:
                levelMatch = check.level == .level1 || check.level == .level2
            }
            return versionMatch && levelMatch
        }
    }
    
    // MARK: - All Benchmark Checks
    static func allBenchmarkChecks() -> [CISCheck] {
        var checks: [CISCheck] = []
        
        // =====================================================================
        // SECTION 1: Install Updates, Patches and Additional Security Software
        // =====================================================================
        
        checks.append(CISCheck(
            id: "1.1",
            title: "Ensure All Apple-provided Software Is Current",
            description: "Software updates should be current to reduce the risk of known vulnerabilities.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "softwareupdate -l 2>&1 | grep -c 'No new software available'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "softwareupdate -i -a",
            remediationProfile: nil,
            impact: "Pending updates may require restart",
            rationale: "Running outdated software leaves the system vulnerable to known exploits.",
            defaultValue: nil
        ))
        
        checks.append(CISCheck(
            id: "1.2",
            title: "Ensure Auto Update Is Enabled",
            description: "Auto Update should be enabled to ensure timely installation of updates.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled 2>/dev/null",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .softwareUpdate,
                displayName: "Software Update - Auto Check",
                settings: [
                    PayloadSetting(key: "AutomaticCheckEnabled", displayName: "Automatic Check Enabled", value: .bool(true), description: "Enable automatic checking for updates", required: true)
                ]
            ),
            impact: nil,
            rationale: "Automatic updates ensure systems receive security patches promptly.",
            defaultValue: "true"
        ))
        
        checks.append(CISCheck(
            id: "1.3",
            title: "Ensure Download New Updates When Available Is Enabled",
            description: "New updates should be downloaded automatically when available.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload 2>/dev/null",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .softwareUpdate,
                displayName: "Software Update - Auto Download",
                settings: [
                    PayloadSetting(key: "AutomaticDownload", displayName: "Automatic Download", value: .bool(true), description: "Download updates automatically", required: true)
                ]
            ),
            impact: nil,
            rationale: "Downloading updates when available ensures they are ready to install.",
            defaultValue: "true"
        ))
        
        checks.append(CISCheck(
            id: "1.4",
            title: "Ensure Install of macOS Updates Is Enabled",
            description: "macOS updates should install automatically.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates 2>/dev/null",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .softwareUpdate,
                displayName: "Software Update - Auto Install macOS",
                settings: [
                    PayloadSetting(key: "AutomaticallyInstallMacOSUpdates", displayName: "Auto Install macOS Updates", value: .bool(true), description: "Automatically install macOS updates", required: true)
                ]
            ),
            impact: "System may restart to install updates",
            rationale: "Automatic installation of macOS updates keeps the system secure.",
            defaultValue: "true"
        ))
        
        checks.append(CISCheck(
            id: "1.5",
            title: "Ensure Install Application Updates from the App Store Is Enabled",
            description: "App Store application updates should install automatically.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.commerce AutoUpdate 2>/dev/null",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.commerce AutoUpdate -bool true",
            remediationProfile: nil,
            impact: nil,
            rationale: "Keeping applications updated reduces vulnerability exposure.",
            defaultValue: "true"
        ))
        
        checks.append(CISCheck(
            id: "1.6",
            title: "Ensure Install Security Responses and System Files Is Enabled",
            description: "Critical security updates and system data files should install automatically.",
            level: .level1,
            category: .installUpdates,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall 2>/dev/null",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .softwareUpdate,
                displayName: "Software Update - Critical Updates",
                settings: [
                    PayloadSetting(key: "CriticalUpdateInstall", displayName: "Install Critical Updates", value: .bool(true), description: "Install security responses and system data files", required: true)
                ]
            ),
            impact: nil,
            rationale: "Rapid Security Responses address actively exploited vulnerabilities.",
            defaultValue: "true"
        ))
        
        // =====================================================================
        // SECTION 2: System Preferences
        // =====================================================================
        
        // 2.1 - Bluetooth
        checks.append(CISCheck(
            id: "2.1.1",
            title: "Ensure Bluetooth Is Disabled If No Devices Are Paired",
            description: "If no Bluetooth devices are paired, Bluetooth should be disabled.",
            level: .level1,
            category: .bluetooth,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            PAIRED=$(/usr/sbin/system_profiler SPBluetoothDataType 2>/dev/null | grep -c "Connected: Yes")
            BT_STATUS=$(defaults read /Library/Preferences/com.apple.Bluetooth ControllerPowerState 2>/dev/null)
            if [ "$PAIRED" -eq 0 ] && [ "$BT_STATUS" -eq 1 ]; then echo "FAIL"; else echo "PASS"; fi
            """,
            expectedValue: "PASS",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.Bluetooth ControllerPowerState -int 0; killall -HUP bluetoothd",
            remediationProfile: nil,
            impact: "Bluetooth devices will not connect",
            rationale: "Bluetooth can be an attack vector if left enabled without paired devices.",
            defaultValue: "Bluetooth enabled"
        ))
        
        checks.append(CISCheck(
            id: "2.1.2",
            title: "Ensure Show Bluetooth Status in Menu Bar Is Enabled",
            description: "The Bluetooth status icon should be visible in the menu bar.",
            level: .level1,
            category: .bluetooth,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read com.apple.controlcenter 'NSStatusItem Visible Bluetooth' 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write com.apple.controlcenter 'NSStatusItem Visible Bluetooth' -bool true",
            remediationProfile: nil,
            impact: nil,
            rationale: "Users should be aware of Bluetooth status at all times.",
            defaultValue: nil
        ))
        
        // 2.2 - Firewall
        checks.append(CISCheck(
            id: "2.2.1",
            title: "Ensure Firewall Is Enabled",
            description: "The macOS Application Layer Firewall should be enabled.",
            level: .level1,
            category: .appFirewall,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null | grep -c "enabled"
            """,
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on",
            remediationProfile: ProfilePayload(
                payloadType: .firewall,
                displayName: "Firewall - Enable",
                settings: [
                    PayloadSetting(key: "EnableFirewall", displayName: "Enable Firewall", value: .bool(true), description: "Enable the macOS application firewall", required: true)
                ]
            ),
            impact: "Some network services may be blocked",
            rationale: "The macOS firewall limits unauthorized incoming network connections.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.2.2",
            title: "Ensure Firewall Stealth Mode Is Enabled",
            description: "Stealth mode should be enabled to prevent the system from responding to probing requests.",
            level: .level1,
            category: .appFirewall,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "/usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode 2>/dev/null | grep -c 'enabled'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "/usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on",
            remediationProfile: ProfilePayload(
                payloadType: .firewall,
                displayName: "Firewall - Stealth Mode",
                settings: [
                    PayloadSetting(key: "EnableStealthMode", displayName: "Enable Stealth Mode", value: .bool(true), description: "Enable stealth mode on the firewall", required: true)
                ]
            ),
            impact: "System will not respond to ICMP ping or connection attempts from closed TCP/UDP ports",
            rationale: "Stealth mode makes the system less visible to port scans and probes.",
            defaultValue: "Disabled"
        ))
        
        // 2.3 - Date & Time
        checks.append(CISCheck(
            id: "2.3.1",
            title: "Ensure Set Time and Date Automatically Is Enabled",
            description: "Time should be set automatically using a network time server.",
            level: .level1,
            category: .dateTime,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "systemsetup -getusingnetworktime 2>/dev/null | grep -c 'On'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "systemsetup -setusingnetworktime on",
            remediationProfile: nil,
            impact: nil,
            rationale: "Accurate time is critical for log analysis, authentication, and certificate validation.",
            defaultValue: "On"
        ))
        
        // 2.4 - Sharing
        checks.append(CISCheck(
            id: "2.4.1",
            title: "Ensure Remote Apple Events Is Disabled",
            description: "Remote Apple Events should be disabled.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "systemsetup -getremoteappleevents 2>/dev/null | grep -c 'Off'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "systemsetup -setremoteappleevents off",
            remediationProfile: nil,
            impact: "AppleScript events from remote computers will not be accepted",
            rationale: "Remote Apple Events can allow remote code execution.",
            defaultValue: "Off"
        ))
        
        checks.append(CISCheck(
            id: "2.4.2",
            title: "Ensure Internet Sharing Is Disabled",
            description: "Internet sharing should be disabled to prevent the Mac from acting as a router.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/SystemConfiguration/com.apple.nat NAT 2>/dev/null | grep -c 'Enabled = 1' || echo '0'",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: nil,
            remediationProfile: nil,
            impact: nil,
            rationale: "Internet sharing creates an unauthorized network access point.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.4.3",
            title: "Ensure Screen Sharing Is Disabled",
            description: "Screen Sharing should be disabled unless required.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c com.apple.screensharing",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "launchctl disable system/com.apple.screensharing",
            remediationProfile: nil,
            impact: "Remote screen sharing will not be available",
            rationale: "Screen sharing allows remote viewing and control of the system.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.4.4",
            title: "Ensure Printer Sharing Is Disabled",
            description: "Printer sharing should be disabled.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "cupsctl 2>/dev/null | grep -c '_share_printers=0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "cupsctl --no-share-printers",
            remediationProfile: nil,
            impact: "Printers connected to this Mac will not be shared",
            rationale: "Printer sharing exposes the print system to the network.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.4.5",
            title: "Ensure Remote Login Is Disabled",
            description: "SSH remote login should be disabled unless required.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "systemsetup -getremotelogin 2>/dev/null | grep -c 'Off'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "systemsetup -setremotelogin off",
            remediationProfile: nil,
            impact: "SSH connections to this Mac will be refused",
            rationale: "SSH can be used for unauthorized remote access.",
            defaultValue: "Off"
        ))
        
        checks.append(CISCheck(
            id: "2.4.6",
            title: "Ensure DVD or CD Sharing Is Disabled",
            description: "DVD/CD sharing should be disabled.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c com.apple.ODSAgent",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "launchctl disable system/com.apple.ODSAgent",
            remediationProfile: nil,
            impact: nil,
            rationale: "Disc sharing exposes optical media to the network.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.4.7",
            title: "Ensure Bluetooth Sharing Is Disabled",
            description: "Bluetooth sharing should be disabled.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            /usr/libexec/PlistBuddy -c "Print :PrefKeyServicesEnabled" ~/Library/Preferences/com.apple.Bluetooth.plist 2>/dev/null || echo "false"
            """,
            expectedValue: "false",
            comparisonType: .equals,
            remediationCommand: nil,
            remediationProfile: nil,
            impact: "Files cannot be shared via Bluetooth",
            rationale: "Bluetooth sharing can be used for unauthorized file transfers.",
            defaultValue: "false"
        ))
        
        checks.append(CISCheck(
            id: "2.4.8",
            title: "Ensure File Sharing Is Disabled",
            description: "File sharing (SMB) should be disabled unless required.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c com.apple.smbd",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "launchctl disable system/com.apple.smbd",
            remediationProfile: nil,
            impact: "Files cannot be shared via SMB",
            rationale: "File sharing exposes the filesystem to the network.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "2.4.9",
            title: "Ensure Remote Management Is Disabled",
            description: "Apple Remote Desktop management should be disabled.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "ps -ef 2>/dev/null | grep -c '[A]RDAgent'",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "/System/Library/CoreServices/RemoteManagement/ARDAgent.app/Contents/Resources/kickstart -deactivate -stop",
            remediationProfile: nil,
            impact: "Apple Remote Desktop connections will not be accepted",
            rationale: "Remote management provides extensive system access to remote users.",
            defaultValue: "Disabled"
        ))
        
        // 2.5 - Security & Privacy
        checks.append(CISCheck(
            id: "2.5.1",
            title: "Ensure FileVault Is Enabled",
            description: "FileVault full-disk encryption should be enabled.",
            level: .level1,
            category: .fileVault,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "fdesetup status 2>/dev/null | grep -c 'FileVault is On'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "fdesetup enable",
            remediationProfile: ProfilePayload(
                payloadType: .fileVault,
                displayName: "FileVault - Enable",
                settings: [
                    PayloadSetting(key: "Enable", displayName: "Enable FileVault", value: .string("On"), description: "Enable FileVault encryption", required: true),
                    PayloadSetting(key: "Defer", displayName: "Defer to User", value: .bool(true), description: "Defer enabling to the next logout", required: false),
                    PayloadSetting(key: "ShowRecoveryKey", displayName: "Show Recovery Key", value: .bool(true), description: "Show recovery key to user", required: false)
                ]
            ),
            impact: "All data on the disk will be encrypted; initial encryption may take time",
            rationale: "FileVault protects data at rest from unauthorized physical access.",
            defaultValue: "Off"
        ))
        
        checks.append(CISCheck(
            id: "2.5.2",
            title: "Ensure Gatekeeper Is Enabled",
            description: "Gatekeeper should be enabled to restrict app installations.",
            level: .level1,
            category: .security,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "spctl --status 2>/dev/null | grep -c 'assessments enabled'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "spctl --master-enable",
            remediationProfile: ProfilePayload(
                payloadType: .gatekeeper,
                displayName: "Gatekeeper - Enable",
                settings: [
                    PayloadSetting(key: "EnableAssessment", displayName: "Enable Assessment", value: .bool(true), description: "Enable Gatekeeper assessment", required: true),
                    PayloadSetting(key: "AllowIdentifiedDevelopers", displayName: "Allow Identified Developers", value: .bool(true), description: "Allow apps from identified developers", required: true)
                ]
            ),
            impact: "Only signed apps from identified developers or the App Store can be opened",
            rationale: "Gatekeeper prevents execution of unsigned or malicious applications.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "2.5.3",
            title: "Ensure System Integrity Protection (SIP) Is Enabled",
            description: "SIP should be enabled to protect system files and processes.",
            level: .level1,
            category: .security,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "csrutil status 2>/dev/null | grep -c 'enabled'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: nil, // Requires Recovery Mode
            remediationProfile: nil,
            impact: "System files and processes are protected from modification",
            rationale: "SIP protects core system files from being modified, even by root.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "2.5.4",
            title: "Ensure XProtect Is Running and Updated",
            description: "XProtect anti-malware should be active and up to date.",
            level: .level1,
            category: .security,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            /usr/libexec/xprotect_service --status 2>/dev/null; if [ $? -eq 0 ]; then echo "RUNNING"; else echo "NOT_RUNNING"; fi
            """,
            expectedValue: "RUNNING",
            comparisonType: .contains,
            remediationCommand: nil,
            remediationProfile: nil,
            impact: nil,
            rationale: "XProtect provides basic malware detection for downloaded files.",
            defaultValue: "Running"
        ))
        
        // 2.6 - Screen Saver
        checks.append(CISCheck(
            id: "2.10.1",
            title: "Ensure an Inactivity Interval of 20 Minutes Or Less for the Screen Saver Is Enabled",
            description: "Screen saver should activate after no more than 20 minutes of inactivity.",
            level: .level1,
            category: .screensaver,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults -currentHost read com.apple.screensaver idleTime 2>/dev/null || echo '0'",
            expectedValue: "1200",
            comparisonType: .lessThanOrEqual,
            remediationCommand: "defaults -currentHost write com.apple.screensaver idleTime -int 1200",
            remediationProfile: ProfilePayload(
                payloadType: .screenSaver,
                displayName: "Screen Saver - Idle Time",
                settings: [
                    PayloadSetting(key: "idleTime", displayName: "Idle Time (seconds)", value: .integer(1200), description: "Screen saver activation timeout in seconds", required: true)
                ]
            ),
            impact: "Screen saver will activate after 20 minutes of inactivity",
            rationale: "A screen saver timeout prevents unauthorized access to an unattended system.",
            defaultValue: "Never"
        ))
        
        checks.append(CISCheck(
            id: "2.10.2",
            title: "Ensure Screen Saver Corners Are Secure",
            description: "No hot corners should be set to disable the screen saver.",
            level: .level2,
            category: .screensaver,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            CORNERS=$(defaults read com.apple.dock wvous-tl-corner 2>/dev/null; defaults read com.apple.dock wvous-tr-corner 2>/dev/null; defaults read com.apple.dock wvous-bl-corner 2>/dev/null; defaults read com.apple.dock wvous-br-corner 2>/dev/null)
            echo "$CORNERS" | grep -c "6" || echo "0"
            """,
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: nil,
            remediationProfile: nil,
            impact: nil,
            rationale: "A disable screen saver hot corner bypasses the lock screen timeout.",
            defaultValue: nil
        ))
        
        // =====================================================================
        // SECTION 3: Logging and Auditing
        // =====================================================================
        
        checks.append(CISCheck(
            id: "3.1",
            title: "Ensure Security Auditing Is Enabled",
            description: "The audit facility (auditd) should be enabled.",
            level: .level1,
            category: .logging,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c com.apple.auditd",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "launchctl load -w /System/Library/LaunchDaemons/com.apple.auditd.plist",
            remediationProfile: nil,
            impact: nil,
            rationale: "Audit logs are essential for forensic investigation and compliance.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "3.2",
            title: "Ensure Install.log Exists and Is Retained for 365 Days",
            description: "The install.log should be retained for at least 365 days.",
            level: .level1,
            category: .logging,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            if [ -f /var/log/install.log ]; then
                DAYS=$(grep -i 'ttl' /etc/asl/com.apple.install 2>/dev/null | awk '{print $2}')
                if [ "$DAYS" -ge 365 ] 2>/dev/null; then echo "PASS"; else echo "FAIL"; fi
            else echo "FAIL"; fi
            """,
            expectedValue: "PASS",
            comparisonType: .equals,
            remediationCommand: nil,
            remediationProfile: nil,
            impact: "Increased disk usage for log retention",
            rationale: "Install logs help track software changes over time for investigation.",
            defaultValue: nil
        ))
        
        checks.append(CISCheck(
            id: "3.3",
            title: "Ensure Firewall Logging Is Enabled and Configured",
            description: "Application firewall logging should be enabled.",
            level: .level1,
            category: .logging,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "/usr/libexec/ApplicationFirewall/socketfilterfw --getloggingmode 2>/dev/null | grep -c 'detail'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "/usr/libexec/ApplicationFirewall/socketfilterfw --setloggingmode on",
            remediationProfile: ProfilePayload(
                payloadType: .firewall,
                displayName: "Firewall - Logging",
                settings: [
                    PayloadSetting(key: "LoggingEnabled", displayName: "Enable Logging", value: .bool(true), description: "Enable firewall logging", required: true),
                    PayloadSetting(key: "LoggingOption", displayName: "Logging Detail", value: .string("detail"), description: "Firewall logging detail level", required: true)
                ]
            ),
            impact: nil,
            rationale: "Firewall logs are crucial for detecting and investigating network threats.",
            defaultValue: "Off"
        ))
        
        // =====================================================================
        // SECTION 4: Network Configurations
        // =====================================================================
        
        checks.append(CISCheck(
            id: "4.1",
            title: "Ensure Bonjour Advertising Services Is Disabled",
            description: "Bonjour multicast advertising should be disabled.",
            level: .level2,
            category: .networkConfigurations,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.mDNSResponder.plist NoMulticastAdvertisements 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.mDNSResponder.plist NoMulticastAdvertisements -bool true",
            remediationProfile: nil,
            impact: "AirDrop and other Bonjour-based services may be affected",
            rationale: "Bonjour advertising can expose services to the local network.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "4.2",
            title: "Ensure HTTP Server Is Disabled",
            description: "The built-in HTTP server (Apache) should be disabled.",
            level: .level1,
            category: .networkConfigurations,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c org.apache.httpd",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "launchctl disable system/org.apache.httpd",
            remediationProfile: nil,
            impact: "Built-in web server will not run",
            rationale: "An active HTTP server increases the attack surface.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "4.3",
            title: "Ensure NFS Server Is Disabled",
            description: "The NFS server should not be running.",
            level: .level1,
            category: .networkConfigurations,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "launchctl list 2>/dev/null | grep -c com.apple.nfsd",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "nfsd disable; rm /etc/exports",
            remediationProfile: nil,
            impact: "NFS shares will not be available",
            rationale: "NFS is an older protocol with known security weaknesses.",
            defaultValue: "Disabled"
        ))
        
        // =====================================================================
        // SECTION 5: System Access, Authentication and Authorization
        // =====================================================================
        
        checks.append(CISCheck(
            id: "5.1.1",
            title: "Ensure Login Window Displays as Name and Password",
            description: "The login window should display name and password fields, not user icons.",
            level: .level1,
            category: .loginWindow,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.loginwindow SHOWFULLNAME 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.loginwindow SHOWFULLNAME -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .loginWindow,
                displayName: "Login Window - Show Full Name",
                settings: [
                    PayloadSetting(key: "SHOWFULLNAME", displayName: "Show Full Name", value: .bool(true), description: "Display name and password fields instead of user list", required: true)
                ]
            ),
            impact: "Users must type their username to log in",
            rationale: "Showing a user list reveals valid usernames to an attacker.",
            defaultValue: "User list"
        ))
        
        checks.append(CISCheck(
            id: "5.1.2",
            title: "Ensure Show Password Hints Is Disabled",
            description: "Password hints should not be shown at the login window.",
            level: .level1,
            category: .loginWindow,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.loginwindow RetriesUntilHint 2>/dev/null || echo '3'",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.loginwindow RetriesUntilHint -int 0",
            remediationProfile: ProfilePayload(
                payloadType: .loginWindow,
                displayName: "Login Window - No Password Hints",
                settings: [
                    PayloadSetting(key: "RetriesUntilHint", displayName: "Retries Until Hint", value: .integer(0), description: "Number of failed attempts before showing hint (0 = never)", required: true)
                ]
            ),
            impact: nil,
            rationale: "Password hints can reveal information useful to an attacker.",
            defaultValue: "3 attempts"
        ))
        
        checks.append(CISCheck(
            id: "5.1.3",
            title: "Ensure Guest Account Is Disabled",
            description: "The guest account should be disabled.",
            level: .level1,
            category: .loginWindow,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.loginwindow GuestEnabled 2>/dev/null || echo '1'",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/com.apple.loginwindow GuestEnabled -bool false",
            remediationProfile: ProfilePayload(
                payloadType: .loginWindow,
                displayName: "Login Window - Disable Guest",
                settings: [
                    PayloadSetting(key: "GuestEnabled", displayName: "Guest Account Enabled", value: .bool(false), description: "Disable the guest account", required: true)
                ]
            ),
            impact: "Guest users cannot log in",
            rationale: "Guest accounts provide unauthenticated access to the system.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "5.1.4",
            title: "Ensure Guest Access to Shared Folders Is Disabled",
            description: "Shared folders should not be accessible by guest users.",
            level: .level1,
            category: .loginWindow,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: """
            SMB_GUEST=$(defaults read /Library/Preferences/SystemConfiguration/com.apple.smb.server AllowGuestAccess 2>/dev/null || echo "1")
            AFP_GUEST=$(defaults read /Library/Preferences/com.apple.AppleFileServer guestAccess 2>/dev/null || echo "1")
            if [ "$SMB_GUEST" = "0" ] || [ "$SMB_GUEST" = "false" ]; then echo "PASS"; else echo "FAIL"; fi
            """,
            expectedValue: "PASS",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/SystemConfiguration/com.apple.smb.server AllowGuestAccess -bool false",
            remediationProfile: nil,
            impact: "Guest users cannot access shared folders",
            rationale: "Guest access to shares allows unauthenticated data access.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "5.2.1",
            title: "Ensure Account Lockout Threshold Is Configured",
            description: "Account lockout should be configured after a maximum number of failed login attempts.",
            level: .level1,
            category: .passwordPolicy,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "pwpolicy -getaccountpolicies 2>/dev/null | grep -A1 'policyAttributeMaximumFailedAuthentications' | grep -o '[0-9]*' | head -1 || echo '0'",
            expectedValue: "5",
            comparisonType: .lessThanOrEqual,
            remediationCommand: nil,
            remediationProfile: ProfilePayload(
                payloadType: .passcode,
                displayName: "Passcode - Lockout Threshold",
                settings: [
                    PayloadSetting(key: "maxFailedAttempts", displayName: "Max Failed Attempts", value: .integer(5), description: "Lock account after this many failed attempts", required: true)
                ]
            ),
            impact: "Account will be locked after failed attempts",
            rationale: "Account lockout prevents brute force password attacks.",
            defaultValue: "Not configured"
        ))
        
        checks.append(CISCheck(
            id: "5.2.2",
            title: "Ensure Password Minimum Length Is Configured",
            description: "Passwords should be at least 15 characters long.",
            level: .level1,
            category: .passwordPolicy,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "pwpolicy -getaccountpolicies 2>/dev/null | grep -A1 'policyAttributeMinimumLength' | grep -o '[0-9]*' | head -1 || echo '0'",
            expectedValue: "15",
            comparisonType: .greaterThanOrEqual,
            remediationCommand: nil,
            remediationProfile: ProfilePayload(
                payloadType: .passcode,
                displayName: "Passcode - Minimum Length",
                settings: [
                    PayloadSetting(key: "minLength", displayName: "Minimum Length", value: .integer(15), description: "Minimum password length", required: true)
                ]
            ),
            impact: "Users must create longer passwords",
            rationale: "Longer passwords are significantly harder to crack.",
            defaultValue: "Not configured"
        ))
        
        checks.append(CISCheck(
            id: "5.3",
            title: "Ensure Automatic Login Is Disabled",
            description: "Automatic login should be disabled.",
            level: .level1,
            category: .systemAccess,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser 2>&1 | grep -c 'does not exist'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults delete /Library/Preferences/com.apple.loginwindow autoLoginUser 2>/dev/null",
            remediationProfile: ProfilePayload(
                payloadType: .loginWindow,
                displayName: "Login Window - No Auto Login",
                settings: [
                    PayloadSetting(key: "com.apple.login.mcx.DisableAutoLoginClient", displayName: "Disable Auto Login", value: .bool(true), description: "Disable automatic login", required: true)
                ]
            ),
            impact: "Users must authenticate to log in",
            rationale: "Automatic login bypasses authentication entirely.",
            defaultValue: "Disabled"
        ))
        
        checks.append(CISCheck(
            id: "5.4",
            title: "Ensure a Password Is Required to Wake the Computer",
            description: "A password should be required immediately when waking from sleep or screen saver.",
            level: .level1,
            category: .systemAccess,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "sysadminctl -screenLock status 2>&1 | grep -c 'screenLock is on'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "sysadminctl -screenLock on -password -",
            remediationProfile: ProfilePayload(
                payloadType: .screenSaver,
                displayName: "Screen Saver - Require Password",
                settings: [
                    PayloadSetting(key: "askForPassword", displayName: "Ask for Password", value: .bool(true), description: "Require password after screen saver/sleep", required: true),
                    PayloadSetting(key: "askForPasswordDelay", displayName: "Password Delay (seconds)", value: .integer(0), description: "Delay before requiring password (0 = immediately)", required: true)
                ]
            ),
            impact: "Must enter password to resume from sleep or screen saver",
            rationale: "Without a password requirement, anyone can access an unattended system.",
            defaultValue: "Requires password after 5 seconds"
        ))
        
        checks.append(CISCheck(
            id: "5.5",
            title: "Ensure a Custom Message for the Login Screen Is Enabled",
            description: "A custom message should be displayed on the login screen.",
            level: .level2,
            category: .loginWindow,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/com.apple.loginwindow LoginwindowText 2>/dev/null | wc -c | tr -d ' '",
            expectedValue: "1",
            comparisonType: .greaterThanOrEqual,
            remediationCommand: nil,
            remediationProfile: ProfilePayload(
                payloadType: .loginWindow,
                displayName: "Login Window - Custom Message",
                settings: [
                    PayloadSetting(key: "LoginwindowText", displayName: "Login Window Text", value: .string("Authorized use only. All activity may be monitored."), description: "Custom message on login screen", required: true)
                ]
            ),
            impact: nil,
            rationale: "A login banner provides legal notice and deters unauthorized access.",
            defaultValue: "None"
        ))
        
        checks.append(CISCheck(
            id: "5.6",
            title: "Ensure an Administrator Account Cannot Login to Another User's Active Session",
            description: "Fast user switching should be disabled or controlled.",
            level: .level1,
            category: .systemAccess,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read /Library/Preferences/.GlobalPreferences MultipleSessionEnabled 2>/dev/null || echo '1'",
            expectedValue: "0",
            comparisonType: .equals,
            remediationCommand: "defaults write /Library/Preferences/.GlobalPreferences MultipleSessionEnabled -bool false",
            remediationProfile: nil,
            impact: "Fast user switching will be disabled",
            rationale: "An admin logging into another user's session can access that user's data.",
            defaultValue: "Enabled"
        ))
        
        // =====================================================================
        // SECTION 6: User Accounts and Environment
        // =====================================================================
        
        checks.append(CISCheck(
            id: "6.1.1",
            title: "Ensure Show All Filename Extensions Is Enabled",
            description: "All filename extensions should be visible in Finder.",
            level: .level1,
            category: .userAccounts,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read NSGlobalDomain AppleShowAllExtensions 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write NSGlobalDomain AppleShowAllExtensions -bool true",
            remediationProfile: nil,
            impact: nil,
            rationale: "Hidden extensions can disguise malicious files as legitimate ones.",
            defaultValue: "Hidden"
        ))
        
        checks.append(CISCheck(
            id: "6.1.2",
            title: "Ensure AirDrop Is Disabled",
            description: "AirDrop should be disabled when not in use.",
            level: .level1,
            category: .sharing,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read com.apple.NetworkBrowser DisableAirDrop 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write com.apple.NetworkBrowser DisableAirDrop -bool true",
            remediationProfile: ProfilePayload(
                payloadType: .airDrop,
                displayName: "AirDrop - Disable",
                settings: [
                    PayloadSetting(key: "DisableAirDrop", displayName: "Disable AirDrop", value: .bool(true), description: "Disable AirDrop file transfers", required: true)
                ]
            ),
            impact: "Cannot send or receive files via AirDrop",
            rationale: "AirDrop can be used for unauthorized file sharing with nearby devices.",
            defaultValue: "Enabled"
        ))
        
        checks.append(CISCheck(
            id: "6.2",
            title: "Ensure Secure Keyboard Entry Terminal Is Enabled",
            description: "Secure keyboard entry should be enabled in Terminal.",
            level: .level1,
            category: .userAccounts,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read com.apple.Terminal SecureKeyboardEntry 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write com.apple.Terminal SecureKeyboardEntry -bool true",
            remediationProfile: nil,
            impact: nil,
            rationale: "Secure keyboard entry prevents other applications from intercepting keystrokes in Terminal.",
            defaultValue: "Off"
        ))
        
        checks.append(CISCheck(
            id: "6.3",
            title: "Ensure Safari Safe Browsing Is Enabled",
            description: "Safari's fraudulent site warning should be enabled.",
            level: .level1,
            category: .safari,
            supportedVersions: [.macOS13, .macOS14, .macOS15, .macOS16],
            checkCommand: "defaults read com.apple.Safari WarnAboutFraudulentWebsites 2>/dev/null || echo '0'",
            expectedValue: "1",
            comparisonType: .equals,
            remediationCommand: "defaults write com.apple.Safari WarnAboutFraudulentWebsites -bool true",
            remediationProfile: nil,
            impact: nil,
            rationale: "Safe browsing warnings protect users from known phishing and malware sites.",
            defaultValue: "Enabled"
        ))
        
        return checks
    }
}
