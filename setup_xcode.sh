#!/bin/bash
# ============================================================================
# Compliance Toolkit - Xcode Project Setup
# ============================================================================
# This script creates a proper Xcode project for the Compliance Toolkit app.
# Run this on your Mac after downloading the source files.
#
# Usage: chmod +x setup_xcode.sh && ./setup_xcode.sh
# ============================================================================

set -e

PROJECT_NAME="ComplianceToolkit"
BUNDLE_ID="com.compliancetoolkit.app"
TEAM_ID="${1:-YOUR_TEAM_ID}"

echo "🛡️  Setting up Compliance Toolkit Xcode Project..."
echo ""

# Check if Xcode is available
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Xcode command line tools not found. Please install Xcode first."
    exit 1
fi

# Method 1: Open as Swift Package (simplest)
echo "📦 Option 1: Open as Swift Package"
echo "   Simply double-click Package.swift or run:"
echo "   open Package.swift"
echo ""

# Method 2: Create Xcode project from scratch
echo "📱 Option 2: Create full Xcode project"
echo "   1. Open Xcode → File → New → Project"
echo "   2. Choose: macOS → App"
echo "   3. Settings:"
echo "      - Product Name: ComplianceToolkit"
echo "      - Bundle Identifier: $BUNDLE_ID"
echo "      - Interface: SwiftUI"
echo "      - Language: Swift"
echo "      - Minimum Deployment: macOS 14.0"
echo "   4. Delete the generated ContentView.swift and ComplianceToolkitApp.swift"
echo "   5. Drag all .swift files from this folder into the Xcode project"
echo "   6. In Signing & Capabilities, add:"
echo "      - App Sandbox: OFF (or configure entitlements below)"
echo "      - Hardened Runtime: ON"
echo ""

# Create entitlements file
echo "📝 Creating entitlements file..."
cat > "${PROJECT_NAME}.entitlements" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- Required: Disable App Sandbox for shell access -->
    <key>com.apple.security.app-sandbox</key>
    <false/>
    
    <!-- Hardened Runtime exceptions needed for scanning -->
    <key>com.apple.security.cs.allow-unsigned-executable-memory</key>
    <true/>
    
    <!-- File access for reading system settings -->
    <key>com.apple.security.files.user-selected.read-write</key>
    <true/>
    
    <!-- Temporary exception for Process/shell execution -->
    <key>com.apple.security.temporary-exception.mach-lookup.global-name</key>
    <array>
        <string>com.apple.coreservices.launchservicesd</string>
    </array>
</dict>
</plist>
EOF
echo "   ✅ Created ${PROJECT_NAME}.entitlements"

# Create Info.plist
echo "📝 Creating Info.plist..."
cat > "Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>\$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>\$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>\$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>\$(MACOSX_DEPLOYMENT_TARGET)</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2025. All rights reserved.</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>Compliance Toolkit needs access to run system compliance checks.</string>
</dict>
</plist>
EOF
echo "   ✅ Created Info.plist"

echo ""
echo "============================================"
echo "🎉 Setup complete!"
echo "============================================"
echo ""
echo "⚠️  IMPORTANT NOTES:"
echo ""
echo "1. App Sandbox must be DISABLED for the scanner to work"
echo "   (it needs to execute shell commands to check system settings)"
echo ""
echo "2. Some CIS checks require elevated privileges."
echo "   The app will show 'Unknown' for checks that need sudo."
echo "   For full scanning, run the app with administrator privileges"
echo "   or use 'sudo' for specific checks."
echo ""
echo "3. For distribution, sign the app with a Developer ID certificate"
echo "   and notarize it with Apple."
echo ""
echo "🚀 Quick start:"
echo "   open Package.swift"
echo ""
