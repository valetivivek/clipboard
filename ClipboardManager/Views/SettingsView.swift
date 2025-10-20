import SwiftUI
import AppKit

/// Settings and preferences view for the clipboard manager
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var globalHotkey = GlobalHotkey()
    @StateObject private var pasteEngine = PasteEngine()
    
    @State private var hotkeyPreferences = HotkeyPreferences.load()
    @State private var pastePreferences = PastePreferences.load()
    @State private var showingAccessibilityDialog = false
    @State private var showingAbout = false
    
    var body: some View {
        NavigationView {
            List {
                // Hotkey Settings
                Section("Hotkey Settings") {
                    hotkeySettingsView
                }
                
                // Paste Settings
                Section("Paste Settings") {
                    pasteSettingsView
                }
                
                // Privacy Settings
                Section("Privacy & Security") {
                    privacySettingsView
                }
                
                // Advanced Settings
                Section("Advanced") {
                    advancedSettingsView
                }
                
                // About
                Section("About") {
                    aboutSettingsView
                }
            }
            .navigationTitle("Clipboard Manager Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 500, height: 600)
        .onAppear {
            loadSettings()
        }
        .alert("Accessibility Permission Required", isPresented: $showingAccessibilityDialog) {
            Button("Open System Preferences") {
                openAccessibilityPreferences()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Clipboard Manager needs accessibility permission to paste content into other applications. Please grant permission in System Preferences.")
        }
        .sheet(isPresented: $showingAbout) {
            AboutView()
        }
    }
    
    // MARK: - Hotkey Settings
    
    private var hotkeySettingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Enable/Disable
            Toggle("Enable Global Hotkey", isOn: $hotkeyPreferences.isEnabled)
                .onChange(of: hotkeyPreferences.isEnabled) { _, newValue in
                    updateHotkeySettings()
                }
            
            if hotkeyPreferences.isEnabled {
                // Hotkey Type
                Picker("Hotkey Type", selection: $hotkeyPreferences.hotkeyType) {
                    ForEach(GlobalHotkey.HotkeyType.allCases, id: \.self) { type in
                        Text(type.displayName).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: hotkeyPreferences.hotkeyType) { _, _ in
                    updateHotkeySettings()
                }
                
                // Advanced settings for Command+V options
                if hotkeyPreferences.hotkeyType == .cmdVDoublePress {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Double-press threshold")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            Slider(
                                value: $hotkeyPreferences.cmdVDoublePressThreshold,
                                in: 0.1...1.0,
                                step: 0.1
                            )
                            Text("\(Int(hotkeyPreferences.cmdVDoublePressThreshold * 1000))ms")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 50)
                        }
                    }
                }
                
                if hotkeyPreferences.hotkeyType == .cmdVHold {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Hold duration")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            Slider(
                                value: $hotkeyPreferences.cmdVHoldThreshold,
                                in: 0.1...2.0,
                                step: 0.1
                            )
                            Text("\(Int(hotkeyPreferences.cmdVHoldThreshold * 1000))ms")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 50)
                        }
                    }
                }
                
                // Accessibility permission warning
                if globalHotkey.accessibilityPermissionRequired {
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                        Text("Accessibility permission required for this hotkey type")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
        }
    }
    
    // MARK: - Paste Settings
    
    private var pasteSettingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Paste Mode
            Picker("Paste Mode", selection: $pastePreferences.pasteMode) {
                ForEach(PasteEngine.PasteMode.allCases, id: \.self) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: pastePreferences.pasteMode) { _, newValue in
                pasteEngine.updatePasteMode(newValue)
                savePasteSettings()
            }
            
            // Paste mode description
            Text(pasteEngine.pasteModeDescription)
                .font(.caption)
                .foregroundColor(.secondary)
            
            // Formatting options
            Toggle("Preserve formatting when pasting", isOn: $pastePreferences.preserveFormatting)
                .onChange(of: pastePreferences.preserveFormatting) { _, _ in
                    savePasteSettings()
                }
            
            // Batch paste delay
            VStack(alignment: .leading, spacing: 8) {
                Text("Batch paste delay")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Slider(
                        value: $pastePreferences.batchPasteDelay,
                        in: 0.05...0.5,
                        step: 0.05
                    )
                    Text("\(Int(pastePreferences.batchPasteDelay * 1000))ms")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 50)
                }
            }
        }
    }
    
    // MARK: - Privacy Settings
    
    private var privacySettingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Accessibility permission
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Accessibility Permission")
                        .font(.system(size: 14, weight: .medium))
                    
                    Text("Required for pasting content into other applications")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(pasteEngine.isAccessibilityEnabled ? "Granted" : "Grant Permission") {
                    if pasteEngine.isAccessibilityEnabled {
                        // Already granted
                    } else {
                        pasteEngine.requestAccessibilityPermissions()
                    }
                }
                .buttonStyle(.bordered)
                .disabled(pasteEngine.isAccessibilityEnabled)
            }
            
            // Ignored applications
            VStack(alignment: .leading, spacing: 8) {
                Text("Ignored Applications")
                    .font(.system(size: 14, weight: .medium))
                
                Text("Clipboard Manager will not monitor these applications")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                // TODO: Add ignored apps list management
                Text("Xcode, Finder")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading, 8)
            }
        }
    }
    
    // MARK: - Advanced Settings
    
    private var advancedSettingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // History limit
            VStack(alignment: .leading, spacing: 8) {
                Text("History Limit")
                    .font(.system(size: 14, weight: .medium))
                
                HStack {
                    Slider(value: .constant(500), in: 100...1000, step: 50)
                    Text("500 items")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 80)
                }
            }
            
            // Auto-cleanup
            Toggle("Auto-cleanup old items", isOn: .constant(true))
            
            // Performance settings
            VStack(alignment: .leading, spacing: 8) {
                Text("Performance")
                    .font(.system(size: 14, weight: .medium))
                
                Toggle("Enable fuzzy search", isOn: .constant(true))
                Toggle("Show image thumbnails", isOn: .constant(true))
                Toggle("Cache previews", isOn: .constant(true))
            }
        }
    }
    
    // MARK: - About Settings
    
    private var aboutSettingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Clipboard Manager")
                        .font(.system(size: 16, weight: .semibold))
                    
                    Text("Version 1.0.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button("About") {
                    showingAbout = true
                }
                .buttonStyle(.bordered)
            }
            
            Text("A modern clipboard manager for macOS Tahoe")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Helper Methods
    
    private func loadSettings() {
        hotkeyPreferences = HotkeyPreferences.load()
        pastePreferences = PastePreferences.load()
        updateHotkeySettings()
        pasteEngine.updatePasteMode(pastePreferences.pasteMode)
    }
    
    private func updateHotkeySettings() {
        globalHotkey.updateSettings(
            isEnabled: hotkeyPreferences.isEnabled,
            hotkeyType: hotkeyPreferences.hotkeyType,
            cmdVDoublePressThreshold: hotkeyPreferences.cmdVDoublePressThreshold,
            cmdVHoldThreshold: hotkeyPreferences.cmdVHoldThreshold
        )
        saveHotkeySettings()
    }
    
    private func saveHotkeySettings() {
        hotkeyPreferences.save()
    }
    
    private func savePasteSettings() {
        pastePreferences.save()
    }
    
    private func openAccessibilityPreferences() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}

// MARK: - About View

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            // App icon
            Image(systemName: "clipboard")
                .font(.system(size: 64, weight: .light))
                .foregroundColor(.accentColor)
            
            // App info
            VStack(spacing: 8) {
                Text("Clipboard Manager")
                    .font(.system(size: 24, weight: .bold))
                
                Text("Version 1.0.0")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.secondary)
                
                Text("A modern clipboard manager for macOS Tahoe")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Features
            VStack(alignment: .leading, spacing: 8) {
                FeatureRow(icon: "magnifyingglass", text: "Smart search with fuzzy matching")
                FeatureRow(icon: "photo", text: "Image and file support")
                FeatureRow(icon: "keyboard", text: "Global hotkeys")
                FeatureRow(icon: "lock.shield", text: "Privacy-focused design")
            }
            .padding(.horizontal, 20)
            
            Spacer()
            
            // Close button
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(width: 400, height: 500)
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.accentColor)
                .frame(width: 20)
            
            Text(text)
                .font(.system(size: 14))
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
}
