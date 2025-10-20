import Foundation
import AppKit
import ApplicationServices

/// Handles pasting content into the frontmost application
@MainActor
final class PasteEngine: ObservableObject {
    @Published var isAccessibilityEnabled = false
    @Published var pasteMode: PasteMode = .syntheticPaste
    @Published var lastPasteResult: PasteResult?
    
    enum PasteMode: String, CaseIterable {
        case syntheticPaste = "syntheticPaste"
        case copyOnly = "copyOnly"
        
        var displayName: String {
            switch self {
            case .syntheticPaste: return "Paste with ⌘V"
            case .copyOnly: return "Copy to Clipboard Only"
            }
        }
    }
    
    enum PasteResult {
        case success
        case accessibilityDenied
        case noActiveApp
        case pasteFailed
        case copyOnly
    }
    
    init() {
        checkAccessibilityPermissions()
    }
    
    /// Check if accessibility permissions are granted
    func checkAccessibilityPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): false]
        isAccessibilityEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    
    /// Request accessibility permissions
    func requestAccessibilityPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        // Check again after requesting
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.checkAccessibilityPermissions()
        }
    }
    
    /// Paste a clip item into the frontmost application
    func pasteItem(_ item: ClipItem) async -> PasteResult {
        // First, copy the item to the clipboard
        let copyResult = await copyItemToClipboard(item)
        guard copyResult else {
            lastPasteResult = .pasteFailed
            return .pasteFailed
        }
        
        // If in copy-only mode, we're done
        if pasteMode == .copyOnly {
            lastPasteResult = .copyOnly
            return .copyOnly
        }
        
        // If accessibility is not enabled, fall back to copy-only
        guard isAccessibilityEnabled else {
            lastPasteResult = .accessibilityDenied
            return .accessibilityDenied
        }
        
        // Perform synthetic paste
        let pasteResult = await performSyntheticPaste()
        lastPasteResult = pasteResult
        return pasteResult
    }
    
    /// Copy an item to the system clipboard
    private func copyItemToClipboard(_ item: ClipItem) async -> Bool {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        
        switch item.type {
        case .text:
            guard let content = item.contentString else { return false }
            return pasteboard.setString(content, forType: .string)
            
        case .rtf:
            return pasteboard.setData(item.data, forType: .rtf)
            
        case .html:
            return pasteboard.setData(item.data, forType: .html)
            
        case .image:
            guard let image = item.contentImage else { return false }
            return pasteboard.writeObjects([image])
            
        case .file:
            guard let url = item.fileURLValue else { return false }
            return pasteboard.writeObjects([url])
            
        case .url:
            guard let content = item.contentString else { return false }
            return pasteboard.setString(content, forType: .string)
            
        case .snippet:
            guard let content = item.contentString else { return false }
            return pasteboard.setString(content, forType: .string)
        }
    }
    
    /// Perform synthetic paste using Accessibility API
    private func performSyntheticPaste() async -> PasteResult {
        // Get the frontmost application
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else {
            return .noActiveApp
        }
        
        // Create a synthetic Command+V key event
        let keyDownEvent = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: true) // V key
        let keyUpEvent = CGEvent(keyboardEventSource: nil, virtualKey: 9, keyDown: false)
        
        // Set Command key modifier
        keyDownEvent?.flags = .maskCommand
        keyUpEvent?.flags = .maskCommand
        
        // Post the events
        guard let keyDown = keyDownEvent, let keyUp = keyUpEvent else {
            return .pasteFailed
        }
        
        // Post key down
        keyDown.post(tap: .cghidEventTap)
        
        // Small delay between key down and key up
        try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
        
        // Post key up
        keyUp.post(tap: .cghidEventTap)
        
        return .success
    }
    
    /// Paste plain text (stripped of formatting)
    func pastePlainText(_ item: ClipItem) async -> PasteResult {
        // Extract plain text from the item
        let plainText: String
        
        switch item.type {
        case .text, .url, .snippet:
            plainText = item.contentString ?? ""
        case .rtf, .html:
            plainText = item.preview
        case .image:
            plainText = item.preview
        case .file:
            plainText = item.fileURLValue?.lastPathComponent ?? ""
        }
        
        // Create a temporary text item
        let tempItem = ClipItem(
            type: .text,
            data: plainText.data(using: .utf8) ?? Data(),
            preview: plainText,
            hash: "",
            contentSize: Int64(plainText.count)
        )
        
        return await pasteItem(tempItem)
    }
    
    /// Copy an item back to clipboard without pasting
    func copyItem(_ item: ClipItem) async -> Bool {
        return await copyItemToClipboard(item)
    }
    
    /// Get the current frontmost application info
    func getFrontmostAppInfo() -> (name: String, bundleID: String)? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        return (app.localizedName ?? "Unknown", app.bundleIdentifier ?? "Unknown")
    }
    
    /// Check if the current app supports pasting
    func canPasteInCurrentApp() -> Bool {
        guard let app = NSWorkspace.shared.frontmostApplication else { return false }
        
        // Some apps that typically don't support pasting
        let unsupportedApps = [
            "com.apple.finder",
            "com.apple.dock",
            "com.apple.menuextra.clock"
        ]
        
        if let bundleID = app.bundleIdentifier, unsupportedApps.contains(bundleID) {
            return false
        }
        
        return true
    }
    
    /// Update paste mode
    func updatePasteMode(_ mode: PasteMode) {
        pasteMode = mode
    }
    
    /// Get paste mode description
    var pasteModeDescription: String {
        switch pasteMode {
        case .syntheticPaste:
            return isAccessibilityEnabled ? 
                "Will paste with ⌘V (Accessibility enabled)" : 
                "Will copy to clipboard only (Accessibility required)"
        case .copyOnly:
            return "Will copy to clipboard only"
        }
    }
}

/// Extension for advanced paste operations
extension PasteEngine {
    /// Paste with specific formatting
    func pasteWithFormatting(_ item: ClipItem, preserveFormatting: Bool) async -> PasteResult {
        if preserveFormatting {
            return await pasteItem(item)
        } else {
            return await pastePlainText(item)
        }
    }
    
    /// Batch paste multiple items
    func pasteMultipleItems(_ items: [ClipItem]) async -> [PasteResult] {
        var results: [PasteResult] = []
        
        for item in items {
            let result = await pasteItem(item)
            results.append(result)
            
            // Small delay between pastes
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
        }
        
        return results
    }
    
    /// Get clipboard content preview
    func getClipboardPreview() -> String? {
        let pasteboard = NSPasteboard.general
        
        if let string = pasteboard.string(forType: .string) {
            return String(string.prefix(100))
        }
        
        if let image = NSImage(pasteboard: pasteboard) {
            let size = image.size
            return "Image (\(Int(size.width))×\(Int(size.height)))"
        }
        
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            return "\(urls.count) file(s)"
        }
        
        return nil
    }
}

/// Paste preferences for persistence
struct PastePreferences: Codable {
    var pasteMode: PasteEngine.PasteMode = .syntheticPaste
    var preserveFormatting: Bool = true
    var batchPasteDelay: TimeInterval = 0.1
    
    static let userDefaultsKey = "PastePreferences"
    
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.userDefaultsKey)
        }
    }
    
    static func load() -> PastePreferences {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let preferences = try? JSONDecoder().decode(PastePreferences.self, from: data) else {
            return PastePreferences()
        }
        return preferences
    }
}
