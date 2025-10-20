import XCTest
import SwiftData
@testable import ClipboardManager

/// Main test suite for Clipboard Manager
final class ClipboardManagerTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    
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
    }
    
    override func tearDownWithError() throws {
        modelContainer = nil
        modelContext = nil
    }
    
    // MARK: - Model Tests
    
    func testClipItemCreation() throws {
        let item = ClipItem(
            type: .text,
            data: "Hello, World!".data(using: .utf8) ?? Data(),
            preview: "Hello, World!",
            hash: "test-hash",
            contentSize: 13
        )
        
        XCTAssertEqual(item.type, .text)
        XCTAssertEqual(item.preview, "Hello, World!")
        XCTAssertEqual(item.contentSize, 13)
        XCTAssertFalse(item.isPinned)
    }
    
    func testClipItemSearch() throws {
        let item = ClipItem(
            type: .text,
            data: "Hello, World!".data(using: .utf8) ?? Data(),
            preview: "Hello, World!",
            hash: "test-hash",
            contentSize: 13
        )
        
        // Test exact match
        XCTAssertTrue(item.matches("Hello"))
        XCTAssertTrue(item.matches("World"))
        XCTAssertTrue(item.matches("Hello, World!"))
        
        // Test case insensitive
        XCTAssertTrue(item.matches("hello"))
        XCTAssertTrue(item.matches("WORLD"))
        
        // Test no match
        XCTAssertFalse(item.matches("Goodbye"))
        XCTAssertFalse(item.matches("Universe"))
    }
    
    func testClipItemFuzzySearch() throws {
        let item = ClipItem(
            type: .text,
            data: "Hello, World!".data(using: .utf8) ?? Data(),
            preview: "Hello, World!",
            hash: "test-hash",
            contentSize: 13
        )
        
        // Test fuzzy matching
        let score1 = item.fuzzyMatchScore("Hello")
        let score2 = item.fuzzyMatchScore("World")
        let score3 = item.fuzzyMatchScore("Hlo")
        let score4 = item.fuzzyMatchScore("xyz")
        
        XCTAssertGreaterThan(score1, 0.8) // High score for exact match
        XCTAssertGreaterThan(score2, 0.8) // High score for exact match
        XCTAssertGreaterThan(score3, 0.5) // Medium score for partial match
        XCTAssertLessThan(score4, 0.3) // Low score for no match
    }
    
    // MARK: - Performance Tests
    
    func testClipItemPerformance() throws {
        measure {
            // Create 1000 items
            for i in 0..<1000 {
                let item = ClipItem(
                    type: .text,
                    data: "Item \(i)".data(using: .utf8) ?? Data(),
                    preview: "Item \(i)",
                    hash: "hash-\(i)",
                    contentSize: Int64("Item \(i)".count)
                )
                modelContext.insert(item)
            }
            
            try? modelContext.save()
        }
    }
    
    func testSearchPerformance() throws {
        // Create test data
        let items = (0..<1000).map { i in
            ClipItem(
                type: .text,
                data: "Item \(i) with some content".data(using: .utf8) ?? Data(),
                preview: "Item \(i) with some content",
                hash: "hash-\(i)",
                contentSize: Int64("Item \(i) with some content".count)
            )
        }
        
        for item in items {
            modelContext.insert(item)
        }
        try modelContext.save()
        
        measure {
            // Perform search
            let descriptor = FetchDescriptor<ClipItem>()
            let allItems = try? modelContext.fetch(descriptor)
            
            let searchResults = allItems?.filter { item in
                item.matches("Item")
            } ?? []
            
            XCTAssertGreaterThan(searchResults.count, 0)
        }
    }
}
