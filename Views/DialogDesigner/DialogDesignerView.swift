import SwiftUI
import UniformTypeIdentifiers

struct DialogDesignerView: View {
    @State private var config = DialogConfig()
    @State private var savedDialogs: [DialogConfig] = []
    @State private var showTemplates = false
    @State private var showCodeExport = false
    @State private var selectedCodeTab: CodeOutputTab = .reginaPro
    @State private var showLiveWindow = false
    
    enum CodeOutputTab: String, CaseIterable {
        case swift = "Swift"
        case reginaPro = "Regina Pro"
        case shell = "Shell Script"
        case json = "JSON"
    }
    
    var body: some View {
        HSplitView {
            // Left: Config panel
            configPanel
                .frame(minWidth: 320, idealWidth: 360, maxWidth: 420)
            
            // Right: Preview + Code
            VStack(spacing: 0) {
                // Preview toolbar
                previewToolbar
                
                Divider()
                
                // Live preview
                ZStack {
                    // Background pattern
                    desktopBackground
                    
                    dialogPreview
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                
                // Code output
                if showCodeExport {
                    Divider()
                    codeOutputPanel
                        .frame(height: 240)
                }
            }
        }
    }
    
    // MARK: - Preview Toolbar
    private var previewToolbar: some View {
        HStack(spacing: 12) {
            Text("Live Preview")
                .font(.system(size: 14, weight: .bold))
            
            Text(config.dialogType.rawValue)
                .font(.system(size: 10, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.accentColor.opacity(0.12)))
                .foregroundColor(.accentColor)
            
            Text("\(Int(config.width))×\(Int(config.height))")
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.secondary)
            
            Spacer()
            
            Button {
                showCodeExport.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 10))
                    Text("Code")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(showCodeExport ? Color.accentColor.opacity(0.15) : Color(nsColor: .controlBackgroundColor))
                .foregroundColor(showCodeExport ? .accentColor : .primary)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
            
            Button {
                generateScriptFile()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 10))
                    Text("Generate Script")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.12))
                .foregroundColor(.orange)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
            
            Button {
                showLiveWindow = true
                openPreviewWindow()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "macwindow.badge.plus")
                        .font(.system(size: 10))
                    Text("Open Window")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
    
    // MARK: - Config Panel
    private var configPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dialog Designer")
                            .font(.system(size: 18, weight: .bold))
                        Text("Design and preview macOS dialogs")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    
                    Button {
                        showTemplates = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "square.grid.2x2")
                                .font(.system(size: 10))
                            Text("Templates")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
                
                // Dialog type selector
                ConfigSection(title: "Dialog Type") {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                    ], spacing: 6) {
                        ForEach(DialogType.allCases) { type in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    config.dialogType = type
                                    if type == .toast { config.position = .topRight }
                                    else { config.position = .center }
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: type.icon)
                                        .font(.system(size: 14))
                                    Text(type.rawValue)
                                        .font(.system(size: 9, weight: .semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    config.dialogType == type
                                        ? Color.accentColor.opacity(0.15)
                                        : Color(nsColor: .controlBackgroundColor)
                                )
                                .foregroundColor(config.dialogType == type ? .accentColor : .secondary)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(
                                            config.dialogType == type ? Color.accentColor.opacity(0.4) : Color.clear,
                                            lineWidth: 1
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                
                // Content
                ConfigSection(title: "Content") {
                    VStack(spacing: 8) {
                        ConfigField(label: "Title", text: $config.title)
                        ConfigField(label: "Subtitle", text: $config.subtitle)
                        ConfigTextEditor(label: "Message", text: $config.message)
                    }
                }
                
                // Icon
                ConfigSection(title: "Icon") {
                    VStack(spacing: 8) {
                        ConfigField(label: "SF Symbol", text: $config.icon.sfSymbol)
                        HStack {
                            Text("Size")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            Slider(value: $config.icon.size, in: 16...80, step: 4)
                            Text("\(Int(config.icon.size))")
                                .font(.system(size: 10, design: .monospaced))
                                .frame(width: 24)
                        }
                        
                        HStack {
                            Text("Color")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            ColorPresetPicker(color: $config.icon.color)
                        }
                    }
                }
                
                // Buttons
                ConfigSection(title: "Buttons (\(config.buttons.count))") {
                    VStack(spacing: 6) {
                        ForEach(Array(config.buttons.enumerated()), id: \.element.id) { index, _ in
                            ButtonConfigRow(button: $config.buttons[index]) {
                                config.buttons.remove(at: index)
                            }
                        }
                        Button {
                            config.buttons.append(DialogButton(label: "Button", style: .secondary, isDefault: false, action: ""))
                        } label: {
                            HStack {
                                Image(systemName: "plus")
                                    .font(.system(size: 9))
                                Text("Add Button")
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // Appearance
                ConfigSection(title: "Appearance") {
                    VStack(spacing: 8) {
                        HStack {
                            Text("Width")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            Slider(value: $config.width, in: 300...800, step: 10)
                            Text("\(Int(config.width))")
                                .font(.system(size: 10, design: .monospaced))
                                .frame(width: 30)
                        }
                        HStack {
                            Text("Height")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            Slider(value: $config.height, in: 80...700, step: 10)
                            Text("\(Int(config.height))")
                                .font(.system(size: 10, design: .monospaced))
                                .frame(width: 30)
                        }
                        HStack {
                            Text("Radius")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            Slider(value: $config.cornerRadius, in: 0...32, step: 2)
                            Text("\(Int(config.cornerRadius))")
                                .font(.system(size: 10, design: .monospaced))
                                .frame(width: 30)
                        }
                        
                        HStack {
                            Text("Position")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            Picker("", selection: $config.position) {
                                ForEach(DialogPosition.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            .controlSize(.small)
                            .labelsHidden()
                        }
                        
                        HStack {
                            Text("Accent")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(width: 60, alignment: .trailing)
                            ColorPresetPicker(color: $config.accentColor)
                        }
                        
                        Toggle("Blur background overlay", isOn: $config.blurBackground)
                            .controlSize(.small)
                            .padding(.leading, 66)
                        Toggle("Show divider", isOn: $config.showDivider)
                            .controlSize(.small)
                            .padding(.leading, 66)
                    }
                }
                
                // Type-specific
                switch config.dialogType {
                case .progress:
                    progressConfig
                case .toast:
                    toastConfig
                case .input:
                    inputConfig
                case .list:
                    listConfig
                case .timer:
                    timerConfig
                default:
                    EmptyView()
                }
                
                // Branding
                ConfigSection(title: "Branding") {
                    VStack(spacing: 8) {
                        ConfigField(label: "Company", text: $config.companyName)
                        Toggle("Show company logo", isOn: $config.showCompanyLogo)
                            .controlSize(.small)
                            .padding(.leading, 66)
                    }
                }
            }
            .padding(16)
        }
        .sheet(isPresented: $showTemplates) {
            TemplatePickerSheet(config: $config)
        }
    }
    
    // MARK: - Type-specific configs
    
    private var progressConfig: some View {
        ConfigSection(title: "Progress") {
            VStack(spacing: 8) {
                Toggle("Indeterminate", isOn: $config.progressIsIndeterminate)
                    .controlSize(.small)
                    .padding(.leading, 66)
                if !config.progressIsIndeterminate {
                    HStack {
                        Text("Value")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(width: 60, alignment: .trailing)
                        Slider(value: $config.progressValue, in: 0...100, step: 1)
                        Text("\(Int(config.progressValue))%")
                            .font(.system(size: 10, design: .monospaced))
                            .frame(width: 30)
                    }
                }
                ConfigField(label: "Status", text: $config.progressMessage)
            }
        }
    }
    
    private var toastConfig: some View {
        ConfigSection(title: "Toast Options") {
            HStack {
                Text("Auto-hide")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(width: 60, alignment: .trailing)
                Slider(value: $config.autoDismissSeconds, in: 0...15, step: 1)
                Text(config.autoDismissSeconds == 0 ? "Off" : "\(Int(config.autoDismissSeconds))s")
                    .font(.system(size: 10, design: .monospaced))
                    .frame(width: 30)
            }
        }
    }
    
    private var inputConfig: some View {
        ConfigSection(title: "Input Fields (\(config.inputFields.count))") {
            VStack(spacing: 6) {
                ForEach(Array(config.inputFields.enumerated()), id: \.element.id) { index, _ in
                    InputFieldConfigRow(field: $config.inputFields[index]) {
                        config.inputFields.remove(at: index)
                    }
                }
                Button {
                    config.inputFields.append(
                        DialogInputField(label: "Field", placeholder: "Enter value", fieldType: .text, isRequired: false, defaultValue: "", options: [])
                    )
                } label: {
                    HStack {
                        Image(systemName: "plus")
                            .font(.system(size: 9))
                        Text("Add Field")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var listConfig: some View {
        ConfigSection(title: "List Items (\(config.listItems.count))") {
            VStack(spacing: 6) {
                Toggle("Allow multiple selection", isOn: $config.listAllowMultiple)
                    .controlSize(.small)
                
                ForEach(Array(config.listItems.enumerated()), id: \.element.id) { index, _ in
                    ListItemConfigRow(item: $config.listItems[index]) {
                        config.listItems.remove(at: index)
                    }
                }
                Button {
                    config.listItems.append(
                        DialogListItem(title: "New Item", subtitle: "Description", icon: "star.fill", isSelected: false)
                    )
                } label: {
                    HStack {
                        Image(systemName: "plus")
                            .font(.system(size: 9))
                        Text("Add Item")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var timerConfig: some View {
        ConfigSection(title: "Timer") {
            VStack(spacing: 8) {
                HStack {
                    Text("Duration")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .trailing)
                    TextField("", value: $config.timerDuration, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .frame(width: 80)
                    Text("seconds")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                ConfigField(label: "Label", text: $config.timerMessage)
                HStack {
                    Text("Urgent at")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .trailing)
                    TextField("", value: $config.timerUrgencyThreshold, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.small)
                        .frame(width: 80)
                    Text("seconds remaining")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
        }
    }
    
    // MARK: - Desktop Background
    private var desktopBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.1, green: 0.1, blue: 0.15),
                    Color(red: 0.15, green: 0.12, blue: 0.2)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Subtle desktop dots
            GeometryReader { geo in
                Canvas { context, size in
                    for x in stride(from: 0, to: size.width, by: 40) {
                        for y in stride(from: 0, to: size.height, by: 40) {
                            let rect = CGRect(x: x, y: y, width: 1, height: 1)
                            context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.03)))
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Dialog Preview
    private var dialogPreview: some View {
        ZStack {
            // Blur overlay
            if config.blurBackground && config.dialogType != .toast {
                Color.black.opacity(0.3)
            }
            
            // Position the dialog
            dialogContent
                .frame(width: min(config.width, 700), height: min(config.height, 600))
                .modifier(PositionModifier(position: config.position))
                .animation(.easeInOut(duration: 0.2), value: config.position)
        }
    }
    
    @ViewBuilder
    private var dialogContent: some View {
        switch config.dialogType {
        case .toast:
            ToastPreview(config: config)
        case .progress:
            ProgressDialogPreview(config: config)
        case .alert:
            AlertDialogPreview(config: config)
        case .info:
            InfoDialogPreview(config: config)
        case .input:
            InputDialogPreview(config: config)
        case .list:
            ListDialogPreview(config: config)
        case .timer:
            TimerDialogPreview(config: config)
        }
    }
    
    // MARK: - Code Output
    private var codeOutputPanel: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("Generated Code")
                    .font(.system(size: 12, weight: .bold))
                
                HStack(spacing: 2) {
                    ForEach(CodeOutputTab.allCases, id: \.self) { tab in
                        Button {
                            selectedCodeTab = tab
                        } label: {
                            Text(tab.rawValue)
                                .font(.system(size: 10, weight: selectedCodeTab == tab ? .semibold : .regular))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(selectedCodeTab == tab ? Color.accentColor.opacity(0.15) : Color.clear)
                                .cornerRadius(5)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                Spacer()
                
                Button {
                    let code = generateCode(for: selectedCodeTab)
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 9))
                        Text("Copy")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(5)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            
            Divider()
            
            ScrollView {
                Text(generateCode(for: selectedCodeTab))
                    .font(.system(size: 10, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .background(Color(nsColor: .textBackgroundColor))
        }
    }
    
    // MARK: - Code Generation
    private func generateCode(for tab: CodeOutputTab) -> String {
        switch tab {
        case .swift: return DialogCodeGenerator.generateSwift(config: config)
        case .reginaPro: return DialogCodeGenerator.generateReginaPro(config: config)
        case .shell: return DialogCodeGenerator.generateShell(config: config)
        case .json: return DialogCodeGenerator.generateJSON(config: config)
        }
    }
    
    // MARK: - Generate Script File
    private func generateScriptFile() {
        let panel = NSSavePanel()
        panel.title = "Save Dialog Script"
        panel.nameFieldStringValue = sanitizeFilename(config.name)
        
        // Set file extension based on selected tab
        switch selectedCodeTab {
        case .swift:
            panel.allowedContentTypes = [.swiftSource]
            panel.nameFieldStringValue += ".swift"
        case .json:
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue += ".json"
        default:
            panel.allowedContentTypes = [.shellScript]
            panel.nameFieldStringValue += ".sh"
        }
        
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            let code = generateCode(for: selectedCodeTab)
            do {
                try code.write(to: url, atomically: true, encoding: .utf8)
                
                // Make shell scripts executable
                if selectedCodeTab == .shell || selectedCodeTab == .reginaPro {
                    try FileManager.default.setAttributes(
                        [.posixPermissions: 0o755],
                        ofItemAtPath: url.path
                    )
                }
            } catch {
                print("Failed to save script: \(error)")
            }
        }
    }
    
    private func sanitizeFilename(_ name: String) -> String {
        let cleaned = name.lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .filter { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }
        return cleaned.isEmpty ? "dialog_script" : cleaned
    }
    
    // MARK: - Open Preview Window
    private func openPreviewWindow() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: config.width, height: config.height),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = config.title
        window.center()
        window.contentView = NSHostingView(rootView: dialogContent.frame(width: config.width, height: config.height))
        window.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Position Modifier
struct PositionModifier: ViewModifier {
    let position: DialogPosition
    
    func body(content: Content) -> some View {
        GeometryReader { geo in
            content
                .modifier(AlignmentModifier(position: position, containerSize: geo.size))
        }
    }
}

struct AlignmentModifier: ViewModifier {
    let position: DialogPosition
    let containerSize: CGSize
    
    func body(content: Content) -> some View {
        let hAlign: HorizontalAlignment = {
            switch position {
            case .topLeft, .bottomLeft: return .leading
            case .topRight, .bottomRight: return .trailing
            case .center, .topCenter, .bottomCenter: return .center
            }
        }()
        let vAlign: VerticalAlignment = {
            switch position {
            case .topLeft, .topRight, .topCenter: return .top
            case .bottomLeft, .bottomRight, .bottomCenter: return .bottom
            case .center: return .center
            }
        }()
        
        VStack {
            if vAlign == .bottom || vAlign == .center {
                Spacer()
            }
            HStack {
                if hAlign == .trailing || hAlign == .center {
                    Spacer()
                }
                content
                if hAlign == .leading || hAlign == .center {
                    Spacer()
                }
            }
            if vAlign == .top || vAlign == .center {
                Spacer()
            }
        }
        .padding(16)
    }
}

// MARK: - Config UI Components

struct ConfigSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.secondary)
                .tracking(0.8)
            content
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(10)
    }
}

struct ConfigField: View {
    let label: String
    @Binding var text: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)
            TextField(label, text: $text)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
        }
    }
}

struct ConfigTextEditor: View {
    let label: String
    @Binding var text: String
    
    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .trailing)
                .padding(.top, 4)
            TextEditor(text: $text)
                .font(.system(size: 11))
                .frame(height: 80)
                .scrollContentBackground(.hidden)
                .padding(4)
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5)
                )
        }
    }
}

struct ColorPresetPicker: View {
    @Binding var color: CodableColor
    
    let presets: [(String, CodableColor)] = [
        ("Blue", .accentBlue),
        ("Red", .red),
        ("Green", .green),
        ("Orange", .orange),
        ("Purple", .purple),
    ]
    
    var body: some View {
        HStack(spacing: 6) {
            ForEach(presets, id: \.0) { name, preset in
                Button {
                    color = preset
                } label: {
                    Circle()
                        .fill(preset.color)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Circle().strokeBorder(
                                colorsMatch(color, preset) ? Color.white : Color.clear,
                                lineWidth: 2
                            )
                        )
                        .shadow(color: colorsMatch(color, preset) ? preset.color.opacity(0.5) : .clear, radius: 3)
                }
                .buttonStyle(.plain)
                .help(name)
            }
            Spacer()
        }
    }
    
    private func colorsMatch(_ a: CodableColor, _ b: CodableColor) -> Bool {
        abs(a.red - b.red) < 0.01 && abs(a.green - b.green) < 0.01 && abs(a.blue - b.blue) < 0.01
    }
}

struct ButtonConfigRow: View {
    @Binding var button: DialogButton
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            TextField("Label", text: $button.label)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .frame(width: 100)
            Picker("", selection: $button.style) {
                ForEach(DialogButtonStyle.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .controlSize(.small)
            .frame(width: 100)
            Toggle("Default", isOn: $button.isDefault)
                .controlSize(.small)
            Spacer()
            Button(action: onDelete) {
                Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
    }
}

struct InputFieldConfigRow: View {
    @Binding var field: DialogInputField
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            TextField("Label", text: $field.label)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .frame(width: 80)
            Picker("", selection: $field.fieldType) {
                ForEach(DialogInputField.FieldType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .controlSize(.small)
            .frame(width: 90)
            Toggle("Required", isOn: $field.isRequired)
                .controlSize(.small)
            Spacer()
            Button(action: onDelete) {
                Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
    }
}

struct ListItemConfigRow: View {
    @Binding var item: DialogListItem
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            TextField("Title", text: $item.title)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .frame(width: 100)
            TextField("Subtitle", text: $item.subtitle)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
            TextField("Icon", text: $item.icon)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .frame(width: 80)
            Button(action: onDelete) {
                Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Template Picker
struct TemplatePickerSheet: View {
    @Environment(\.dismiss) var dismiss
    @Binding var config: DialogConfig
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Dialog Templates")
                .font(.system(size: 18, weight: .bold))
            
            Text("Choose a template as a starting point")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(DialogTemplates.all, id: \.0) { name, icon, template in
                        Button {
                            config = template
                            dismiss()
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: icon)
                                    .font(.system(size: 24))
                                    .foregroundColor(template.accentColor.color)
                                Text(name)
                                    .font(.system(size: 11, weight: .semibold))
                                    .multilineTextAlignment(.center)
                                Text(template.dialogType.rawValue)
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(nsColor: .controlBackgroundColor))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(Color(nsColor: .separatorColor).opacity(0.5), lineWidth: 0.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 360)
            
            Button("Cancel") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(24)
        .frame(width: 580)
    }
}
