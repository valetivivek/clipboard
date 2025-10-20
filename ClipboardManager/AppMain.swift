import SwiftUI
import SwiftData
import AppKit

/// Main application entry point for Clipboard Manager
@main
struct ClipboardManagerApp: App {
    @StateObject private var clipboardMonitor: ClipboardMonitor
    @StateObject private var globalHotkey = GlobalHotkey()
    @StateObject private var pasteEngine = PasteEngine()
    
    @State private var showingOverlay = false
    @State private var showingSettings = false
    
    // Menu bar status item
    @State private var statusItem: NSStatusItem?
    
    init() {
        // Setup SwiftData model container
        let modelContainer = try! ModelContainer(
            for: ClipItem.self,
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: false,
                allowsSave: true
            )
        )
        
        // Initialize clipboard monitor with model context
        let modelContext = ModelContext(modelContainer)
        _clipboardMonitor = StateObject(wrappedValue: ClipboardMonitor(modelContext: modelContext))
    }
    
    var body: some Scene {
        // Main window (hidden by default)
        WindowGroup {
            MainWindowView()
                .environment(\.modelContext, clipboardMonitor.modelContext)
                .environmentObject(clipboardMonitor)
                .environmentObject(globalHotkey)
                .environmentObject(pasteEngine)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandGroup(after: .newItem) {
                Button("Show Clipboard History") {
                    showOverlay()
                }
                .keyboardShortcut("v", modifiers: [.option])
                
                Button("Settings...") {
                    showSettings()
                }
                .keyboardShortcut(",", modifiers: [.command])
                
                Divider()
                
                Button("Quit Clipboard Manager") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q", modifiers: [.command])
            }
        }
        
        // Settings window
        Settings {
            SettingsView()
                .environmentObject(globalHotkey)
                .environmentObject(pasteEngine)
        }
    }
    
    // MARK: - App Lifecycle
    
    func onAppLaunch() {
        setupMenuBar()
        setupGlobalHotkeys()
        startClipboardMonitoring()
        requestPermissions()
    }
    
    // MARK: - Menu Bar Setup
    
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let statusItem = statusItem {
            // Create menu
            let menu = NSMenu()
            
            // Title item
            let titleItem = NSMenuItem(title: "Clipboard Manager", action: nil, keyEquivalent: "")
            titleItem.isEnabled = false
            menu.addItem(titleItem)
            
            menu.addItem(NSMenuItem.separator())
            
            // Show clipboard history
            let showItem = NSMenuItem(
                title: "Show Clipboard History",
                action: #selector(showOverlay),
                keyEquivalent: "v"
            )
            showItem.keyEquivalentModifierMask = [.option]
            showItem.target = self
            menu.addItem(showItem)
            
            // Settings
            let settingsItem = NSMenuItem(
                title: "Settings...",
                action: #selector(showSettings),
                keyEquivalent: ","
            )
            settingsItem.target = self
            menu.addItem(settingsItem)
            
            menu.addItem(NSMenuItem.separator())
            
            // Quit
            let quitItem = NSMenuItem(
                title: "Quit Clipboard Manager",
                action: #selector(quitApp),
                keyEquivalent: "q"
            )
            quitItem.target = self
            menu.addItem(quitItem)
            
            statusItem.menu = menu
            
            // Set icon
            if let button = statusItem.button {
                button.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "Clipboard Manager")
                button.image?.isTemplate = true
            }
        }
    }
    
    // MARK: - Global Hotkeys
    
    private func setupGlobalHotkeys() {
        globalHotkey.delegate = self
        globalHotkey.startMonitoring()
    }
    
    // MARK: - Clipboard Monitoring
    
    private func startClipboardMonitoring() {
        clipboardMonitor.startMonitoring()
    }
    
    // MARK: - Permissions
    
    private func requestPermissions() {
        // Request accessibility permission if needed
        if globalHotkey.accessibilityPermissionRequired {
            globalHotkey.requestAccessibilityPermissions()
        }
        
        if !pasteEngine.isAccessibilityEnabled {
            pasteEngine.requestAccessibilityPermissions()
        }
    }
    
    // MARK: - Actions
    
    @objc private func showOverlay() {
        showingOverlay = true
    }
    
    @objc private func showSettings() {
        showingSettings = true
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Main Window View

struct MainWindowView: View {
    @EnvironmentObject private var clipboardMonitor: ClipboardMonitor
    @EnvironmentObject private var globalHotkey: GlobalHotkey
    @EnvironmentObject private var pasteEngine: PasteEngine
    
    @State private var showingOverlay = false
    @State private var showingSettings = false
    
    var body: some View {
        VStack {
            if showingOverlay {
                OverlayView(onDismiss: {
                    showingOverlay = false
                })
                .environmentObject(clipboardMonitor)
                .environmentObject(globalHotkey)
                .environmentObject(pasteEngine)
            } else {
                // Hidden main window content
                Color.clear
                    .frame(width: 1, height: 1)
            }
        }
        .onAppear {
            // Hide the main window
            if let window = NSApplication.shared.windows.first {
                window.setIsVisible(false)
            }
        }
        .onChange(of: showingOverlay) { _, newValue in
            if newValue {
                showOverlayWindow()
            }
        }
    }
    
    private func showOverlayWindow() {
        // Create a new window for the overlay
        let overlayWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 600),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        overlayWindow.level = .floating
        overlayWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        overlayWindow.isOpaque = false
        overlayWindow.backgroundColor = .clear
        overlayWindow.hasShadow = true
        
        // Center the window
        if let screen = NSScreen.main {
            let screenFrame = screen.visibleFrame
            let windowFrame = overlayWindow.frame
            let x = (screenFrame.width - windowFrame.width) / 2 + screenFrame.minX
            let y = (screenFrame.height - windowFrame.height) / 2 + screenFrame.minY
            overlayWindow.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        // Set the content view
        overlayWindow.contentView = NSHostingView(
            rootView: OverlayView(onDismiss: {
                overlayWindow.close()
                showingOverlay = false
            })
            .environmentObject(clipboardMonitor)
            .environmentObject(globalHotkey)
            .environmentObject(pasteEngine)
        )
        
        // Show the window
        overlayWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - GlobalHotkeyDelegate

extension ClipboardManagerApp: GlobalHotkeyDelegate {
    func hotkeyTriggered() {
        DispatchQueue.main.async {
            showOverlay()
        }
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon
        NSApp.setActivationPolicy(.accessory)
        
        // Setup app delegate
        NSApp.delegate = self
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false // Keep running in background
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        // Cleanup
    }
}

// MARK: - Preview

#Preview {
    MainWindowView()
        .environmentObject(ClipboardMonitor(modelContext: ModelContext(ModelContainer())))
        .environmentObject(GlobalHotkey())
        .environmentObject(PasteEngine())
}
