import SwiftUI

// MARK: - Alert Dialog Preview
struct AlertDialogPreview: View {
    let config: DialogConfig
    
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                // Icon
                Image(systemName: config.icon.sfSymbol)
                    .font(.system(size: config.icon.size))
                    .foregroundColor(config.icon.color.color)
                    .padding(.top, 20)
                
                // Title
                Text(config.title)
                    .font(.system(size: 17, weight: .bold))
                    .multilineTextAlignment(.center)
                
                // Message
                Text(config.message)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                
                if !config.companyName.isEmpty {
                    Text(config.companyName)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary.opacity(0.7))
                }
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            if config.showDivider { Divider() }
            
            // Buttons
            buttonBar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(dialogBackground)
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
    
    private var buttonBar: some View {
        HStack(spacing: 8) {
            ForEach(config.buttons) { button in
                dialogButton(button)
            }
        }
        .padding(16)
    }
    
    @ViewBuilder
    private func dialogButton(_ button: DialogButton) -> some View {
        let bgColor: Color = {
            switch button.style {
            case .primary: return config.accentColor.color
            case .destructive: return .red
            case .secondary: return Color(nsColor: .controlBackgroundColor)
            case .link: return .clear
            }
        }()
        let fgColor: Color = {
            switch button.style {
            case .primary, .destructive: return .white
            case .secondary: return .primary
            case .link: return config.accentColor.color
            }
        }()
        
        Text(button.label)
            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
            .frame(maxWidth: button.style == .link ? nil : .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, button.style == .link ? 8 : 16)
            .background(bgColor)
            .foregroundColor(fgColor)
            .cornerRadius(8)
    }
    
    private var dialogBackground: some View {
        RoundedRectangle(cornerRadius: config.cornerRadius)
            .fill(.ultraThickMaterial)
    }
}

// MARK: - Toast Preview
struct ToastPreview: View {
    let config: DialogConfig
    
    var body: some View {
        VStack(spacing: 0) {
            // Header: icon + title + subtitle + close
            HStack(alignment: .top, spacing: 14) {
                // App icon area
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [config.accentColor.color.opacity(0.6), config.accentColor.color],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 64, height: 64)
                    
                    Image(systemName: config.icon.sfSymbol)
                        .font(.system(size: 30, weight: .medium))
                        .foregroundColor(.white)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(config.title)
                        .font(.system(size: 16, weight: .bold))
                        .lineLimit(2)
                    
                    if !config.subtitle.isEmpty {
                        Text(config.subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    } else if !config.companyName.isEmpty {
                        Text(config.companyName)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 6)
                
                Spacer()
                
                // Close button
                ZStack {
                    Circle()
                        .fill(Color(nsColor: .separatorColor).opacity(0.3))
                        .frame(width: 24, height: 24)
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 12)
            
            // Body content
            ScrollView {
                Text(config.message)
                    .font(.system(size: 13))
                    .foregroundColor(.primary.opacity(0.85))
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 14)
            }
            
            // Footer bar: timer + buttons
            if !config.buttons.isEmpty || config.autoDismissSeconds > 0 {
                Divider()
                    .opacity(0.5)
                
                HStack(spacing: 12) {
                    // Timer indicator
                    if config.autoDismissSeconds > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "timer")
                                .font(.system(size: 11))
                            Text("\(Int(config.autoDismissSeconds))s")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(.orange)
                    }
                    
                    Spacer()
                    
                    // Buttons
                    ForEach(config.buttons) { button in
                        HStack(spacing: 5) {
                            if button.style == .secondary || button.style == .link {
                                Image(systemName: "clock")
                                    .font(.system(size: 10))
                            }
                            if button.style == .primary {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.system(size: 10))
                            }
                            Text(button.label)
                                .font(.system(size: 13, weight: button.style == .primary ? .semibold : .regular))
                        }
                        .padding(.horizontal, button.style == .primary ? 18 : 14)
                        .padding(.vertical, 8)
                        .background(
                            button.style == .primary
                                ? AnyShapeStyle(config.accentColor.color)
                                : AnyShapeStyle(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                        )
                        .foregroundColor(button.style == .primary ? .white : .primary)
                        .cornerRadius(8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color(nsColor: .windowBackgroundColor).opacity(0.3))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: config.cornerRadius)
                .fill(.ultraThickMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: config.cornerRadius)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        )
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 16, y: 6)
    }
}

// MARK: - Progress Dialog Preview
struct ProgressDialogPreview: View {
    let config: DialogConfig
    
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Image(systemName: config.icon.sfSymbol)
                    .font(.system(size: config.icon.size))
                    .foregroundColor(config.icon.color.color)
                    .padding(.top, 20)
                
                Text(config.title)
                    .font(.system(size: 17, weight: .bold))
                    .multilineTextAlignment(.center)
                
                Text(config.message)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                
                VStack(spacing: 8) {
                    if config.progressIsIndeterminate {
                        ProgressView()
                            .progressViewStyle(.linear)
                    } else {
                        ProgressView(value: config.progressValue, total: 100)
                            .progressViewStyle(.linear)
                            .tint(config.accentColor.color)
                    }
                    
                    HStack {
                        Text(config.progressMessage)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        if !config.progressIsIndeterminate {
                            Text("\(Int(config.progressValue))%")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(config.accentColor.color)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            if !config.buttons.isEmpty {
                if config.showDivider { Divider() }
                HStack(spacing: 8) {
                    ForEach(config.buttons) { button in
                        Text(button.label)
                            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(button.style == .primary ? config.accentColor.color : Color(nsColor: .controlBackgroundColor))
                            .foregroundColor(button.style == .primary ? .white : .primary)
                            .cornerRadius(8)
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: config.cornerRadius).fill(.ultraThickMaterial))
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
}

// MARK: - Info Dialog Preview
struct InfoDialogPreview: View {
    let config: DialogConfig
    
    var body: some View {
        VStack(spacing: 0) {
            // Hero area
            ZStack {
                config.accentColor.color.opacity(0.08)
                VStack(spacing: 12) {
                    if config.showCompanyLogo && !config.companyName.isEmpty {
                        Text(config.companyName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                    }
                    Image(systemName: config.icon.sfSymbol)
                        .font(.system(size: config.icon.size))
                        .foregroundColor(config.icon.color.color)
                    Text(config.title)
                        .font(.system(size: 20, weight: .bold))
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 24)
            }
            .frame(maxWidth: .infinity)
            
            if config.showDivider { Divider() }
            
            // Content
            ScrollView {
                Text(config.message)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // Buttons
            if !config.buttons.isEmpty {
                if config.showDivider { Divider() }
                HStack(spacing: 8) {
                    ForEach(config.buttons) { button in
                        Text(button.label)
                            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
                            .frame(maxWidth: button.style == .link ? nil : .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, button.style == .link ? 8 : 16)
                            .background(button.style == .primary ? config.accentColor.color : (button.style == .link ? .clear : Color(nsColor: .controlBackgroundColor)))
                            .foregroundColor(button.style == .primary ? .white : (button.style == .link ? config.accentColor.color : .primary))
                            .cornerRadius(8)
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: config.cornerRadius).fill(.ultraThickMaterial))
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
}

// MARK: - Input Dialog Preview
struct InputDialogPreview: View {
    let config: DialogConfig
    @State private var dummyText = ""
    @State private var dummyBool = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: config.icon.sfSymbol)
                    .font(.system(size: config.icon.size * 0.7))
                    .foregroundColor(config.icon.color.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(config.title)
                        .font(.system(size: 16, weight: .bold))
                    if !config.message.isEmpty {
                        Text(config.message)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
            .padding(20)
            
            if config.showDivider { Divider() }
            
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(config.inputFields) { field in
                        HStack(alignment: .center) {
                            HStack(spacing: 2) {
                                Text(field.label)
                                    .font(.system(size: 12, weight: .medium))
                                if field.isRequired {
                                    Text("*")
                                        .font(.system(size: 12))
                                        .foregroundColor(.red)
                                }
                            }
                            .frame(width: 100, alignment: .trailing)
                            
                            switch field.fieldType {
                            case .text, .email, .number:
                                TextField(field.placeholder, text: .constant(""))
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.regular)
                            case .secureText:
                                SecureField(field.placeholder, text: .constant(""))
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.regular)
                            case .dropdown:
                                Picker("", selection: .constant("")) {
                                    Text(field.placeholder.isEmpty ? "Select…" : field.placeholder).tag("")
                                    ForEach(field.options, id: \.self) { Text($0).tag($0) }
                                }
                                .labelsHidden()
                            case .checkbox:
                                Toggle(field.label, isOn: .constant(false))
                                    .labelsHidden()
                                Spacer()
                            }
                        }
                    }
                }
                .padding(20)
            }
            
            if !config.buttons.isEmpty {
                if config.showDivider { Divider() }
                HStack(spacing: 8) {
                    ForEach(config.buttons) { button in
                        Text(button.label)
                            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(button.style == .primary ? config.accentColor.color : Color(nsColor: .controlBackgroundColor))
                            .foregroundColor(button.style == .primary ? .white : .primary)
                            .cornerRadius(8)
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: config.cornerRadius).fill(.ultraThickMaterial))
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
}

// MARK: - List Dialog Preview
struct ListDialogPreview: View {
    let config: DialogConfig
    @State private var selectedItem: UUID?
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: config.icon.sfSymbol)
                    .font(.system(size: config.icon.size * 0.7))
                    .foregroundColor(config.icon.color.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(config.title)
                        .font(.system(size: 16, weight: .bold))
                    Text(config.message)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(20)
            
            if config.showDivider { Divider() }
            
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(config.listItems) { item in
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(config.accentColor.color.opacity(selectedItem == item.id ? 0.15 : 0.06))
                                    .frame(width: 36, height: 36)
                                Image(systemName: item.icon)
                                    .font(.system(size: 14))
                                    .foregroundColor(config.accentColor.color)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .semibold))
                                Text(item.subtitle)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            
                            Spacer()
                            
                            if selectedItem == item.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(config.accentColor.color)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(selectedItem == item.id ? config.accentColor.color.opacity(0.06) : Color.clear)
                        )
                        .onTapGesture { selectedItem = item.id }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            
            if !config.buttons.isEmpty {
                if config.showDivider { Divider() }
                HStack(spacing: 8) {
                    ForEach(config.buttons) { button in
                        Text(button.label)
                            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
                            .frame(maxWidth: button.style == .link ? nil : .infinity)
                            .padding(.vertical, 8)
                            .padding(.horizontal, button.style == .link ? 8 : 16)
                            .background(button.style == .primary ? config.accentColor.color : (button.style == .link ? .clear : Color(nsColor: .controlBackgroundColor)))
                            .foregroundColor(button.style == .primary ? .white : (button.style == .link ? config.accentColor.color : .primary))
                            .cornerRadius(8)
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: config.cornerRadius).fill(.ultraThickMaterial))
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
}

// MARK: - Timer Dialog Preview
struct TimerDialogPreview: View {
    let config: DialogConfig
    @State private var displaySeconds: Int = 0
    
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                Image(systemName: config.icon.sfSymbol)
                    .font(.system(size: config.icon.size))
                    .foregroundColor(config.icon.color.color)
                    .padding(.top, 20)
                
                Text(config.title)
                    .font(.system(size: 17, weight: .bold))
                    .multilineTextAlignment(.center)
                
                Text(config.message)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                
                // Timer display
                VStack(spacing: 6) {
                    Text(config.timerMessage)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    
                    Text(formatTime(config.timerDuration))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(
                            config.timerDuration <= config.timerUrgencyThreshold
                                ? .red
                                : config.accentColor.color
                        )
                    
                    // Progress ring
                    ZStack {
                        Circle()
                            .stroke(Color(nsColor: .separatorColor).opacity(0.3), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: 0.7)
                            .stroke(config.accentColor.color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 60, height: 60)
                }
                .padding(.vertical, 8)
            }
            .padding(.horizontal, 24)
            
            Spacer()
            
            if !config.buttons.isEmpty {
                if config.showDivider { Divider() }
                HStack(spacing: 8) {
                    ForEach(config.buttons) { button in
                        Text(button.label)
                            .font(.system(size: 13, weight: button.isDefault ? .semibold : .regular))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                button.style == .primary ? config.accentColor.color
                                : button.style == .destructive ? Color.red
                                : Color(nsColor: .controlBackgroundColor)
                            )
                            .foregroundColor(
                                (button.style == .primary || button.style == .destructive) ? .white : .primary
                            )
                            .cornerRadius(8)
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: config.cornerRadius).fill(.ultraThickMaterial))
        .cornerRadius(config.cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }
    
    private func formatTime(_ totalSeconds: Int) -> String {
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
