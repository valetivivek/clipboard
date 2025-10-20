import SwiftUI
import AppKit

/// Individual row view for clipboard items in the overlay
struct ResultRowView: View {
    let item: ClipItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onPaste: () -> Void
    let onCopy: () -> Void
    let onDelete: () -> Void
    let onPin: () -> Void
    
    @State private var isHovered = false
    @State private var showingPreview = false
    
    var body: some View {
        HStack(spacing: TahoeDesignTokens.smallSpacing) {
            // Thumbnail/Icon
            thumbnailView
            
            // Content
            contentView
            
            // Actions
            actionsView
        }
        .padding(.horizontal, TahoeDesignTokens.spacing)
        .padding(.vertical, TahoeDesignTokens.smallSpacing)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(borderColor, lineWidth: 1)
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .onTapGesture {
            onSelect()
        }
        .onDoubleTapGesture {
            onPaste()
        }
        .contextMenu {
            contextMenuView
        }
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(TahoeDesignTokens.springAnimation, value: isSelected)
    }
    
    // MARK: - Thumbnail View
    
    private var thumbnailView: some View {
        Group {
            if let thumbnail = item.thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Image(systemName: item.type.systemImage)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                    )
            }
        }
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Title/Preview
            Text(item.preview)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            
            // Metadata
            HStack(spacing: 8) {
                // Type badge
                typeBadge
                
                // Size
                if item.contentSize > 0 {
                    Text(item.sizeString)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                
                // Time
                Text(item.relativeTimeString)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Type Badge
    
    private var typeBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: item.type.systemImage)
                .font(.system(size: 10, weight: .medium))
            Text(item.type.displayName)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.1))
        )
    }
    
    // MARK: - Actions View
    
    private var actionsView: some View {
        HStack(spacing: 4) {
            // Pin button
            Button(action: onPin) {
                Image(systemName: item.isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(item.isPinned ? .orange : .secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovered || isSelected ? 1.0 : 0.0)
            
            // Copy button
            Button(action: onCopy) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .opacity(isHovered || isSelected ? 1.0 : 0.0)
            
            // Delete button
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .opacity(isHovered || isSelected ? 1.0 : 0.0)
        }
        .animation(.easeInOut(duration: 0.15), value: isHovered)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
    
    // MARK: - Context Menu
    
    private var contextMenuView: some View {
        VStack {
            Button("Paste", action: onPaste)
                .keyboardShortcut(.return)
            
            Button("Copy", action: onCopy)
                .keyboardShortcut("c", modifiers: .command)
            
            Divider()
            
            Button(item.isPinned ? "Unpin" : "Pin", action: onPin)
                .keyboardShortcut("p", modifiers: .command)
            
            Divider()
            
            Button("Delete", action: onDelete)
                .keyboardShortcut(.delete, modifiers: .command)
                .foregroundColor(.red)
        }
    }
    
    // MARK: - Background Colors
    
    private var backgroundColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.1)
        } else if isHovered {
            return Color.primary.opacity(0.05)
        } else {
            return Color.clear
        }
    }
    
    private var borderColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.3)
        } else if isHovered {
            return Color.primary.opacity(0.1)
        } else {
            return Color.clear
        }
    }
}

// MARK: - Image Grid Item View

struct ImageGridItemView: View {
    let item: ClipItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onPaste: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 4) {
            // Image thumbnail
            if let image = item.contentImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(borderColor, lineWidth: 2)
                    )
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 24, weight: .light))
                            .foregroundColor(.secondary)
                    )
            }
            
            // Image info
            VStack(spacing: 2) {
                Text(item.preview)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(item.sizeString)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(backgroundColor)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .onTapGesture {
            onSelect()
        }
        .onDoubleTapGesture {
            onPaste()
        }
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(TahoeDesignTokens.springAnimation, value: isSelected)
    }
    
    private var backgroundColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.1)
        } else if isHovered {
            return Color.primary.opacity(0.05)
        } else {
            return Color.clear
        }
    }
    
    private var borderColor: Color {
        if isSelected {
            return Color.accentColor
        } else if isHovered {
            return Color.primary.opacity(0.3)
        } else {
            return Color.clear
        }
    }
}

// MARK: - File Item View

struct FileItemView: View {
    let item: ClipItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onPaste: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            // File icon
            if let url = item.fileURLValue {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "doc")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(width: 32, height: 32)
            }
            
            // File info
            VStack(alignment: .leading, spacing: 2) {
                Text(item.preview)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                HStack {
                    Text(item.sizeString)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(item.relativeTimeString)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .onTapGesture {
            onSelect()
        }
        .onDoubleTapGesture {
            onPaste()
        }
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(TahoeDesignTokens.springAnimation, value: isSelected)
    }
    
    private var backgroundColor: Color {
        if isSelected {
            return Color.accentColor.opacity(0.1)
        } else if isHovered {
            return Color.primary.opacity(0.05)
        } else {
            return Color.clear
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 8) {
        ResultRowView(
            item: ClipItem(
                type: .text,
                data: "Hello, World!".data(using: .utf8) ?? Data(),
                preview: "Hello, World!",
                hash: "test",
                contentSize: 13
            ),
            isSelected: false,
            onSelect: {},
            onPaste: {},
            onCopy: {},
            onDelete: {},
            onPin: {}
        )
        
        ResultRowView(
            item: ClipItem(
                type: .image,
                data: Data(),
                preview: "Screenshot 2024-01-01 at 10:30 AM",
                hash: "test2",
                contentSize: 1024000
            ),
            isSelected: true,
            onSelect: {},
            onPaste: {},
            onCopy: {},
            onDelete: {},
            onPin: {}
        )
    }
    .padding()
    .frame(width: 400)
}
