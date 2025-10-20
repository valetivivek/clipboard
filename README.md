# Clipboard Manager for macOS Tahoe

A modern, native clipboard manager for macOS 26 (Tahoe) that provides Windows Clipboard History-like functionality with the latest macOS design language.

## Features

- **Smart Clipboard Monitoring**: Automatically captures text, RTF, HTML, images, files, and URLs
- **Fast Search**: Fuzzy matching and tokenized search across clipboard history
- **Global Hotkeys**: Multiple trigger options (⌥V, double-press ⌘V, hold ⌘V)
- **macOS Tahoe Design**: Vibrant Materials 2, adaptive SF Symbols, dynamic translucency
- **Privacy-Focused**: Sandboxed, no network access, local data only
- **Accessibility Integration**: Synthetic paste using Accessibility API
- **Performance Optimized**: < 120ms overlay opening, < 200ms search for 1k items

## Requirements

- macOS 26 (Tahoe) or later
- Xcode 16 or later
- Swift 6
- Accessibility permission (for paste functionality)

## Installation

### From Source

1. Clone the repository:
```bash
git clone https://github.com/yourusername/clipboard-manager.git
cd clipboard-manager
```

2. Open in Xcode 16:
```bash
open ClipboardManager.xcodeproj
```

3. Build and run:
- Select the ClipboardManager target
- Press ⌘R to build and run

### Build for Distribution

1. Archive the app:
- Product → Archive
- Select "Distribute App"
- Choose "Copy App" or "Export"

2. Notarize (optional):
```bash
xcrun notarytool submit ClipboardManager.app --keychain-profile "notarytool-profile" --wait
```

## Usage

### First Launch

1. Launch Clipboard Manager
2. Grant accessibility permission when prompted
3. The app will start monitoring your clipboard automatically
4. Press ⌥V (or your configured hotkey) to open the overlay

### Global Hotkeys

- **⌥V (Option+V)**: Default hotkey to open clipboard history
- **Double-press ⌘V**: Alternative trigger (configurable timing)
- **Hold ⌘V**: Hold for specified duration to trigger

### Overlay Interface

- **Search**: Type to search your clipboard history
- **Navigation**: ↑/↓ arrow keys to navigate
- **Paste**: ⏎ (Enter) to paste selected item
- **Copy**: ⌘C to copy item back to clipboard
- **Delete**: ⌘⌫ to delete item
- **Pin**: ⌘P to pin/unpin item
- **Plain Text**: ⇧⏎ to paste as plain text

### Quick Actions

- **Pinned Items**: Filter to show only pinned items
- **Images**: Filter to show only image items
- **Files**: Filter to show only file items
- **Clear History**: Remove all non-pinned items

## Architecture

### Core Components

- **ClipItemModel.swift**: SwiftData model for clipboard items
- **ClipboardMonitor.swift**: NSPasteboard monitoring and deduplication
- **GlobalHotkey.swift**: Global hotkey management with multiple trigger types
- **PasteEngine.swift**: Accessibility API integration for pasting
- **OverlayView.swift**: Main overlay interface with macOS Tahoe design
- **SettingsView.swift**: Preferences and configuration

### Data Flow

```
Clipboard Change → ClipboardMonitor → SwiftData → OverlayView → PasteEngine → Accessibility API
```

### Design System

The app uses macOS Tahoe's design language:
- **Vibrant Materials 2**: Translucent panels with proper material effects
- **Adaptive SF Symbols**: System icons that adapt to appearance
- **Dynamic Translucency**: Automatic light/dark/contrast mode support
- **Rounded System Shapes**: Consistent corner radius and layout
- **Spring Animations**: Smooth, responsive interactions

## Configuration

### Hotkey Settings

- **Enable/Disable**: Toggle global hotkey functionality
- **Hotkey Type**: Choose between Option+V, double-press ⌘V, or hold ⌘V
- **Timing**: Configure thresholds for Command+V triggers

### Paste Settings

- **Paste Mode**: Choose between synthetic paste or copy-only
- **Formatting**: Preserve or strip formatting when pasting
- **Batch Delay**: Configure delay between multiple pastes

### Privacy Settings

- **Accessibility Permission**: Required for pasting into other apps
- **Ignored Apps**: Configure apps to exclude from monitoring
- **Data Storage**: All data stored locally, no network access

## Development

### Project Structure

```
ClipboardManager/
├── Models/
│   └── ClipItemModel.swift
├── Services/
│   ├── ClipboardMonitor.swift
│   ├── GlobalHotkey.swift
│   └── PasteEngine.swift
├── Views/
│   ├── OverlayView.swift
│   ├── ResultRowView.swift
│   ├── ImageGridItemView.swift
│   ├── SettingsView.swift
│   └── VisualEffectViewBridge.swift
├── AppMain.swift
├── Info.plist
└── ClipboardManager.entitlements
```

### Building

1. **Debug Build**:
```bash
xcodebuild -project ClipboardManager.xcodeproj -scheme ClipboardManager -configuration Debug
```

2. **Release Build**:
```bash
xcodebuild -project ClipboardManager.xcodeproj -scheme ClipboardManager -configuration Release
```

3. **Test Suite**:
```bash
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager
```

### Code Style

- Swift 6 with strict concurrency
- SwiftUI 3 with AppKit bridges
- SwiftData for persistence
- XCTest for unit testing
- Async/await for asynchronous operations

## Testing

### Unit Tests

Run the test suite:
```bash
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager
```

### Performance Tests

- Overlay opening: < 120ms
- Search performance: < 200ms for 1k items
- Large image handling: 10MB PNG support
- Memory usage: Optimized for long-running operation

### Accessibility Tests

- Test with VoiceOver enabled
- Verify keyboard navigation
- Test with different system appearances
- Validate with reduced motion settings

## Privacy & Security

### Data Handling

- **Local Storage**: All clipboard data stored locally using SwiftData
- **No Network**: App has no network access capabilities
- **Sandboxed**: Runs in App Sandbox with minimal permissions
- **Encrypted**: Data encrypted at rest using system keychain

### Permissions

- **Pasteboard Access**: Required for monitoring clipboard
- **Accessibility**: Required for pasting into other applications
- **File System**: Limited access for file URL handling

### Privacy Policy

Clipboard Manager:
- Does not collect any personal information
- Does not transmit data over the network
- Stores all data locally on your device
- Respects your privacy and data ownership

## Troubleshooting

### Common Issues

1. **Overlay not opening**:
   - Check if global hotkey is enabled
   - Verify accessibility permission is granted
   - Try restarting the app

2. **Pasting not working**:
   - Grant accessibility permission in System Preferences
   - Check if target app supports pasting
   - Try copy-only mode as fallback

3. **Performance issues**:
   - Clear old clipboard history
   - Check for large images in history
   - Restart the app

### Debug Mode

Enable debug logging:
```bash
defaults write com.clipboardmanager.app DebugLogging -bool YES
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

### Development Setup

1. Install Xcode 16
2. Clone the repository
3. Open ClipboardManager.xcodeproj
4. Build and run

## License

MIT License - see LICENSE file for details.

## Support

- GitHub Issues: [Report bugs and request features](https://github.com/yourusername/clipboard-manager/issues)
- Documentation: [Full documentation](https://github.com/yourusername/clipboard-manager/wiki)
- Privacy: [Privacy Policy](PRIVACY.md)

## Acknowledgments

- macOS Tahoe design system
- SwiftUI and SwiftData teams
- Accessibility API documentation
- Open source community
