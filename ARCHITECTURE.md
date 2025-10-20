# Clipboard Manager Architecture

## System Overview

Clipboard Manager is built using Swift 6, SwiftUI 3, and SwiftData for macOS Tahoe. The architecture follows a service-oriented design with clear separation of concerns.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                        Clipboard Manager                        │
├─────────────────────────────────────────────────────────────────┤
│  App Layer                                                      │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │   AppMain.swift │  │  OverlayView    │  │  SettingsView   │  │
│  │                 │  │                 │  │                 │  │
│  │ • App lifecycle │  │ • UI overlay    │  │ • Preferences   │  │
│  │ • Menu bar      │  │ • Search        │  │ • Hotkey config │  │
│  │ • Window mgmt   │  │ • Navigation    │  │ • Privacy       │  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│  Service Layer                                                  │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │ClipboardMonitor │  │  GlobalHotkey   │  │   PasteEngine   │  │
│  │                 │  │                 │  │                 │  │
│  │ • NSPasteboard  │  │ • Event tap     │  │ • Accessibility │  │
│  │ • Deduplication │  │ • Hotkey mgmt  │  │ • Synthetic     │  │
│  │ • Content types │  │ • Timing logic  │  │   paste         │  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│  Data Layer                                                     │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │  ClipItemModel  │  │   SwiftData     │  │   Preferences   │  │
│  │                 │  │                 │  │                 │  │
│  │ • Data model    │  │ • Persistence   │  │ • UserDefaults  │  │
│  │ • Search logic  │  │ • Migration     │  │ • Settings      │  │
│  │ • Fuzzy match   │  │ • Performance   │  │ • Hotkey config │  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│  System Integration                                             │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │  NSPasteboard   │  │ Accessibility    │  │   AppKit        │  │
│  │                 │  │     API          │  │                 │  │
│  │ • Clipboard     │  │ • Synthetic     │  │ • NSStatusItem  │  │
│  │   monitoring    │  │   events         │  │ • NSWindow      │  │
│  │ • Content types │  │ • Permissions    │  │ • NSMenu        │  │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

## Data Flow

### 1. Clipboard Monitoring Flow
```
NSPasteboard Change → ClipboardMonitor → Content Processing → SwiftData → UI Update
```

### 2. Hotkey Trigger Flow
```
System Event → GlobalHotkey → Event Processing → Overlay Display → User Interaction
```

### 3. Paste Operation Flow
```
User Selection → PasteEngine → Accessibility API → Synthetic ⌘V → Target App
```

### 4. Search Flow
```
User Input → Fuzzy Matching → Result Ranking → UI Update → Selection
```

## Component Details

### App Layer

#### AppMain.swift
- **Purpose**: Application entry point and lifecycle management
- **Responsibilities**:
  - Initialize SwiftData model container
  - Setup menu bar integration
  - Manage global hotkeys
  - Handle app lifecycle events

#### OverlayView.swift
- **Purpose**: Main overlay interface with macOS Tahoe design
- **Responsibilities**:
  - Display clipboard history
  - Handle search and filtering
  - Manage user interactions
  - Coordinate with services

#### SettingsView.swift
- **Purpose**: User preferences and configuration
- **Responsibilities**:
  - Hotkey configuration
  - Privacy settings
  - Paste behavior options
  - About information

### Service Layer

#### ClipboardMonitor.swift
- **Purpose**: Monitor system clipboard and manage content
- **Responsibilities**:
  - NSPasteboard change detection
  - Content type processing
  - Deduplication logic
  - History management

#### GlobalHotkey.swift
- **Purpose**: Global hotkey management
- **Responsibilities**:
  - Event tap setup
  - Hotkey detection
  - Timing logic for ⌘V triggers
  - Accessibility permission handling

#### PasteEngine.swift
- **Purpose**: Handle pasting operations
- **Responsibilities**:
  - Accessibility API integration
  - Synthetic paste events
  - Clipboard operations
  - Permission management

### Data Layer

#### ClipItemModel.swift
- **Purpose**: SwiftData model for clipboard items
- **Responsibilities**:
  - Data structure definition
  - Search and matching logic
  - Content type handling
  - Metadata management

#### SwiftData Integration
- **Purpose**: Local data persistence
- **Responsibilities**:
  - Automatic migration
  - Performance optimization
  - Data integrity
  - Query optimization

## Design Patterns

### Service-Oriented Architecture
- Clear separation between UI and business logic
- Services handle specific domains
- Loose coupling between components

### Observer Pattern
- @Published properties for reactive updates
- SwiftUI state management
- Automatic UI updates

### Repository Pattern
- SwiftData as data access layer
- Abstracted data operations
- Consistent data interface

### Command Pattern
- User actions as commands
- Undo/redo capability
- Batch operations

## Performance Considerations

### Memory Management
- Lazy loading of large content
- Automatic cleanup of old items
- Efficient image thumbnail generation
- Memory pressure handling

### Database Optimization
- Indexed queries for search
- Pagination for large datasets
- Background processing
- Connection pooling

### UI Performance
- Lazy loading in lists
- Efficient search algorithms
- Smooth animations
- Responsive interactions

## Security Architecture

### Sandboxing
- App Sandbox with minimal entitlements
- No network access
- Limited file system access
- Process isolation

### Data Protection
- Encryption at rest
- Secure keychain storage
- No external data transmission
- Local-only processing

### Privacy Controls
- User-controlled data retention
- Configurable monitoring
- Ignored applications
- Clear data deletion

## Testing Strategy

### Unit Tests
- Service layer testing
- Data model validation
- Business logic verification
- Edge case handling

### Integration Tests
- End-to-end workflows
- System integration
- Performance testing
- Accessibility testing

### UI Tests
- User interaction flows
- Visual regression testing
- Accessibility compliance
- Cross-platform compatibility

## Deployment Architecture

### Build Process
- Xcode 16 with Swift 6
- Hardened Runtime enabled
- App Sandbox configured
- Code signing and notarization

### Distribution
- App Store distribution
- Direct distribution
- Enterprise deployment
- Developer distribution

### Updates
- Automatic update checking
- Delta updates
- Rollback capability
- Version management

## Future Enhancements

### Planned Features
- Cloud synchronization (optional)
- Advanced search filters
- Custom hotkey combinations
- Plugin architecture

### Technical Improvements
- Performance optimizations
- Memory usage reduction
- Battery life optimization
- Accessibility improvements

### Platform Support
- macOS version compatibility
- Hardware optimization
- Feature detection
- Graceful degradation
