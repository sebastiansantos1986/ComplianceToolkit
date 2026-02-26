# 🛡️ Compliance Toolkit for macOS

A native SwiftUI macOS application for CIS benchmark compliance scanning, configuration profile generation, and PPPC/TCC management — all in one tool.

## Features

### 1. CIS Compliance Scanner
- **40+ real CIS benchmark checks** covering macOS 13 (Ventura), 14 (Sonoma), and 15 (Sequoia)
- Support for **Level 1** (general use) and **Level 2** (high security) profiles
- Real-time scanning with progress indicators
- Detailed results with pass/fail/unknown status
- Filterable and searchable results table
- **Auto-generate remediation profiles** for failed checks
- Export reports as **JSON** or **CSV**

#### CIS Check Categories
| Category | Checks | Examples |
|----------|--------|---------|
| Software Updates | 6 | Auto-update, critical patches, App Store updates |
| Firewall | 3 | Firewall enabled, stealth mode, logging |
| FileVault | 1 | Full-disk encryption status |
| Sharing | 9 | Remote login, screen sharing, file sharing, AirDrop |
| Security & Privacy | 3 | Gatekeeper, SIP, XProtect |
| Login Window | 5 | Guest account, auto-login, password hints |
| Password Policy | 2 | Minimum length, lockout threshold |
| Screen Saver | 2 | Idle timeout, hot corners |
| Logging | 3 | Audit daemon, firewall logging, log retention |
| Network | 3 | Bonjour, HTTP server, NFS |
| User Environment | 3 | File extensions, secure keyboard, Safari |

### 2. Configuration Profile Builder
- Visual editor for `.mobileconfig` profile creation
- Support for **22+ payload types** including:
  - Restrictions, Security, Firewall, FileVault
  - Gatekeeper, Screen Saver, Login Window
  - Passcode Policy, Software Update
  - Privacy (TCC/PPPC), Wi-Fi, VPN
  - Notifications, Background Items, System Extensions
- Live XML preview with copy-to-clipboard
- Export as `.mobileconfig` files
- Automatic remediation profile generation from scan results

### 3. App Profiler (PPPC / Background Items)
- **Drag & drop** `.app` bundles to automatically extract:
  - Bundle Identifier
  - Code Signing Identity
  - Team Identifier
  - Code Requirement string
  - Notarization status
  - App version
- Configure **TCC/PPPC services** per app:
  - Full Disk Access, Camera, Microphone
  - Contacts, Calendar, Photos, Reminders
  - Screen Recording, Accessibility
  - System Extensions, Input Monitoring
  - And 10+ more service types
- **Background Item Management** configuration
- **Notification Settings** configuration
- Export complete PPPC profiles as `.mobileconfig`

### 4. Dashboard
- Compliance score at a glance
- Pass/fail/unknown counters
- Compliance breakdown by category with progress bars
- Failed checks summary with expandable details
- One-click remediation profile generation

## Requirements

- **macOS 14.0** (Sonoma) or later
- **Xcode 15.0** or later (to build)
- **App Sandbox must be disabled** (for shell access to run compliance checks)
- Some checks require **administrator privileges**

## Getting Started

### Quick Start (Swift Package Manager)
```bash
# 1. Download/clone the project
cd ComplianceToolkit

# 2. Open in Xcode via SPM
open Package.swift

# 3. Build and run (⌘R)
```

### Full Xcode Project Setup
```bash
# Run the setup script
chmod +x setup_xcode.sh
./setup_xcode.sh
```

Then follow the on-screen instructions to create the Xcode project.

### Important Configuration

1. **Disable App Sandbox** in Signing & Capabilities
   - The scanner needs to execute shell commands to check system settings
   
2. **Enable Hardened Runtime** for distribution
   - Add the provided entitlements file

3. For full scanning capabilities, grant the app **Full Disk Access** in System Settings → Privacy & Security

## Architecture

```
ComplianceToolkit/
├── App/
│   ├── ComplianceToolkitApp.swift     # App entry point, AppState, menu commands
│   └── ContentView.swift              # NavigationSplitView, sidebar, settings
├── Models/
│   ├── CISBenchmark.swift             # Check definitions, categories, levels
│   ├── ConfigurationProfile.swift     # Profile, payload, setting models + XML gen
│   └── PPPCProfile.swift              # PPPC entries, services, profile generation
├── Services/
│   ├── ShellExecutor.swift            # Async shell command execution
│   ├── CISBenchmarkDatabase.swift     # 40+ CIS check definitions with commands
│   ├── CISScanner.swift               # Scan engine, result evaluation, export
│   └── AppProfiler.swift              # App code-sign extraction, PPPC profiling
├── Views/
│   ├── Dashboard/
│   │   └── DashboardView.swift        # Score cards, category charts, summary
│   ├── Scanner/
│   │   └── ScannerView.swift          # Results table, filters, detail pane
│   ├── ProfileBuilder/
│   │   └── ProfileBuilderView.swift   # Profile editor, payload cards, XML preview
│   └── PPPC/
│       └── PPPCView.swift             # Drop zone, service toggles, export
├── Package.swift                       # SPM configuration
├── setup_xcode.sh                      # Xcode project setup helper
└── README.md
```

## How It Works

### CIS Scanner
The scanner executes shell commands to read system preferences, query launchd services, and check security settings. Each check has:
- A **check command** (shell script that returns current state)
- An **expected value** (what CIS requires)
- A **comparison type** (equals, contains, numeric comparison, etc.)
- An optional **remediation profile** (auto-generated .mobileconfig payload)

### Profile Generation
Configuration profiles are generated as standard Apple `.mobileconfig` XML files compatible with:
- **Apple MDM** (Jamf Pro, Mosyle, Kandji, etc.)
- **Apple Configurator**
- **Manual installation** via double-click

### App Profiler
Uses `codesign`, `PlistBuddy`, and `spctl` to extract code signing information from `.app` bundles, then generates TCC/PPPC configuration profiles that can be deployed via MDM.

## Extending the Benchmark Database

To add new CIS checks, add entries to `CISBenchmarkDatabase.allBenchmarkChecks()`:

```swift
checks.append(CISCheck(
    id: "X.Y.Z",
    title: "Your Check Title",
    description: "What this check verifies",
    level: .level1,           // or .level2
    category: .security,      // choose appropriate category
    supportedVersions: [.macOS13, .macOS14, .macOS15],
    checkCommand: "your shell command here",
    expectedValue: "expected output",
    comparisonType: .equals,  // .contains, .greaterThanOrEqual, etc.
    remediationCommand: "optional remediation command",
    remediationProfile: ProfilePayload(...),  // optional
    impact: "What changes when remediated",
    rationale: "Why this matters for security",
    defaultValue: "Default macOS value"
))
```

## License

This project is provided as-is for educational and professional use. CIS Benchmarks are © Center for Internet Security. Refer to [cisecurity.org](https://www.cisecurity.org) for official benchmark documentation.

## Disclaimer

This tool is not affiliated with or endorsed by CIS, CISA, NIST, Apple, or Jamf. Always validate compliance results against official CIS benchmark documentation. Some checks may require adjustments based on your organization's specific security requirements.
