import Foundation
import AppKit
import SwiftData
import CryptoKit

/// Monitors the system clipboard and stores new items in the database
@MainActor
final class ClipboardMonitor: ObservableObject {
    @Published var isMonitoring = false
    @Published var lastClipboardChange: Date?
    
    private var modelContext: ModelContext
    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private var lastHash: String = ""
    private let maxItems = 500
    private let ignoredApps: Set<String>
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.ignoredApps = Set(["com.apple.dt.Xcode", "com.apple.finder"])
        loadIgnoredApps()
    }
    
    deinit {
        stopMonitoring()
    }
    
    /// Start monitoring the clipboard
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        isMonitoring = true
        lastChangeCount = NSPasteboard.general.changeCount
        
        // Start polling every 0.5 seconds
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.checkClipboard()
            }
        }
    }
    
    /// Stop monitoring the clipboard
    func stopMonitoring() {
        isMonitoring = false
        timer?.invalidate()
        timer = nil
    }
    
    /// Check for clipboard changes and process new content
    private func checkClipboard() async {
        let currentChangeCount = NSPasteboard.general.changeCount
        
        // No change detected
        guard currentChangeCount != lastChangeCount else { return }
        
        lastChangeCount = currentChangeCount
        lastClipboardChange = Date()
        
        // Get current app info
        let currentApp = NSWorkspace.shared.frontmostApplication
        let sourceAppID = currentApp?.bundleIdentifier
        
        // Skip if from ignored app
        if let sourceAppID = sourceAppID, ignoredApps.contains(sourceAppID) {
            return
        }
        
        // Process clipboard content
        await processClipboardContent(sourceAppID: sourceAppID)
    }
    
    /// Process the current clipboard content and create ClipItem if new
    private func processClipboardContent(sourceAppID: String?) async {
        let pasteboard = NSPasteboard.general
        
        // Check for different content types
        var items: [ClipItem] = []
        
        // Text content
        if let string = pasteboard.string(forType: .string), !string.isEmpty {
            if let item = await createTextItem(content: string, sourceAppID: sourceAppID) {
                items.append(item)
            }
        }
        
        // Rich text content
        if let rtfData = pasteboard.data(forType: .rtf), !rtfData.isEmpty {
            if let item = await createRTFItem(data: rtfData, sourceAppID: sourceAppID) {
                items.append(item)
            }
        }
        
        // HTML content
        if let htmlData = pasteboard.data(forType: .html), !htmlData.isEmpty {
            if let item = await createHTMLItem(data: htmlData, sourceAppID: sourceAppID) {
                items.append(item)
            }
        }
        
        // Image content
        if let imageData = pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .png), !imageData.isEmpty {
            if let item = await createImageItem(data: imageData, sourceAppID: sourceAppID) {
                items.append(item)
            }
        }
        
        // File URLs
        if let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL], !fileURLs.isEmpty {
            for url in fileURLs {
                if let item = await createFileItem(url: url, sourceAppID: sourceAppID) {
                    items.append(item)
                }
            }
        }
        
        // Save all new items
        for item in items {
            await saveClipItem(item)
        }
        
        // Cleanup old items if needed
        await cleanupOldItems()
    }
    
    /// Create a text item from string content
    private func createTextItem(content: String, sourceAppID: String?) async -> ClipItem? {
        let data = content.data(using: .utf8) ?? Data()
        let hash = await generateHash(for: data)
        
        // Check for duplicates
        if await isDuplicate(hash: hash) {
            return nil
        }
        
        let preview = String(content.prefix(200))
        let contentSize = Int64(data.count)
        
        return ClipItem(
            type: .text,
            data: data,
            preview: preview,
            hash: hash,
            sourceAppID: sourceAppID,
            contentSize: contentSize
        )
    }
    
    /// Create an RTF item from RTF data
    private func createRTFItem(data: Data, sourceAppID: String?) async -> ClipItem? {
        let hash = await generateHash(for: data)
        
        // Check for duplicates
        if await isDuplicate(hash: hash) {
            return nil
        }
        
        // Create preview from attributed string
        let preview = await createRTFPreview(data: data)
        let contentSize = Int64(data.count)
        
        return ClipItem(
            type: .rtf,
            data: data,
            preview: preview,
            hash: hash,
            sourceAppID: sourceAppID,
            contentSize: contentSize
        )
    }
    
    /// Create an HTML item from HTML data
    private func createHTMLItem(data: Data, sourceAppID: String?) async -> ClipItem? {
        let hash = await generateHash(for: data)
        
        // Check for duplicates
        if await isDuplicate(hash: hash) {
            return nil
        }
        
        // Create preview from HTML
        let preview = await createHTMLPreview(data: data)
        let contentSize = Int64(data.count)
        
        return ClipItem(
            type: .html,
            data: data,
            preview: preview,
            hash: hash,
            sourceAppID: sourceAppID,
            contentSize: contentSize
        )
    }
    
    /// Create an image item from image data
    private func createImageItem(data: Data, sourceAppID: String?) async -> ClipItem? {
        let hash = await generateHash(for: data)
        
        // Check for duplicates
        if await isDuplicate(hash: hash) {
            return nil
        }
        
        // Create preview text
        let preview = await createImagePreview(data: data)
        let contentSize = Int64(data.count)
        
        return ClipItem(
            type: .image,
            data: data,
            preview: preview,
            hash: hash,
            sourceAppID: sourceAppID,
            contentSize: contentSize
        )
    }
    
    /// Create a file item from file URL
    private func createFileItem(url: URL, sourceAppID: String?) async -> ClipItem? {
        let data = url.absoluteString.data(using: .utf8) ?? Data()
        let hash = await generateHash(for: data)
        
        // Check for duplicates
        if await isDuplicate(hash: hash) {
            return nil
        }
        
        let preview = url.lastPathComponent
        let contentSize = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        
        return ClipItem(
            type: .file,
            data: data,
            preview: preview,
            hash: hash,
            sourceAppID: sourceAppID,
            fileURL: url.absoluteString,
            contentSize: contentSize
        )
    }
    
    /// Generate hash for content deduplication
    private func generateHash(for data: Data) async -> String {
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    /// Check if an item with this hash already exists
    private func isDuplicate(hash: String) async -> Bool {
        let descriptor = FetchDescriptor<ClipItem>(
            predicate: #Predicate { $0.hash == hash }
        )
        
        do {
            let existingItems = try modelContext.fetch(descriptor)
            return !existingItems.isEmpty
        } catch {
            print("Error checking for duplicates: \(error)")
            return false
        }
    }
    
    /// Save a clip item to the database
    private func saveClipItem(_ item: ClipItem) async {
        modelContext.insert(item)
        
        do {
            try modelContext.save()
        } catch {
            print("Error saving clip item: \(error)")
        }
    }
    
    /// Clean up old items to maintain the limit
    private func cleanupOldItems() async {
        let descriptor = FetchDescriptor<ClipItem>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        
        do {
            let allItems = try modelContext.fetch(descriptor)
            
            if allItems.count > maxItems {
                let itemsToDelete = Array(allItems.dropFirst(maxItems))
                
                for item in itemsToDelete {
                    // Don't delete pinned items
                    if !item.isPinned {
                        modelContext.delete(item)
                    }
                }
                
                try modelContext.save()
            }
        } catch {
            print("Error cleaning up old items: \(error)")
        }
    }
    
    /// Create preview text for RTF content
    private func createRTFPreview(data: Data) async -> String {
        guard let attributedString = NSAttributedString(data: data, options: [:], documentAttributes: nil) else {
            return "Rich Text Content"
        }
        
        let plainText = attributedString.string
        return String(plainText.prefix(200))
    }
    
    /// Create preview text for HTML content
    private func createHTMLPreview(data: Data) async -> String {
        guard let htmlString = String(data: data, encoding: .utf8) else {
            return "HTML Content"
        }
        
        // Strip HTML tags for preview
        let plainText = htmlString.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        return String(plainText.prefix(200))
    }
    
    /// Create preview text for image content
    private func createImagePreview(data: Data) async -> String {
        guard let image = NSImage(data: data) else {
            return "Image Content"
        }
        
        let size = image.size
        return "Image (\(Int(size.width))×\(Int(size.height)))"
    }
    
    /// Load ignored apps from user defaults
    private func loadIgnoredApps() {
        // This would load from UserDefaults in a real implementation
        // For now, we use the hardcoded set
    }
    
    /// Add an app to the ignored list
    func addIgnoredApp(_ bundleID: String) {
        // Implementation would save to UserDefaults
    }
    
    /// Remove an app from the ignored list
    func removeIgnoredApp(_ bundleID: String) {
        // Implementation would save to UserDefaults
    }
    
    /// Clear all clipboard history
    func clearHistory() async {
        let descriptor = FetchDescriptor<ClipItem>()
        
        do {
            let allItems = try modelContext.fetch(descriptor)
            
            for item in allItems {
                modelContext.delete(item)
            }
            
            try modelContext.save()
        } catch {
            print("Error clearing history: \(error)")
        }
    }
    
    /// Delete a specific item
    func deleteItem(_ item: ClipItem) async {
        modelContext.delete(item)
        
        do {
            try modelContext.save()
        } catch {
            print("Error deleting item: \(error)")
        }
    }
    
    /// Pin/unpin an item
    func togglePin(_ item: ClipItem) async {
        item.isPinned.toggle()
        
        do {
            try modelContext.save()
        } catch {
            print("Error toggling pin: \(error)")
        }
    }
}
