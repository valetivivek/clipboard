import SwiftUI
import AppKit

/// Specialized view for displaying image items in a grid layout
struct ImageGridItemView: View {
    let item: ClipItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onPaste: () -> Void
    let onCopy: () -> Void
    let onDelete: () -> Void
    let onPin: () -> Void
    
    @State private var isHovered = false
    @State private var imageSize: CGSize = .zero
    
    var body: some View {
        VStack(spacing: 8) {
            // Image thumbnail with overlay
            ZStack {
                // Main image
                if let image = item.contentImage {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 120, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(borderColor, lineWidth: 2)
                        )
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.secondary.opacity(0.2))
                        .frame(width: 120, height: 120)
                        .overlay(
                            Image(systemName: "photo")
                                .font(.system(size: 32, weight: .light))
                                .foregroundColor(.secondary)
                        )
                }
                
                // Hover overlay with actions
                if isHovered || isSelected {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.black.opacity(0.3))
                        .frame(width: 120, height: 120)
                        .overlay(
                            HStack(spacing: 12) {
                                // Paste button
                                Button(action: onPaste) {
                                    Image(systemName: "arrow.down.circle.fill")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                                
                                // Copy button
                                Button(action: onCopy) {
                                    Image(systemName: "doc.on.doc.fill")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.white)
                                }
                                .buttonStyle(.plain)
                            }
                        )
                        .transition(.opacity)
                }
            }
            
            // Image info
            VStack(spacing: 4) {
                // Image dimensions
                if imageSize != .zero {
                    Text("\(Int(imageSize.width))×\(Int(imageSize.height))")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                }
                
                // File size
                Text(item.sizeString)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                
                // Time
                Text(item.relativeTimeString)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(backgroundColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(borderColor, lineWidth: isSelected ? 2 : 0)
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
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
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(TahoeDesignTokens.springAnimation, value: isSelected)
        .onAppear {
            updateImageSize()
        }
    }
    
    // MARK: - Context Menu
    
    private var contextMenuView: some View {
        VStack {
            Button("Paste Image", action: onPaste)
                .keyboardShortcut(.return)
            
            Button("Copy Image", action: onCopy)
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
            return Color.accentColor
        } else if isHovered {
            return Color.primary.opacity(0.3)
        } else {
            return Color.clear
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateImageSize() {
        if let image = item.contentImage {
            imageSize = image.size
        }
    }
}

/// Grid layout for image items
struct ImageGridView: View {
    let items: [ClipItem]
    let selectedIndex: Int
    let onSelect: (Int) -> Void
    let onPaste: (ClipItem) -> Void
    let onCopy: (ClipItem) -> Void
    let onDelete: (ClipItem) -> Void
    let onPin: (ClipItem) -> Void
    
    private let columns = [
        GridItem(.adaptive(minimum: 140, maximum: 160), spacing: 12)
    ]
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    ImageGridItemView(
                        item: item,
                        isSelected: index == selectedIndex,
                        onSelect: { onSelect(index) },
                        onPaste: { onPaste(item) },
                        onCopy: { onCopy(item) },
                        onDelete: { onDelete(item) },
                        onPin: { onPin(item) }
                    )
                }
            }
            .padding(.horizontal, TahoeDesignTokens.spacing)
            .padding(.vertical, TahoeDesignTokens.smallSpacing)
        }
    }
}

/// Compact image list for smaller spaces
struct ImageListView: View {
    let items: [ClipItem]
    let selectedIndex: Int
    let onSelect: (Int) -> Void
    let onPaste: (ClipItem) -> Void
    let onCopy: (ClipItem) -> Void
    let onDelete: (ClipItem) -> Void
    let onPin: (ClipItem) -> Void
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        // Thumbnail
                        if let image = item.contentImage {
                            Image(nsImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 40, height: 40)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        } else {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.secondary.opacity(0.2))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Image(systemName: "photo")
                                        .font(.system(size: 16, weight: .light))
                                        .foregroundColor(.secondary)
                                )
                        }
                        
                        // Info
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.preview)
                                .font(.system(size: 13, weight: .medium))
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
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(index == selectedIndex ? Color.accentColor.opacity(0.1) : Color.clear)
                    )
                    .onTapGesture {
                        onSelect(index)
                    }
                    .onDoubleTapGesture {
                        onPaste(item)
                    }
                }
            }
            .padding(.horizontal, TahoeDesignTokens.spacing)
            .padding(.vertical, TahoeDesignTokens.smallSpacing)
        }
    }
}

// MARK: - Preview

#Preview {
    VStack {
        ImageGridItemView(
            item: ClipItem(
                type: .image,
                data: Data(),
                preview: "Screenshot 2024-01-01 at 10:30 AM",
                hash: "test",
                contentSize: 1024000
            ),
            isSelected: false,
            onSelect: {},
            onPaste: {},
            onCopy: {},
            onDelete: {},
            onPin: {}
        )
        
        ImageGridItemView(
            item: ClipItem(
                type: .image,
                data: Data(),
                preview: "Photo from Camera",
                hash: "test2",
                contentSize: 2048000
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
    .frame(width: 300)
}
