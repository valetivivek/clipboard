import SwiftUI
import AppKit
import SwiftData

/// Main overlay view for the clipboard manager with macOS Tahoe design
struct OverlayView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var clipboardMonitor = ClipboardMonitor(modelContext: ModelContext(ModelContainer()))
    @StateObject private var pasteEngine = PasteEngine()
    @StateObject private var globalHotkey = GlobalHotkey()
    
    @State private var searchText = ""
    @State private var selectedIndex = 0
    @State private var isVisible = false
    @State private var filteredItems: [ClipItem] = []
    @State private var searchResults: [ClipItem] = []
    @State private var showingSettings = false
    @State private var currentTab: ContentTab = .history
    
    @FocusState private var isSearchFocused: Bool
    
    enum ContentTab: CaseIterable {
        case history, pinned, emoji, images, files
        
        var displayName: String {
            switch self {
            case .history: return "History"
            case .pinned: return "Pinned"
            case .emoji: return "Emoji"
            case .images: return "Images"
            case .files: return "Files"
            }
        }
        
        var systemImage: String {
            switch self {
            case .history: return "clock"
            case .pinned: return "pin"
            case .emoji: return "face.smiling"
            case .images: return "photo"
            case .files: return "doc"
            }
        }
    }
    
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack {
            // Background overlay
            Color.black.opacity(0.1)
                .ignoresSafeArea()
                .onTapGesture {
                    dismissOverlay()
                }
            
            // Main panel
            if isVisible {
                FloatingPanel {
                    VStack(spacing: 0) {
                        // Header with search
                        headerView
                        
                        // Content area
                        contentView
                    }
                }
                .frame(width: TahoeDesignTokens.panelWidth)
                .frame(maxHeight: TahoeDesignTokens.panelMaxHeight)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.9).combined(with: .opacity),
                    removal: .scale(scale: 0.9).combined(with: .opacity)
                ))
                .animation(TahoeDesignTokens.springAnimation, value: isVisible)
            }
        }
        .onAppear {
            setupOverlay()
        }
        .onChange(of: searchText) { _, newValue in
            performSearch(newValue)
        }
        .onKeyPress(.escape) {
            dismissOverlay()
            return .handled
        }
        .onKeyPress(.return) {
            pasteSelectedItem()
            return .handled
        }
        .onKeyPress(.upArrow) {
            moveSelection(up: true)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveSelection(up: false)
            return .handled
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        VStack(spacing: TahoeDesignTokens.smallSpacing) {
            HStack {
                // Search field
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14, weight: .medium))
                    
                    TextField("Search clipboard history...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 16, weight: .regular))
                        .focused($isSearchFocused)
                        .onSubmit {
                            pasteSelectedItem()
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: clearSearch) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                // Settings button
                Button(action: { showingSettings = true }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            // Quick actions
            quickActionsView
        }
        .padding(TahoeDesignTokens.spacing)
        .background(
            VisualEffectView.titleBarPanel(cornerRadius: 0)
        )
    }
    
    // MARK: - Quick Actions (Windows-style tabs)
    
    private var quickActionsView: some View {
        HStack(spacing: 0) {
            // Windows-style tabs
            TabButton(
                icon: "clock",
                title: "History",
                isActive: currentTab == .history,
                action: { currentTab = .history }
            )
            
            TabButton(
                icon: "pin",
                title: "Pinned",
                isActive: currentTab == .pinned,
                action: { currentTab = .pinned }
            )
            
            TabButton(
                icon: "face.smiling",
                title: "Emoji",
                isActive: currentTab == .emoji,
                action: { currentTab = .emoji }
            )
            
            TabButton(
                icon: "photo",
                title: "Images",
                isActive: currentTab == .images,
                action: { currentTab = .images }
            )
            
            TabButton(
                icon: "doc",
                title: "Files",
                isActive: currentTab == .files,
                action: { currentTab = .files }
            )
            
            Spacer()
            
            // Clear button
            Button(action: clearHistory) {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .medium))
                    Text("Clear")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundColor(.red)
            }
            .buttonStyle(.plain)
        }
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        Group {
            switch currentTab {
            case .history:
                historyContentView
            case .pinned:
                pinnedContentView
            case .emoji:
                emojiContentView
            case .images:
                imagesContentView
            case .files:
                filesContentView
            }
        }
        .background(
            VisualEffectView.contentPanel(cornerRadius: 0)
        )
    }
    
    // MARK: - Tab Content Views
    
    private var historyContentView: some View {
        Group {
            if searchResults.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(searchResults.enumerated()), id: \.element.id) { index, item in
                            ResultRowView(
                                item: item,
                                isSelected: index == selectedIndex,
                                onSelect: { selectItem(at: index) },
                                onPaste: { pasteItem(item) },
                                onCopy: { copyItem(item) },
                                onDelete: { deleteItem(item) },
                                onPin: { togglePin(item) }
                            )
                        }
                    }
                    .padding(.horizontal, TahoeDesignTokens.spacing)
                    .padding(.vertical, TahoeDesignTokens.smallSpacing)
                }
            }
        }
    }
    
    private var pinnedContentView: some View {
        let pinnedItems = searchResults.filter { $0.isPinned }
        
        Group {
            if pinnedItems.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "pin")
                        .font(.system(size: 48, weight: .light))
                        .foregroundColor(.secondary)
                    Text("No pinned items")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                    Text("Pin items to keep them permanently")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .padding(TahoeDesignTokens.largeSpacing)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(pinnedItems.enumerated()), id: \.element.id) { index, item in
                            ResultRowView(
                                item: item,
                                isSelected: index == selectedIndex,
                                onSelect: { selectItem(at: index) },
                                onPaste: { pasteItem(item) },
                                onCopy: { copyItem(item) },
                                onDelete: { deleteItem(item) },
                                onPin: { togglePin(item) }
                            )
                        }
                    }
                    .padding(.horizontal, TahoeDesignTokens.spacing)
                    .padding(.vertical, TahoeDesignTokens.smallSpacing)
                }
            }
        }
    }
    
    private var emojiContentView: some View {
        EmojiPickerView { emoji in
            // Insert emoji into current text field
            insertEmoji(emoji)
        }
    }
    
    private var imagesContentView: some View {
        let imageItems = searchResults.filter { $0.type == .image }
        
        Group {
            if imageItems.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "photo")
                        .font(.system(size: 48, weight: .light))
                        .foregroundColor(.secondary)
                    Text("No images")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                    Text("Copy images to see them here")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .padding(TahoeDesignTokens.largeSpacing)
            } else {
                ImageGridView(
                    items: imageItems,
                    selectedIndex: selectedIndex,
                    onSelect: { selectItem(at: $0) },
                    onPaste: { pasteItem($0) },
                    onCopy: { copyItem($0) },
                    onDelete: { deleteItem($0) },
                    onPin: { togglePin($0) }
                )
            }
        }
    }
    
    private var filesContentView: some View {
        let fileItems = searchResults.filter { $0.type == .file }
        
        Group {
            if fileItems.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc")
                        .font(.system(size: 48, weight: .light))
                        .foregroundColor(.secondary)
                    Text("No files")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                    Text("Copy files to see them here")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .padding(TahoeDesignTokens.largeSpacing)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(Array(fileItems.enumerated()), id: \.element.id) { index, item in
                            FileItemView(
                                item: item,
                                isSelected: index == selectedIndex,
                                onSelect: { selectItem(at: index) },
                                onPaste: { pasteItem(item) }
                            )
                        }
                    }
                    .padding(.horizontal, TahoeDesignTokens.spacing)
                    .padding(.vertical, TahoeDesignTokens.smallSpacing)
                }
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: TahoeDesignTokens.spacing) {
            Image(systemName: "clipboard")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(.secondary)
            
            Text("No clipboard history")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.primary)
            
            Text("Copy something to get started")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
        .padding(TahoeDesignTokens.largeSpacing)
    }
    
    // MARK: - Setup
    
    private func setupOverlay() {
        // Start monitoring
        clipboardMonitor.startMonitoring()
        
        // Setup hotkey delegate
        globalHotkey.delegate = self
        
        // Load initial data
        loadClipboardHistory()
        
        // Show overlay with animation
        withAnimation(TahoeDesignTokens.springAnimation) {
            isVisible = true
        }
        
        // Focus search field
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            isSearchFocused = true
        }
    }
    
    // MARK: - Data Loading
    
    private func loadClipboardHistory() {
        let descriptor = FetchDescriptor<ClipItem>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        
        do {
            let items = try modelContext.fetch(descriptor)
            filteredItems = items
            searchResults = items
        } catch {
            print("Error loading clipboard history: \(error)")
        }
    }
    
    // MARK: - Search
    
    private func performSearch(_ query: String) {
        if query.isEmpty {
            searchResults = filteredItems
        } else {
            searchResults = filteredItems.filter { item in
                item.matches(query)
            }.sorted { item1, item2 in
                let score1 = item1.fuzzyMatchScore(query)
                let score2 = item2.fuzzyMatchScore(query)
                return score1 > score2
            }
        }
        
        // Reset selection
        selectedIndex = 0
    }
    
    private func clearSearch() {
        searchText = ""
    }
    
    // MARK: - Selection
    
    private func selectItem(at index: Int) {
        selectedIndex = index
    }
    
    private func moveSelection(up: Bool) {
        if up {
            selectedIndex = max(0, selectedIndex - 1)
        } else {
            selectedIndex = min(searchResults.count - 1, selectedIndex + 1)
        }
    }
    
    // MARK: - Actions
    
    private func pasteSelectedItem() {
        guard selectedIndex < searchResults.count else { return }
        let item = searchResults[selectedIndex]
        pasteItem(item)
    }
    
    private func pasteItem(_ item: ClipItem) {
        Task {
            let result = await pasteEngine.pasteItem(item)
            handlePasteResult(result)
        }
    }
    
    private func copyItem(_ item: ClipItem) {
        Task {
            await pasteEngine.copyItem(item)
        }
    }
    
    private func deleteItem(_ item: ClipItem) {
        Task {
            await clipboardMonitor.deleteItem(item)
            loadClipboardHistory()
        }
    }
    
    private func togglePin(_ item: ClipItem) {
        Task {
            await clipboardMonitor.togglePin(item)
        }
    }
    
    private func clearHistory() {
        Task {
            await clipboardMonitor.clearHistory()
            loadClipboardHistory()
        }
    }
    
    private func dismissOverlay() {
        withAnimation(TahoeDesignTokens.springAnimation) {
            isVisible = false
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss()
        }
    }
    
    private func handlePasteResult(_ result: PasteEngine.PasteResult) {
        switch result {
        case .success:
            dismissOverlay()
        case .accessibilityDenied:
            // Show accessibility permission dialog
            break
        case .noActiveApp:
            // Show no active app message
            break
        case .pasteFailed:
            // Show paste failed message
            break
        case .copyOnly:
            dismissOverlay()
        }
    }
    
    // MARK: - Emoji Helper
    
    private func insertEmoji(_ emoji: String) {
        // Copy emoji to clipboard
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(emoji, forType: .string)
        
        // Paste it
        Task {
            let result = await pasteEngine.pasteItem(
                ClipItem(
                    type: .text,
                    data: emoji.data(using: .utf8) ?? Data(),
                    preview: emoji,
                    hash: "emoji-\(emoji)",
                    contentSize: Int64(emoji.count)
                )
            )
            handlePasteResult(result)
        }
    }
}

// MARK: - Tab Button (Windows-style)

struct TabButton: View {
    let icon: String
    let title: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(isActive ? .primary : .secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isActive ? Color.primary.opacity(0.1) : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Emoji Picker View (Windows-style)

struct EmojiPickerView: View {
    let onEmojiSelected: (String) -> Void
    
    @State private var selectedCategory: EmojiCategory = .recent
    @State private var searchText = ""
    
    enum EmojiCategory: String, CaseIterable {
        case recent = "recent"
        case people = "people"
        case nature = "nature"
        case food = "food"
        case activity = "activity"
        case travel = "travel"
        case objects = "objects"
        case symbols = "symbols"
        case flags = "flags"
        
        var displayName: String {
            switch self {
            case .recent: return "Recent"
            case .people: return "People"
            case .nature: return "Nature"
            case .food: return "Food"
            case .activity: return "Activity"
            case .travel: return "Travel"
            case .objects: return "Objects"
            case .symbols: return "Symbols"
            case .flags: return "Flags"
            }
        }
        
        var systemImage: String {
            switch self {
            case .recent: return "clock"
            case .people: return "person.2"
            case .nature: return "leaf"
            case .food: return "fork.knife"
            case .activity: return "sportscourt"
            case .travel: return "airplane"
            case .objects: return "cube"
            case .symbols: return "number"
            case .flags: return "flag"
            }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Category tabs
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EmojiCategory.allCases, id: \.self) { category in
                        CategoryButton(
                            category: category,
                            isSelected: selectedCategory == category,
                            action: { selectedCategory = category }
                        )
                    }
                }
                .padding(.horizontal, TahoeDesignTokens.spacing)
            }
            .padding(.vertical, TahoeDesignTokens.smallSpacing)
            
            // Emoji grid
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                    ForEach(emojisForCategory(selectedCategory), id: \.self) { emoji in
                        Button(action: { onEmojiSelected(emoji) }) {
                            Text(emoji)
                                .font(.system(size: 24))
                                .frame(width: 32, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.primary.opacity(0.05))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, TahoeDesignTokens.spacing)
                .padding(.vertical, TahoeDesignTokens.smallSpacing)
            }
        }
    }
    
    private func emojisForCategory(_ category: EmojiCategory) -> [String] {
        switch category {
        case .recent:
            return ["😀", "😂", "❤️", "👍", "🔥", "💯", "✨", "🎉"]
        case .people:
            return ["😀", "😃", "😄", "😁", "😆", "😅", "🤣", "😂", "🙂", "🙃", "😉", "😊", "😇", "🥰", "😍", "🤩", "😘", "😗", "😚", "😙", "😋", "😛", "😜", "🤪", "😝", "🤑", "🤗", "🤭", "🤫", "🤔", "🤐", "🤨", "😐", "😑", "😶", "😏", "😒", "🙄", "😬", "🤥", "😔", "😪", "🤤", "😴", "😷", "🤒", "🤕", "🤢", "🤮", "🤧", "🥵", "🥶", "🥴", "😵", "🤯", "🤠", "🥳", "😎", "🤓", "🧐", "😕", "😟", "🙁", "☹️", "😮", "😯", "😲", "😳", "🥺", "😦", "😧", "😨", "😰", "😥", "😢", "😭", "😱", "😖", "😣", "😞", "😓", "😩", "😫", "🥱", "😤", "😡", "😠", "🤬", "😈", "👿", "💀", "☠️", "💩", "🤡", "👹", "👺", "👻", "👽", "👾", "🤖", "😺", "😸", "😹", "😻", "😼", "😽", "🙀", "😿", "😾"]
        case .nature:
            return ["🐶", "🐱", "🐭", "🐹", "🐰", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐮", "🐷", "🐽", "🐸", "🐵", "🙈", "🙉", "🙊", "🐒", "🦍", "🦧", "🐕", "🐩", "🦮", "🐕‍🦺", "🐈", "🐓", "🦃", "🦚", "🦜", "🦢", "🦩", "🕊️", "🐇", "🦝", "🦨", "🦡", "🦦", "🦥", "🐁", "🐀", "🐿️", "🦔", "🐾", "🐉", "🐲", "🌵", "🎄", "🌲", "🌳", "🌴", "🪵", "🌱", "🌿", "☘️", "🍀", "🎍", "🪴", "🎋", "🍃", "🍂", "🍁", "🍄", "🐚", "🪨", "🌾", "💐", "🌷", "🌹", "🥀", "🌺", "🌸", "🌼", "🌻", "🌞", "🌝", "🌛", "🌜", "🌚", "🌕", "🌖", "🌗", "🌘", "🌑", "🌒", "🌓", "🌔", "🌙", "⭐", "🌟", "💫", "✨", "☄️", "☀️", "🌤️", "⛅", "🌥️", "☁️", "🌦️", "🌧️", "⛈️", "🌩️", "🌨️", "❄️", "☃️", "⛄", "🌬️", "💨", "💧", "💦", "☔", "☂️", "🌊", "🌫️"]
        case .food:
            return ["🍎", "🍊", "🍋", "🍌", "🍉", "🍇", "🍓", "🫐", "🍈", "🍒", "🍑", "🥭", "🍍", "🥥", "🥝", "🍅", "🍆", "🥑", "🥦", "🥬", "🥒", "🌶️", "🫑", "🌽", "🥕", "🫒", "🧄", "🧅", "🥔", "🍠", "🥐", "🥖", "🍞", "🥨", "🥯", "🧀", "🥚", "🍳", "🧈", "🥞", "🧇", "🥓", "🥩", "🍗", "🍖", "🦴", "🌭", "🍔", "🍟", "🍕", "🫓", "🥙", "🥚", "🌮", "🌯", "🫔", "🥗", "🥘", "🫕", "🥫", "🍝", "🍜", "🍲", "🍛", "🍣", "🍱", "🥟", "🦪", "🍤", "🍙", "🍚", "🍘", "🍥", "🥠", "🥮", "🍢", "🍡", "🍧", "🍨", "🍦", "🥧", "🧁", "🍰", "🎂", "🍮", "🍭", "🍬", "🍫", "🍿", "🍩", "🍪", "🌰", "🥜", "🍯"]
        case .activity:
            return ["⚽", "🏀", "🏈", "⚾", "🥎", "🎾", "🏐", "🏉", "🎱", "🪀", "🏓", "🏸", "🏒", "🏑", "🥍", "🏏", "🪃", "🎣", "🤿", "🎽", "🛹", "🛷", "⛸️", "🥌", "🎿", "⛷️", "🏂", "🪂", "🏋️‍♀️", "🏋️", "🏋️‍♂️", "🤼‍♀️", "🤼", "🤼‍♂️", "🤸‍♀️", "🤸", "🤸‍♂️", "⛹️‍♀️", "⛹️", "⛹️‍♂️", "🤺", "🤾‍♀️", "🤾", "🤾‍♂️", "🏌️‍♀️", "🏌️", "🏌️‍♂️", "🏇", "🧘‍♀️", "🧘", "🧘‍♂️", "🏄‍♀️", "🏄", "🏄‍♂️", "🏊‍♀️", "🏊", "🏊‍♂️", "🤽‍♀️", "🤽", "🤽‍♂️", "🚣‍♀️", "🚣", "🚣‍♂️", "🧗‍♀️", "🧗", "🧗‍♂️", "🚵‍♀️", "🚵", "🚵‍♂️", "🚴‍♀️", "🚴", "🚴‍♂️", "🏆", "🥇", "🥈", "🥉", "🏅", "🎖️", "🏵️", "🎗️", "🎫", "🎟️", "🎪", "🤹", "🤹‍♂️", "🤹‍♀️", "🎭", "🩰", "🎨", "🎬", "🎤", "🎧", "🎼", "🎵", "🎶", "🪘", "🥁", "🪗", "🎸", "🪕", "🎺", "🎷", "🪗", "🎹", "🎻", "🪕"]
        case .travel:
            return ["🚗", "🚕", "🚙", "🚌", "🚎", "🏎️", "🚓", "🚑", "🚒", "🚐", "🛻", "🚚", "🚛", "🚜", "🏍️", "🛵", "🚲", "🛴", "🛹", "🛼", "🚁", "✈️", "🛩️", "🛫", "🛬", "🪂", "💺", "🚀", "🛸", "🚉", "🚞", "🚝", "🚄", "🚅", "🚈", "🚂", "🚆", "🚇", "🚊", "🚍", "🚘", "🚖", "🚡", "🚠", "🛰️", "🚟", "🎢", "🎡", "🎠", "⛵", "🛥️", "🚤", "⛴️", "🛳️", "🚢", "⚓", "🚧", "⛽", "🚏", "🚨", "🚥", "🚦", "🛑", "🚸", "⛔", "🚫", "🚳", "🚭", "🚯", "🚱", "🚷", "📵", "🔞", "☢️", "☣️", "⬆️", "↗️", "➡️", "↘️", "⬇️", "↙️", "⬅️", "↖️", "↕️", "↔️", "↩️", "↪️", "⤴️", "⤵️", "🔃", "🔄", "🔙", "🔚", "🔛", "🔜", "🔝"]
        case .objects:
            return ["⌚", "📱", "📲", "💻", "⌨️", "🖥️", "🖨️", "🖱️", "🖲️", "🕹️", "🗜️", "💽", "💾", "💿", "📀", "📼", "📷", "📸", "📹", "🎥", "📽️", "🎞️", "📞", "☎️", "📟", "📠", "📺", "📻", "🎙️", "🎚️", "🎛️", "🧭", "⏱️", "⏲️", "⏰", "🕰️", "⌛", "⏳", "📡", "🔋", "🔌", "💡", "🔦", "🕯️", "🪔", "🧯", "🛢️", "💸", "💵", "💴", "💶", "💷", "🪙", "💰", "💳", "💎", "⚖️", "🧰", "🔧", "🔨", "⚒️", "🛠️", "⛏️", "🪓", "🪚", "🔩", "⚙️", "🪤", "🧱", "⛓️", "🧲", "🔫", "💣", "🧨", "🪓", "🔪", "🗡️", "⚔️", "🛡️", "🚬", "⚰️", "🪦", "⚱️", "🏺", "🔮", "📿", "🧿", "💈", "⚗️", "🔭", "🔬", "🕳️", "🩹", "🩺", "💊", "💉", "🧬", "🦠", "🧫", "🧪", "🌡️", "🧹", "🧺", "🧻", "🚽", "🚰", "🚿", "🛁", "🛀", "🧴", "🧷", "🧸", "🧵", "🧶", "🪡", "🪢", "🧶", "🪣", "🪤", "🪥", "🪦", "🪧", "🪨", "🪩", "🪪", "🪫", "🪬", "🪭", "🪮", "🪯", "🪰", "🪱", "🪲", "🪳", "🪴", "🪵", "🪶", "🪷", "🪸", "🪹", "🪺", "🪻", "🪼", "🪽", "🪾", "🪿", "🫀", "🫁", "🫂", "🫃", "🫄", "🫅", "🫆", "🫇", "🫈", "🫉", "🫊", "🫋", "🫌", "🫍", "🫎", "🫏", "🫐", "🫑", "🫒", "🫓", "🫔", "🫕", "🫖", "🫗", "🫘", "🫙", "🫚", "🫛", "🫜", "🫝", "🫞", "🫟", "🫠", "🫡", "🫢", "🫣", "🫤", "🫥", "🫦", "🫧", "🫨", "🫩", "🫪", "🫫", "🫬", "🫭", "🫮", "🫯", "🫰", "🫱", "🫲", "🫳", "🫴", "🫵", "🫶", "🫷", "🫸", "🫹", "🫺", "🫻", "🫼", "🫽", "🫾", "🫿", "🬀", "🬁", "🬂", "🬃", "🬄", "🬅", "🬆", "🬇", "🬈", "🬉", "🬊", "🬋", "🬌", "🬍", "🬎", "🬏", "🬐", "🬑", "🬒", "🬓", "🬔", "🬕", "🬖", "🬗", "🬘", "🬙", "🬚", "🬛", "🬜", "🬝", "🬞", "🬟", "🬠", "🬡", "🬢", "🬣", "🬤", "🬥", "🬦", "🬧", "🬨", "🬩", "🬪", "🬫", "🬬", "🬭", "🬮", "🬯", "🬰", "🬱", "🬲", "🬳", "🬴", "🬵", "🬶", "🬷", "🬸", "🬹", "🬺", "🬻", "🬼", "🬽", "🬾", "🬿", "🭀", "🭁", "🭂", "🭃", "🭄", "🭅", "🭆", "🭇", "🭈", "🭉", "🭊", "🭋", "🭌", "🭍", "🭎", "🭏", "🭐", "🭑", "🭒", "🭓", "🭔", "🭕", "🭖", "🭗", "🭘", "🭙", "🭚", "🭛", "🭜", "🭝", "🭞", "🭟", "🭠", "🭡", "🭢", "🭣", "🭤", "🭥", "🭦", "🭧", "🭨", "🭩", "🭪", "🭫", "🭬", "🭭", "🭮", "🭯", "🭰", "🭱", "🭲", "🭳", "🭴", "🭵", "🭶", "🭷", "🭸", "🭹", "🭺", "🭻", "🭼", "🭽", "🭾", "🭿", "🮀", "🮁", "🮂", "🮃", "🮄", "🮅", "🮆", "🮇", "🮈", "🮉", "🮊", "🮋", "🮌", "🮍", "🮎", "🮏", "🮐", "🮑", "🮒", "🮓", "🮔", "🮕", "🮖", "🮗", "🮘", "🮙", "🮚", "🮛", "🮜", "🮝", "🮞", "🮟", "🮠", "🮡", "🮢", "🮣", "🮤", "🮥", "🮦", "🮧", "🮨", "🮩", "🮪", "🮫", "🮬", "🮭", "🮮", "🮯", "🮰", "🮱", "🮲", "🮳", "🮴", "🮵", "🮶", "🮷", "🮸", "🮹", "🮺", "🮻", "🮼", "🮽", "🮾", "🮿", "🯀", "🯁", "🯂", "🯃", "🯄", "🯅", "🯆", "🯇", "🯈", "🯉", "🯊", "🯋", "🯌", "🯍", "🯎", "🯏", "🯐", "🯑", "🯒", "🯓", "🯔", "🯕", "🯖", "🯗", "🯘", "🯙", "🯚", "🯛", "🯜", "🯝", "🯞", "🯟", "🯠", "🯡", "🯢", "🯣", "🯤", "🯥", "🯦", "🯧", "🯨", "🯩", "🯪", "🯫", "🯬", "🯭", "🯮", "🯯", "🯰", "🯱", "🯲", "🯳", "🯴", "🯵", "🯶", "🯷", "🯸", "🯹", "🯺", "🯻", "🯼", "🯽", "🯾", "🯿", "🰀", "🰁", "🰂", "🰃", "🰄", "🰅", "🰆", "🰇", "🰈", "🰉", "🰊", "🰋", "🰌", "🰍", "🰎", "🰏", "🰐", "🰑", "🰒", "🰓", "🰔", "🰕", "🰖", "🰗", "🰘", "🰙", "🰚", "🰛", "🰜", "🰝", "🰞", "🰟", "🰠", "🰡", "🰢", "🰣", "🰤", "🰥", "🰦", "🰧", "🰨", "🰩", "🰪", "🰫", "🰬", "🰭", "🰮", "🰯", "🰰", "🰱", "🰲", "🰳", "🰴", "🰵", "🰶", "🰷", "🰸", "🰹", "🰺", "🰻", "🰼", "🰽", "🰾", "🰿", "🱀", "🱁", "🱂", "🱃", "🱄", "🱅", "🱆", "🱇", "🱈", "🱉", "🱊", "🱋", "🱌", "🱍", "🱎", "🱏", "🱐", "🱑", "🱒", "🱓", "🱔", "🱕", "🱖", "🱗", "🱘", "🱙", "🱚", "🱛", "🱜", "🱝", "🱞", "🱟", "🱠", "🱡", "🱢", "🱣", "🱤", "🱥", "🱦", "🱧", "🱨", "🱩", "🱪", "🱫", "🱬", "🱭", "🱮", "🱯", "🱰", "🱱", "🱲", "🱳", "🱴", "🱵", "🱶", "🱷", "🱸", "🱹", "🱺", "🱻", "🱼", "🱽", "🱾", "🱿", "🲀", "🲁", "🲂", "🲃", "🲄", "🲅", "🲆", "🲇", "🲈", "🲉", "🲊", "🲋", "🲌", "🲍", "🲎", "🲏", "🲐", "🲑", "🲒", "🲓", "🲔", "🲕", "🲖", "🲗", "🲘", "🲙", "🲚", "🲛", "🲜", "🲝", "🲞", "🲟", "🲠", "🲡", "🲢", "🲣", "🲤", "🲥", "🲦", "🲧", "🲨", "🲩", "🲪", "🲫", "🲬", "🲭", "🲮", "🲯", "🲰", "🲱", "🲲", "🲳", "🲴", "🲵", "🲶", "🲷", "🲸", "🲹", "🲺", "🲻", "🲼", "🲽", "🲾", "🲿", "🳀", "🳁", "🳂", "🳃", "🳄", "🳅", "🳆", "🳇", "🳈", "🳉", "🳊", "🳋", "🳌", "🳍", "🳎", "🳏", "🳐", "🳑", "🳒", "🳓", "🳔", "🳕", "🳖", "🳗", "🳘", "🳙", "🳚", "🳛", "🳜", "🳝", "🳞", "🳟", "🳠", "🳡", "🳢", "🳣", "🳤", "🳥", "🳦", "🳧", "🳨", "🳩", "🳪", "🳫", "🳬", "🳭", "🳮", "🳯", "🳰", "🳱", "🳲", "🳳", "🳴", "🳵", "🳶", "🳷", "🳸", "🳹", "🳺", "🳻", "🳼", "🳽", "🳾", "🳿", "🴀", "🴁", "🴂", "🴃", "🴄", "🴅", "🴆", "🴇", "🴈", "🴉", "🴊", "🴋", "🴌", "🴍", "🴎", "🴏", "🴐", "🴑", "🴒", "🴓", "🴔", "🴕", "🴖", "🴗", "🴘", "🴙", "🴚", "🴛", "🴜", "🴝", "🴞", "🴟", "🴠", "🴡", "🴢", "🴣", "🴤", "🴥", "🴦", "🴧", "🴨", "🴩", "🴪", "🴫", "🴬", "🴭", "🴮", "🴯", "🴰", "🴱", "🴲", "🴳", "🴴", "🴵", "🴶", "🴷", "🴸", "🴹", "🴺", "🴻", "🴼", "🴽", "🴾", "🴿", "🵀", "🵁", "🵂", "🵃", "🵄", "🵅", "🵆", "🵇", "🵈", "🵉", "🵊", "🵋", "🵌", "🵍", "🵎", "🵏", "🵐", "🵑", "🵒", "🵓", "🵔", "🵕", "🵖", "🵗", "🵘", "🵙", "🵚", "🵛", "🵜", "🵝", "🵞", "🵟", "🵠", "🵡", "🵢", "🵣", "🵤", "🵥", "🵦", "🵧", "🵨", "🵩", "🵪", "🵫", "🵬", "🵭", "🵮", "🵯", "🵰", "🵱", "🵲", "🵳", "🵴", "🵵", "🵶", "🵷", "🵸", "🵹", "🵺", "🵻", "🵼", "🵽", "🵾", "🵿", "🶀", "🶁", "🶂", "🶃", "🶄", "🶅", "🶆", "🶇", "🶈", "🶉", "🶊", "🶋", "🶌", "🶍", "🶎", "🶏", "🶐", "🶑", "🶒", "🶓", "🶔", "🶕", "🶖", "🶗", "🶘", "🶙", "🶚", "🶛", "🶜", "🶝", "🶞", "🶟", "🶠", "🶡", "🶢", "🶣", "🶤", "🶥", "🶦", "🶧", "🶨", "🶩", "🶪", "🶫", "🶬", "🶭", "🶮", "🶯", "🶰", "🶱", "🶲", "🶳", "🶴", "🶵", "🶶", "🶷", "🶸", "🶹", "🶺", "🶻", "🶼", "🶽", "🶾", "🶿", "🷀", "🷁", "🷂", "🷃", "🷄", "🷅", "🷆", "🷇", "🷈", "🷉", "🷊", "🷋", "🷌", "🷍", "🷎", "🷏", "🷐", "🷑", "🷒", "🷓", "🷔", "🷕", "🷖", "🷗", "🷘", "🷙", "🷚", "🷛", "🷜", "🷝", "🷞", "🷟", "🷠", "🷡", "🷢", "🷣", "🷤", "🷥", "🷦", "🷧", "🷨", "🷩", "🷪", "🷫", "🷬", "🷭", "🷮", "🷯", "🷰", "🷱", "🷲", "🷳", "🷴", "🷵", "🷶", "🷷", "🷸", "🷹", "🷺", "🷻", "🷼", "🷽", "🷾", "🷿", "🸀", "🸁", "🸂", "🸃", "🸄", "🸅", "🸆", "🸇", "🸈", "🸉", "🸊", "🸋", "🸌", "🸍", "🸎", "🸏", "🸐", "🸑", "🸒", "🸓", "🸔", "🸕", "🸖", "🸗", "🸘", "🸙", "🸚", "🸛", "🸜", "🸝", "🸞", "🸟", "🸠", "🸡", "🸢", "🸣", "🸤", "🸥", "🸦", "🸧", "🸨", "🸩", "🸪", "🸫", "🸬", "🸭", "🸮", "🸯", "🸰", "🸱", "🸲", "🸳", "🸴", "🸵", "🸶", "🸷", "🸸", "🸹", "🸺", "🸻", "🸼", "🸽", "🸾", "🸿", "🹀", "🹁", "🹂", "🹃", "🹄", "🹅", "🹆", "🹇", "🹈", "🹉", "🹊", "🹋", "🹌", "🹍", "🹎", "🹏", "🹐", "🹑", "🹒", "🹓", "🹔", "🹕", "🹖", "🹗", "🹘", "🹙", "🹚", "🹛", "🹜", "🹝", "🹞", "🹟", "🹠", "🹡", "🹢", "🹣", "🹤", "🹥", "🹦", "🹧", "🹨", "🹩", "🹪", "🹫", "🹬", "🹭", "🹮", "🹯", "🹰", "🹱", "🹲", "🹳", "🹴", "🹵", "🹶", "🹷", "🹸", "🹹", "🹺", "🹻", "🹼", "🹽", "🹾", "🹿", "🺀", "🺁", "🺂", "🺃", "🺄", "🺅", "🺆", "🺇", "🺈", "🺉", "🺊", "🺋", "🺌", "🺍", "🺎", "🺏", "🺐", "🺑", "🺒", "🺓", "🺔", "🺕", "🺖", "🺗", "🺘", "🺙", "🺚", "🺛", "🺜", "🺝", "🺞", "🺟", "🺠", "🺡", "🺢", "🺣", "🺤", "🺥", "🺦", "🺧", "🺨", "🺩", "🺪", "🺫", "🺬", "🺭", "🺮", "🺯", "🺰", "🺱", "🺲", "🺳", "🺴", "🺵", "🺶", "🺷", "🺸", "🺹", "🺺", "🺻", "🺼", "🺽", "🺾", "🺿", "🻀", "🻁", "🻂", "🻃", "🻄", "🻅", "🻆", "🻇", "🻈", "🻉", "🻊", "🻋", "🻌", "🻍", "🻎", "🻏", "🻐", "🻑", "🻒", "🻓", "🻔", "🻕", "🻖", "🻗", "🻘", "🻙", "🻚", "🻛", "🻜", "🻝", "🻞", "🻟", "🻠", "🻡", "🻢", "🻣", "🻤", "🻥", "🻦", "🻧", "🻨", "🻩", "🻪", "🻫", "🻬", "🻭", "🻮", "🻯", "🻰", "🻱", "🻲", "🻳", "🻴", "🻵", "🻶", "🻷", "🻸", "🻹", "🻺", "🻻", "🻼", "🻽", "🻾", "🻿", "🼀", "🼁", "🼂", "🼃", "🼄", "🼅", "🼆", "🼇", "🼈", "🼉", "🼊", "🼋", "🼌", "🼍", "🼎", "🼏", "🼐", "🼑", "🼒", "🼓", "🼔", "🼕", "🼖", "🼗", "🼘", "🼙", "🼚", "🼛", "🼜", "🼝", "🼞", "🼟", "🼠", "🼡", "🼢", "🼣", "🼤", "🼥", "🼦", "🼧", "🼨", "🼩", "🼪", "🼫", "🼬", "🼭", "🼮", "🼯", "🼰", "🼱", "🼲", "🼳", "🼴", "🼵", "🼶", "🼷", "🼸", "🼹", "🼺", "🼻", "🼼", "🼽", "🼾", "🼿", "🽀", "🽁", "🽂", "🽃", "🽄", "🽅", "🽆", "🽇", "🽈", "🽉", "🽊", "🽋", "🽌", "🽍", "🽎", "🽏", "🽐", "🽑", "🽒", "🽓", "🽔", "🽕", "🽖", "🽗", "🽘", "🽙", "🽚", "🽛", "🽜", "🽝", "🽞", "🽟", "🽠", "🽡", "🽢", "🽣", "🽤", "🽥", "🽦", "🽧", "🽨", "🽩", "🽪", "🽫", "🽬", "🽭", "🽮", "🽯", "🽰", "🽱", "🽲", "🽳", "🽴", "🽵", "🽶", "🽷", "🽸", "🽹", "🽺", "🽻", "🽼", "🽽", "🽾", "🽿", "🾀", "🾁", "🾂", "🾃", "🾄", "🾅", "🾆", "🾇", "🾈", "🾉", "🾊", "🾋", "🾌", "🾍", "🾎", "🾏", "🾐", "🾑", "🾒", "🾓", "🾔", "🾕", "🾖", "🾗", "🾘", "🾙", "🾚", "🾛", "🾜", "🾝", "🾞", "🾟", "🾠", "🾡", "🾢", "🾣", "🾤", "🾥", "🾦", "🾧", "🾨", "🾩", "🾪", "🾫", "🾬", "🾭", "🾮", "🾯", "🾰", "🾱", "🾲", "🾳", "🾴", "🾵", "🾶", "🾷", "🾸", "🾹", "🾺", "🾻", "🾼", "🾽", "🾾", "🾿", "🿀", "🿁", "🿂", "🿃", "🿄", "🿅", "🿆", "🿇", "🿈", "🿉", "🿊", "🿋", "🿌", "🿍", "🿎", "🿏", "🿐", "🿑", "🿒", "🿓", "🿔", "🿕", "🿖", "🿗", "🿘", "🿙", "🿚", "🿛", "🿜", "🿝", "🿞", "🿟", "🿠", "🿡", "🿢", "🿣", "🿤", "🿥", "🿦", "🿧", "🿨", "🿩", "🿪", "🿫", "🿬", "🿭", "🿮", "🿯", "🿰", "🿱", "🿲", "🿳", "🿴", "🿵", "🿶", "🿷", "🿸", "🿹", "🿺", "🿻", "🿼", "🿽", "🿾", "🿿"]
        case .symbols:
            return ["❤️", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍", "🤎", "💔", "❣️", "💕", "💞", "💓", "💗", "💖", "💘", "💝", "💟", "☮️", "✝️", "☪️", "🕉️", "☸️", "✡️", "🔯", "🕎", "☯️", "☦️", "🛐", "⛎", "♈", "♉", "♊", "♋", "♌", "♍", "♎", "♏", "♐", "♑", "♒", "♓", "🆔", "⚛️", "🉑", "☢️", "☣️", "📴", "📳", "🈶", "🈚", "🈸", "🈺", "🈷️", "✴️", "🆚", "💮", "🉐", "㊙️", "㊗️", "🈴", "🈵", "🈹", "🈲", "🅰️", "🅱️", "🆎", "🆑", "🅾️", "🆘", "❌", "⭕", "🛑", "⛔", "📛", "🚫", "💯", "💢", "♨️", "🚷", "🚯", "🚳", "🚱", "🔞", "📵", "🚭", "❗", "❕", "❓", "❔", "‼️", "⁉️", "🔅", "🔆", "〽️", "⚠️", "🚸", "🔱", "⚜️", "🔰", "♻️", "✅", "🈯", "💹", "❇️", "✳️", "❎", "🌐", "💠", "Ⓜ️", "🌀", "💤", "🏧", "🚾", "♿", "🅿️", "🈳", "🈂️", "🛂", "🛃", "🛄", "🛅", "🚹", "🚺", "🚼", "⚧", "🚻", "🚮", "🎦", "📶", "🈁", "🔣", "🔤", "ℹ️", "🔡", "🔢", "🔠", "🆖", "🆗", "🆙", "🆒", "🆕", "🆓", "0️⃣", "1️⃣", "2️⃣", "3️⃣", "4️⃣", "5️⃣", "6️⃣", "7️⃣", "8️⃣", "9️⃣", "🔟", "🔢", "#️⃣", "*️⃣", "⏏️", "▶️", "⏸️", "⏯️", "⏹️", "⏺️", "⏭️", "⏮️", "⏩", "⏪", "⏫", "⏬", "◀️", "🔼", "🔽", "➡️", "⬅️", "⬆️", "⬇️", "↗️", "↘️", "↙️", "↖️", "↕️", "↔️", "↩️", "↪️", "⤴️", "⤵️", "🔀", "🔁", "🔂", "🔃", "🔄", "🔅", "🔆", "🎵", "🎶", "➕", "➖", "➗", "✖️", "♾️", "💲", "💱", "™️", "©️", "®️", "〰️", "➿", "🔚", "🔙", "🔛", "🔝", "🔜"]
        case .flags:
            return ["🏁", "🚩", "🎌", "🏴", "🏳️", "🏳️‍🌈", "🏳️‍⚧️", "🏴‍☠️", "🇦🇨", "🇦🇩", "🇦🇪", "🇦🇫", "🇦🇬", "🇦🇮", "🇦🇱", "🇦🇲", "🇦🇴", "🇦🇶", "🇦🇷", "🇦🇸", "🇦🇹", "🇦🇺", "🇦🇼", "🇦🇽", "🇦🇿", "🇧🇦", "🇧🇧", "🇧🇩", "🇧🇪", "🇧🇫", "🇧🇬", "🇧🇭", "🇧🇮", "🇧🇯", "🇧🇱", "🇧🇲", "🇧🇳", "🇧🇴", "🇧🇶", "🇧🇷", "🇧🇸", "🇧🇹", "🇧🇻", "🇧🇼", "🇧🇾", "🇧🇿", "🇨🇦", "🇨🇨", "🇨🇩", "🇨🇫", "🇨🇬", "🇨🇭", "🇨🇮", "🇨🇰", "🇨🇱", "🇨🇲", "🇨🇳", "🇨🇴", "🇨🇵", "🇨🇷", "🇨🇺", "🇨🇻", "🇨🇼", "🇨🇽", "🇨🇾", "🇨🇿", "🇩🇪", "🇩🇬", "🇩🇯", "🇩🇰", "🇩🇲", "🇩🇴", "🇩🇿", "🇪🇦", "🇪🇨", "🇪🇪", "🇪🇬", "🇪🇭", "🇪🇷", "🇪🇸", "🇪🇹", "🇪🇺", "🇫🇮", "🇫🇯", "🇫🇰", "🇫🇲", "🇫🇴", "🇫🇷", "🇬🇦", "🇬🇧", "🇬🇩", "🇬🇪", "🇬🇫", "🇬🇬", "🇬🇭", "🇬🇮", "🇬🇱", "🇬🇲", "🇬🇳", "🇬🇵", "🇬🇶", "🇬🇷", "🇬🇸", "🇬🇹", "🇬🇺", "🇬🇼", "🇬🇾", "🇭🇰", "🇭🇲", "🇭🇳", "🇭🇷", "🇭🇹", "🇭🇺", "🇮🇨", "🇮🇩", "🇮🇪", "🇮🇱", "🇮🇲", "🇮🇳", "🇮🇴", "🇮🇶", "🇮🇷", "🇮🇸", "🇮🇹", "🇯🇪", "🇯🇲", "🇯🇴", "🇯🇵", "🇰🇪", "🇰🇬", "🇰🇭", "🇰🇮", "🇰🇲", "🇰🇳", "🇰🇵", "🇰🇷", "🇰🇼", "🇰🇾", "🇰🇿", "🇱🇦", "🇱🇧", "🇱🇨", "🇱🇮", "🇱🇰", "🇱🇷", "🇱🇸", "🇱🇹", "🇱🇺", "🇱🇻", "🇱🇾", "🇲🇦", "🇲🇨", "🇲🇩", "🇲🇪", "🇲🇫", "🇲🇬", "🇲🇭", "🇲🇰", "🇲🇱", "🇲🇲", "🇲🇳", "🇲🇴", "🇲🇵", "🇲🇶", "🇲🇷", "🇲🇸", "🇲🇹", "🇲🇺", "🇲🇻", "🇲🇼", "🇲🇽", "🇲🇾", "🇲🇿", "🇳🇦", "🇳🇨", "🇳🇪", "🇳🇫", "🇳🇬", "🇳🇮", "🇳🇱", "🇳🇴", "🇳🇵", "🇳🇷", "🇳🇺", "🇳🇿", "🇴🇲", "🇵🇦", "🇵🇪", "🇵🇫", "🇵🇬", "🇵🇭", "🇵🇰", "🇵🇱", "🇵🇲", "🇵🇳", "🇵🇷", "🇵🇸", "🇵🇹", "🇵🇼", "🇵🇾", "🇶🇦", "🇷🇪", "🇷🇴", "🇷🇸", "🇷🇺", "🇷🇼", "🇸🇦", "🇸🇧", "🇸🇨", "🇸🇩", "🇸🇪", "🇸🇬", "🇸🇭", "🇸🇮", "🇸🇯", "🇸🇰", "🇸🇱", "🇸🇲", "🇸🇳", "🇸🇴", "🇸🇷", "🇸🇸", "🇸🇹", "🇸🇻", "🇸🇽", "🇸🇾", "🇸🇿", "🇹🇦", "🇹🇨", "🇹🇩", "🇹🇫", "🇹🇬", "🇹🇭", "🇹🇯", "🇹🇰", "🇹🇱", "🇹🇲", "🇹🇳", "🇹🇴", "🇹🇷", "🇹🇹", "🇹🇻", "🇹🇼", "🇹🇿", "🇺🇦", "🇺🇬", "🇺🇲", "🇺🇳", "🇺🇸", "🇺🇾", "🇺🇿", "🇻🇦", "🇻🇨", "🇻🇪", "🇻🇬", "🇻🇮", "🇻🇳", "🇻🇺", "🇼🇫", "🇼🇸", "🇽🇰", "🇾🇪", "🇾🇹", "🇿🇦", "🇿🇲", "🇿🇼"]
        }
    }
}

struct CategoryButton: View {
    let category: EmojiPickerView.EmojiCategory
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: category.systemImage)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(isSelected ? .primary : .secondary)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? Color.primary.opacity(0.1) : Color.clear)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - GlobalHotkeyDelegate

extension OverlayView: GlobalHotkeyDelegate {
    func hotkeyTriggered() {
        // This would be called when the global hotkey is pressed
        // The overlay would be shown by the main app
    }
}

// MARK: - Preview

#Preview {
    OverlayView(onDismiss: {})
        .frame(width: 400, height: 600)
}
