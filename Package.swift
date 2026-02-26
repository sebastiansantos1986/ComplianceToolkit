// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ComplianceToolkit",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "ComplianceToolkit",
            path: ".",
            exclude: ["project.pbxproj.stub", "README.md", "setup_xcode.sh"],
            sources: [
                "App/ComplianceToolkitApp.swift",
                "App/ContentView.swift",
                "Models/CISBenchmark.swift",
                "Models/ConfigurationProfile.swift",
                "Models/PPPCProfile.swift",
                "Services/ShellExecutor.swift",
                "Services/CISBenchmarkDatabase.swift",
                "Services/CISScanner.swift",
                "Services/AppProfiler.swift",
                "Views/Dashboard/DashboardView.swift",
                "Views/Scanner/ScannerView.swift",
                "Views/ProfileBuilder/ProfileBuilderView.swift",
                "Views/PPPC/PPPCView.swift"
            ]
        )
    ]
)
