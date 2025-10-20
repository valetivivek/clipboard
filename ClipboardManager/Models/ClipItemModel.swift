import Foundation
import SwiftData
import AppKit

/// Represents a single clipboard item with all metadata and content
@Model
final class ClipItem {
    /// Unique identifier for the item
    var id: UUID
    /// When this item was created/copied
    var date: Date
    /// Type of content (text, image, file, etc.)
    var type: ClipItemType
    /// Raw data stored as Data
    var data: Data
    /// Human-readable preview text
    var preview: String
    /// Hash for deduplication
    var hash: String
    /// Whether this item is pinned (won't be auto-deleted)
    var isPinned: Bool
    /// Bundle ID of the app that created this item
    var sourceAppID: String?
    /// Optional label for saved snippets
    var label: String?
    /// Hotkey for quick access (for saved snippets)
    var hotkey: String?
    /// File URL if this is a file reference
    var fileURL: String?
    /// Size of the content in bytes
    var contentSize: Int64
    /// Whether this item should be ignored in search
    var isHidden: Bool
    
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        type: ClipItemType,
        data: Data,
        preview: String,
        hash: String,
        isPinned: Bool = false,
        sourceAppID: String? = nil,
        label: String? = nil,
        hotkey: String? = nil,
        fileURL: String? = nil,
        contentSize: Int64 = 0,
        isHidden: Bool = false
    ) {
        self.id = id
        self.date = date
        self.type = type
        self.data = data
        self.preview = preview
        self.hash = hash
        self.isPinned = isPinned
        self.sourceAppID = sourceAppID
        self.label = label
        self.hotkey = hotkey
        self.fileURL = fileURL
        self.contentSize = contentSize
        self.isHidden = isHidden
    }
}

/// Types of clipboard content supported
enum ClipItemType: String, CaseIterable, Codable {
    case text = "text"
    case rtf = "rtf"
    case html = "html"
    case image = "image"
    case file = "file"
    case url = "url"
    case snippet = "snippet"
    
    var displayName: String {
        switch self {
        case .text: return "Text"
        case .rtf: return "Rich Text"
        case .html: return "HTML"
        case .image: return "Image"
        case .file: return "File"
        case .url: return "URL"
        case .snippet: return "Snippet"
        }
    }
    
    var systemImage: String {
        switch self {
        case .text: return "doc.text"
        case .rtf: return "doc.richtext"
        case .html: return "doc.html"
        case .image: return "photo"
        case .file: return "doc"
        case .url: return "link"
        case .snippet: return "bookmark"
        }
    }
}

/// Extension to provide convenient access to content
extension ClipItem {
    /// Get the content as a string (for text-based types)
    var contentString: String? {
        guard type == .text || type == .rtf || type == .html else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    /// Get the content as an image
    var contentImage: NSImage? {
        guard type == .image else { return nil }
        return NSImage(data: data)
    }
    
    /// Get the content as attributed string (for RTF/HTML)
    var contentAttributedString: NSAttributedString? {
        guard type == .rtf || type == .html else { return nil }
        return NSAttributedString(data: data, options: [:], documentAttributes: nil)
    }
    
    /// Get file URL if this is a file reference
    var fileURLValue: URL? {
        guard let fileURL = fileURL else { return nil }
        return URL(string: fileURL)
    }
    
    /// Get a thumbnail for display
    var thumbnail: NSImage? {
        switch type {
        case .image:
            return contentImage
        case .file:
            if let url = fileURLValue {
                return NSWorkspace.shared.icon(forFile: url.path)
            }
            return NSImage(systemSymbolName: "doc")
        case .url:
            return NSImage(systemSymbolName: "link")
        case .snippet:
            return NSImage(systemSymbolName: "bookmark")
        default:
            return NSImage(systemSymbolName: systemImage)
        }
    }
    
    /// Get formatted size string
    var sizeString: String {
        return ByteCountFormatter.string(fromByteCount: contentSize, countStyle: .file)
    }
    
    /// Get relative time string
    var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

/// Search and filtering extensions
extension ClipItem {
    /// Check if this item matches a search query
    func matches(_ query: String) -> Bool {
        let lowercaseQuery = query.lowercased()
        
        // Check label first (highest priority)
        if let label = label, label.lowercased().contains(lowercaseQuery) {
            return true
        }
        
        // Check preview text
        if preview.lowercased().contains(lowercaseQuery) {
            return true
        }
        
        // Check content for text types
        if let content = contentString, content.lowercased().contains(lowercaseQuery) {
            return true
        }
        
        // Check file name for file types
        if type == .file, let url = fileURLValue {
            return url.lastPathComponent.lowercased().contains(lowercaseQuery)
        }
        
        return false
    }
    
    /// Calculate fuzzy match score for search ranking
    func fuzzyMatchScore(_ query: String) -> Double {
        let lowercaseQuery = query.lowercased()
        var score: Double = 0
        
        // Label match gets highest score
        if let label = label {
            let labelScore = fuzzyScore(label.lowercased(), lowercaseQuery)
            score = max(score, labelScore * 2.0)
        }
        
        // Preview match gets medium score
        let previewScore = fuzzyScore(preview.lowercased(), lowercaseQuery)
        score = max(score, previewScore * 1.5)
        
        // Content match gets lower score
        if let content = contentString {
            let contentScore = fuzzyScore(content.lowercased(), lowercaseQuery)
            score = max(score, contentScore)
        }
        
        return score
    }
    
    /// Simple fuzzy matching algorithm
    private func fuzzyScore(_ text: String, _ query: String) -> Double {
        guard !query.isEmpty else { return 0 }
        
        let textChars = Array(text)
        let queryChars = Array(query)
        
        var textIndex = 0
        var queryIndex = 0
        var matches = 0
        var consecutiveMatches = 0
        var maxConsecutive = 0
        
        while textIndex < textChars.count && queryIndex < queryChars.count {
            if textChars[textIndex] == queryChars[queryIndex] {
                matches += 1
                consecutiveMatches += 1
                maxConsecutive = max(maxConsecutive, consecutiveMatches)
                queryIndex += 1
            } else {
                consecutiveMatches = 0
            }
            textIndex += 1
        }
        
        // Bonus for complete match
        let completeMatch = queryIndex == queryChars.count ? 1.0 : 0.0
        
        // Calculate score based on matches and consecutive matches
        let matchRatio = Double(matches) / Double(queryChars.count)
        let consecutiveBonus = Double(maxConsecutive) / Double(queryChars.count)
        
        return (matchRatio + consecutiveBonus + completeMatch) / 3.0
    }
}
