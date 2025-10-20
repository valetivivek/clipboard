import XCTest
import SwiftData
import AppKit
@testable import ClipboardManager

/// Tests for ClipboardMonitor functionality
final class ClipboardMonitorTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    var clipboardMonitor: ClipboardMonitor!
    
    override func setUpWithError() throws {
        // Create in-memory model container for testing
        modelContainer = try ModelContainer(
            for: ClipItem.self,
            configurations: ModelConfiguration(
                isStoredInMemoryOnly: true,
                allowsSave: true
            )
        )
        modelContext = ModelContext(modelContainer)
        clipboardMonitor = ClipboardMonitor(modelContext: modelContext)
    }
    
    override func tearDownWithError() throws {
        clipboardMonitor.stopMonitoring()
        modelContainer = nil
        modelContext = nil
    }
    
    // MARK: - Monitoring Tests
    
    func testStartStopMonitoring() throws {
        XCTAssertFalse(clipboardMonitor.isMonitoring)
        
        clipboardMonitor.startMonitoring()
        XCTAssertTrue(clipboardMonitor.isMonitoring)
        
        clipboardMonitor.stopMonitoring()
        XCTAssertFalse(clipboardMonitor.isMonitoring)
    }
    
    func testClipboardContentProcessing() async throws {
        // Set test content to clipboard
        let testString = "Test clipboard content"
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(testString, forType: .string)
        
        // Process clipboard content
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        
        // Verify item was created
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.type, .text)
        XCTAssertEqual(items.first?.preview, testString)
    }
    
    func testDuplicateDetection() async throws {
        let testString = "Duplicate test content"
        let pasteboard = NSPasteboard.general
        
        // First copy
        pasteboard.clearContents()
        pasteboard.setString(testString, forType: .string)
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        
        // Second copy (should be detected as duplicate)
        pasteboard.clearContents()
        pasteboard.setString(testString, forType: .string)
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        
        // Should still only have one item
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 1)
    }
    
    func testIgnoredApps() async throws {
        // Create a test item from an ignored app
        let testString = "Content from ignored app"
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(testString, forType: .string)
        
        // Process with ignored app ID
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.apple.finder")
        
        // Should not create an item
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 0)
    }
    
    // MARK: - Item Management Tests
    
    func testDeleteItem() async throws {
        // Create a test item
        let item = ClipItem(
            type: .text,
            data: "Test content".data(using: .utf8) ?? Data(),
            preview: "Test content",
            hash: "test-hash",
            contentSize: 12
        )
        modelContext.insert(item)
        try modelContext.save()
        
        // Verify item exists
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        XCTAssertEqual(items.count, 1)
        
        // Delete item
        await clipboardMonitor.deleteItem(item)
        
        // Verify item is deleted
        let itemsAfterDelete = try modelContext.fetch(descriptor)
        XCTAssertEqual(itemsAfterDelete.count, 0)
    }
    
    func testTogglePin() async throws {
        // Create a test item
        let item = ClipItem(
            type: .text,
            data: "Test content".data(using: .utf8) ?? Data(),
            preview: "Test content",
            hash: "test-hash",
            contentSize: 12
        )
        modelContext.insert(item)
        try modelContext.save()
        
        // Initially not pinned
        XCTAssertFalse(item.isPinned)
        
        // Toggle pin
        await clipboardMonitor.togglePin(item)
        XCTAssertTrue(item.isPinned)
        
        // Toggle again
        await clipboardMonitor.togglePin(item)
        XCTAssertFalse(item.isPinned)
    }
    
    func testClearHistory() async throws {
        // Create multiple test items
        for i in 0..<5 {
            let item = ClipItem(
                type: .text,
                data: "Item \(i)".data(using: .utf8) ?? Data(),
                preview: "Item \(i)",
                hash: "hash-\(i)",
                contentSize: Int64("Item \(i)".count)
            )
            modelContext.insert(item)
        }
        try modelContext.save()
        
        // Verify items exist
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        XCTAssertEqual(items.count, 5)
        
        // Clear history
        await clipboardMonitor.clearHistory()
        
        // Verify all items are deleted
        let itemsAfterClear = try modelContext.fetch(descriptor)
        XCTAssertEqual(itemsAfterClear.count, 0)
    }
    
    // MARK: - Content Type Tests
    
    func testTextContentProcessing() async throws {
        let testString = "Plain text content"
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(testString, forType: .string)
        
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.type, .text)
        XCTAssertEqual(items.first?.contentString, testString)
    }
    
    func testImageContentProcessing() async throws {
        // Create a simple test image
        let image = NSImage(size: NSSize(width: 100, height: 100))
        image.lockFocus()
        NSColor.red.setFill()
        NSRect(x: 0, y: 0, width: 100, height: 100).fill()
        image.unlockFocus()
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([image])
        
        await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.type, .image)
    }
    
    // MARK: - Performance Tests
    
    func testLargeContentProcessing() async throws {
        // Create large text content
        let largeText = String(repeating: "A", count: 10000)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(largeText, forType: .string)
        
        measure {
            Task {
                await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
            }
        }
    }
    
    func testMultipleContentTypes() async throws {
        let pasteboard = NSPasteboard.general
        
        // Test multiple content types in sequence
        let contentTypes = [
            ("Text content", NSPasteboard.PasteboardType.string),
            ("RTF content", NSPasteboard.PasteboardType.rtf),
            ("HTML content", NSPasteboard.PasteboardType.html)
        ]
        
        for (content, type) in contentTypes {
            pasteboard.clearContents()
            pasteboard.setString(content, forType: type)
            
            await clipboardMonitor.processClipboardContent(sourceAppID: "com.test.app")
        }
        
        let descriptor = FetchDescriptor<ClipItem>()
        let items = try modelContext.fetch(descriptor)
        
        XCTAssertEqual(items.count, 3)
    }
}
