import Foundation
import AppKit
import Carbon

/// Manages global hotkeys for the clipboard manager
@MainActor
final class GlobalHotkey: ObservableObject {
    @Published var isEnabled = true
    @Published var hotkeyType: HotkeyType = .optionV
    @Published var cmdVDoublePressThreshold: TimeInterval = 0.3
    @Published var cmdVHoldThreshold: TimeInterval = 0.3
    
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var lastCmdVPress: Date?
    private var cmdVHoldTimer: Timer?
    private var isCmdVHeld = false
    
    weak var delegate: GlobalHotkeyDelegate?
    
    enum HotkeyType: String, CaseIterable {
        case optionV = "optionV"
        case cmdVDoublePress = "cmdVDoublePress"
        case cmdVHold = "cmdVHold"
        
        var displayName: String {
            switch self {
            case .optionV: return "Option+V"
            case .cmdVDoublePress: return "Double-press ⌘V"
            case .cmdVHold: return "Hold ⌘V"
            }
        }
    }
    
    init() {
        setupEventTap()
    }
    
    deinit {
        stopMonitoring()
    }
    
    /// Start monitoring for global hotkeys
    func startMonitoring() {
        guard isEnabled else { return }
        
        switch hotkeyType {
        case .optionV:
            startOptionVMonitoring()
        case .cmdVDoublePress, .cmdVHold:
            startCmdVMonitoring()
        }
    }
    
    /// Stop monitoring for global hotkeys
    func stopMonitoring() {
        if let eventTap = eventTap {
            CFMachPortInvalidate(eventTap)
            self.eventTap = nil
        }
        
        if let runLoopSource = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            self.runLoopSource = nil
        }
        
        cmdVHoldTimer?.invalidate()
        cmdVHoldTimer = nil
        isCmdVHeld = false
    }
    
    /// Setup the event tap for monitoring system events
    private func setupEventTap() {
        let eventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        
        eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(eventMask),
            callback: { (proxy, type, event, refcon) in
                let hotkey = Unmanaged<GlobalHotkey>.fromOpaque(refcon!).takeUnretainedValue()
                return hotkey.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        )
        
        guard let eventTap = eventTap else {
            print("Failed to create event tap")
            return
        }
        
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: eventTap, enable: true)
    }
    
    /// Handle system events
    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        guard isEnabled else { return Unmanaged.passUnretained(event) }
        
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags
        
        switch type {
        case .keyDown:
            handleKeyDown(keyCode: keyCode, flags: flags)
        case .keyUp:
            handleKeyUp(keyCode: keyCode, flags: flags)
        default:
            break
        }
        
        return Unmanaged.passUnretained(event)
    }
    
    /// Handle key down events
    private func handleKeyDown(keyCode: CGKeyCode, flags: CGEventFlags) {
        switch hotkeyType {
        case .optionV:
            if keyCode == 9 && flags.contains(.maskAlternate) { // V key with Option
                triggerHotkey()
            }
        case .cmdVDoublePress:
            if keyCode == 9 && flags.contains(.maskCommand) { // V key with Command
                handleCmdVDoublePress()
            }
        case .cmdVHold:
            if keyCode == 9 && flags.contains(.maskCommand) { // V key with Command
                handleCmdVHold()
            }
        }
    }
    
    /// Handle key up events
    private func handleKeyUp(keyCode: CGKeyCode, flags: CGEventFlags) {
        if hotkeyType == .cmdVHold && keyCode == 9 && flags.contains(.maskCommand) {
            handleCmdVRelease()
        }
    }
    
    /// Handle Option+V hotkey
    private func startOptionVMonitoring() {
        // Event tap is already set up in setupEventTap()
    }
    
    /// Handle Command+V monitoring (for double press and hold)
    private func startCmdVMonitoring() {
        // Event tap is already set up in setupEventTap()
    }
    
    /// Handle Command+V double press
    private func handleCmdVDoublePress() {
        let now = Date()
        
        if let lastPress = lastCmdVPress {
            let timeDiff = now.timeIntervalSince(lastPress)
            if timeDiff <= cmdVDoublePressThreshold {
                triggerHotkey()
                lastCmdVPress = nil
                return
            }
        }
        
        lastCmdVPress = now
    }
    
    /// Handle Command+V hold
    private func handleCmdVHold() {
        guard !isCmdVHeld else { return }
        
        isCmdVHeld = true
        cmdVHoldTimer = Timer.scheduledTimer(withTimeInterval: cmdVHoldThreshold, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.triggerHotkey()
            }
        }
    }
    
    /// Handle Command+V release
    private func handleCmdVRelease() {
        isCmdVHeld = false
        cmdVHoldTimer?.invalidate()
        cmdVHoldTimer = nil
    }
    
    /// Trigger the hotkey action
    private func triggerHotkey() {
        delegate?.hotkeyTriggered()
    }
    
    /// Update hotkey settings
    func updateSettings(
        isEnabled: Bool,
        hotkeyType: HotkeyType,
        cmdVDoublePressThreshold: TimeInterval = 0.3,
        cmdVHoldThreshold: TimeInterval = 0.3
    ) {
        self.isEnabled = isEnabled
        self.hotkeyType = hotkeyType
        self.cmdVDoublePressThreshold = cmdVDoublePressThreshold
        self.cmdVHoldThreshold = cmdVHoldThreshold
        
        // Restart monitoring with new settings
        stopMonitoring()
        if isEnabled {
            startMonitoring()
        }
    }
    
    /// Check if accessibility permissions are granted
    func checkAccessibilityPermissions() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    
    /// Request accessibility permissions
    func requestAccessibilityPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}

/// Delegate protocol for global hotkey events
protocol GlobalHotkeyDelegate: AnyObject {
    func hotkeyTriggered()
}

/// Extension to provide user-friendly hotkey descriptions
extension GlobalHotkey {
    var currentHotkeyDescription: String {
        switch hotkeyType {
        case .optionV:
            return "Press ⌥V to open clipboard history"
        case .cmdVDoublePress:
            return "Double-press ⌘V to open clipboard history"
        case .cmdVHold:
            return "Hold ⌘V for \(Int(cmdVHoldThreshold * 1000))ms to open clipboard history"
        }
    }
    
    var accessibilityPermissionRequired: Bool {
        return hotkeyType != .optionV
    }
}

/// Hotkey preferences for persistence
struct HotkeyPreferences: Codable {
    var isEnabled: Bool = true
    var hotkeyType: GlobalHotkey.HotkeyType = .optionV
    var cmdVDoublePressThreshold: TimeInterval = 0.3
    var cmdVHoldThreshold: TimeInterval = 0.3
    
    static let userDefaultsKey = "HotkeyPreferences"
    
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.userDefaultsKey)
        }
    }
    
    static func load() -> HotkeyPreferences {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let preferences = try? JSONDecoder().decode(HotkeyPreferences.self, from: data) else {
            return HotkeyPreferences()
        }
        return preferences
    }
}
