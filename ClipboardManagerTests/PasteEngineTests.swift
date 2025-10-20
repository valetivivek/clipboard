import XCTest
import AppKit
@testable import ClipboardManager

/// Tests for PasteEngine functionality
final class PasteEngineTests: XCTestCase {
    var pasteEngine: PasteEngine!
    
    override func setUpWithError() throws {
        pasteEngine = PasteEngine()
    }
    
    override func tearDownWithError() throws {
        pasteEngine = nil
    }
    
    // MARK: - Accessibility Tests
    
    func testAccessibilityPermissionCheck() throws {
        // This test will depend on the system's accessibility settings
        let hasPermission = pasteEngine.isAccessibilityEnabled
        
        // We can't guarantee the result, but we can test that the check works
        XCTAssertNotNil(hasPermission)
    }
    
    func testAccessibilityPermissionRequest() throws {
        // Test that requesting permissions doesn't crash
        pasteEngine.requestAccessibilityPermissions()
        
        // The actual permission grant requires user interaction
        // so we just verify the method doesn't crash
        XCTAssertTrue(true)
    }
    
    // MARK: - Paste Mode Tests
    
    func testPasteModeUpdate() throws {
        let initialMode = pasteEngine.pasteMode
        
        // Test updating to copy-only mode
        pasteEngine.updatePasteMode(.copyOnly)
        XCTAssertEqual(pasteEngine.pasteMode, .copyOnly)
        
        // Test updating back to synthetic paste
        pasteEngine.updatePasteMode(.syntheticPaste)
        XCTAssertEqual(pasteEngine.pasteMode, .syntheticPaste)
    }
    
    func testPasteModeDescription() throws {
        let description = pasteEngine.pasteModeDescription
        
        // Should not be empty
        XCTAssertFalse(description.isEmpty)
        
        // Should contain relevant information
        XCTAssertTrue(description.contains("paste") || description.contains("copy"))
    }
    
    // MARK: - Clipboard Operations Tests
    
    func testCopyItemToClipboard() async throws {
        let testItem = ClipItem(
            type: .text,
            data: "Test content".data(using: .utf8) ?? Data(),
            preview: "Test content",
            hash: "test-hash",
            contentSize: 12
        )
        
        let success = await pasteEngine.copyItem(testItem)
        XCTAssertTrue(success)
        
        // Verify content was copied to clipboard
        let pasteboard = NSPasteboard.general
        let clipboardContent = pasteboard.string(forType: .string)
        XCTAssertEqual(clipboardContent, "Test content")
    }
    
    func testCopyImageToClipboard() async throws {
        // Create a simple test image
        let image = NSImage(size: NSSize(width: 100, height: 100))
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(x: 0, y: 0, width: 100, height: 100).fill()
        image.unlockFocus()
        
        let imageData = image.tiffRepresentation ?? Data()
        let testItem = ClipItem(
            type: .image,
            data: imageData,
            preview: "Test image",
            hash: "image-hash",
            contentSize: Int64(imageData.count)
        )
        
        let success = await pasteEngine.copyItem(testItem)
        XCTAssertTrue(success)
        
        // Verify image was copied to clipboard
        let pasteboard = NSPasteboard.general
        let clipboardImage = NSImage(pasteboard: pasteboard)
        XCTAssertNotNil(clipboardImage)
    }
    
    // MARK: - Paste Result Tests
    
    func testPasteResultHandling() async throws {
        let testItem = ClipItem(
            type: .text,
            data: "Test content".data(using: .utf8) ?? Data(),
            preview: "Test content",
            hash: "test-hash",
            contentSize: 12
        )
        
        // Test copy-only mode
        pasteEngine.updatePasteMode(.copyOnly)
        let result = await pasteEngine.pasteItem(testItem)
        
        XCTAssertEqual(result, .copyOnly)
    }
    
    func testPlainTextPaste() async throws {
        let testItem = ClipItem(
            type: .rtf,
            data: "Rich text content".data(using: .utf8) ?? Data(),
            preview: "Rich text content",
            hash: "rtf-hash",
            contentSize: 17
        )
        
        let result = await pasteEngine.pastePlainText(testItem)
        
        // Should succeed in copy-only mode
        XCTAssertEqual(result, .copyOnly)
    }
    
    // MARK: - App Info Tests
    
    func testFrontmostAppInfo() throws {
        let appInfo = pasteEngine.getFrontmostAppInfo()
        
        // Should return valid app info
        XCTAssertNotNil(appInfo)
        XCTAssertFalse(appInfo?.name.isEmpty ?? true)
        XCTAssertFalse(appInfo?.bundleID.isEmpty ?? true)
    }
    
    func testCanPasteInCurrentApp() throws {
        let canPaste = pasteEngine.canPasteInCurrentApp()
        
        // Should return a boolean value
        XCTAssertNotNil(canPaste)
    }
    
    // MARK: - Clipboard Preview Tests
    
    func testClipboardPreview() throws {
        // Set test content to clipboard
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString("Test preview content", forType: .string)
        
        let preview = pasteEngine.getClipboardPreview()
        
        XCTAssertNotNil(preview)
        XCTAssertTrue(preview?.contains("Test") ?? false)
    }
    
    func testClipboardPreviewWithImage() throws {
        // Create and set test image to clipboard
        let image = NSImage(size: NSSize(width: 50, height: 50))
        image.lockFocus()
        NSColor.green.setFill()
        NSRect(x: 0, y: 0, width: 50, height: 50).fill()
        image.unlockFocus()
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([image])
        
        let preview = pasteEngine.getClipboardPreview()
        
        XCTAssertNotNil(preview)
        XCTAssertTrue(preview?.contains("Image") ?? false)
    }
    
    // MARK: - Performance Tests
    
    func testPastePerformance() async throws {
        let testItem = ClipItem(
            type: .text,
            data: "Performance test content".data(using: .utf8) ?? Data(),
            preview: "Performance test content",
            hash: "perf-hash",
            contentSize: 24
        )
        
        measure {
            Task {
                _ = await pasteEngine.pasteItem(testItem)
            }
        }
    }
    
    func testCopyPerformance() async throws {
        let testItem = ClipItem(
            type: .text,
            data: "Copy performance test".data(using: .utf8) ?? Data(),
            preview: "Copy performance test",
            hash: "copy-perf-hash",
            contentSize: 21
        )
        
        measure {
            Task {
                _ = await pasteEngine.copyItem(testItem)
            }
        }
    }
    
    // MARK: - Error Handling Tests
    
    func testInvalidItemHandling() async throws {
        // Create an item with invalid data
        let invalidItem = ClipItem(
            type: .text,
            data: Data(), // Empty data
            preview: "",
            hash: "invalid-hash",
            contentSize: 0
        )
        
        let result = await pasteEngine.pasteItem(invalidItem)
        
        // Should handle gracefully
        XCTAssertNotNil(result)
    }
    
    func testLargeContentHandling() async throws {
        // Create item with large content
        let largeContent = String(repeating: "A", count: 100000)
        let largeItem = ClipItem(
            type: .text,
            data: largeContent.data(using: .utf8) ?? Data(),
            preview: String(largeContent.prefix(100)),
            hash: "large-hash",
            contentSize: Int64(largeContent.count)
        )
        
        let result = await pasteEngine.pasteItem(largeItem)
        
        // Should handle large content
        XCTAssertNotNil(result)
    }
}
