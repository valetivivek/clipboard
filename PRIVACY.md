# Privacy Policy for Clipboard Manager

**Last updated: January 2024**

## Overview

Clipboard Manager is designed with privacy as a core principle. This document explains how we handle your data and what information the app accesses.

## Data Collection

**We do not collect any personal information.**

Clipboard Manager:
- Does not transmit any data over the network
- Does not store data on external servers
- Does not share data with third parties
- Does not use analytics or tracking

## Local Data Storage

All clipboard data is stored locally on your device using Apple's SwiftData framework:

- **Storage Location**: Your device's local storage only
- **Encryption**: Data encrypted at rest using system keychain
- **Access**: Only accessible by the Clipboard Manager app
- **Retention**: Data persists until manually cleared or app is uninstalled

## Permissions and Access

### Required Permissions

1. **Pasteboard Access**
   - **Purpose**: Monitor clipboard changes to build history
   - **Data**: Text, images, files, and URLs you copy
   - **Usage**: Stored locally for quick access via overlay

2. **Accessibility Permission**
   - **Purpose**: Paste content into other applications
   - **Data**: No additional data collection
   - **Usage**: Synthetic keyboard events for pasting

### Optional Permissions

- **File System Access**: Only for handling file URLs (optional)
- **Network Access**: Disabled by design
- **Camera/Microphone**: Not requested
- **Location Services**: Not requested
- **Contacts/Calendar**: Not requested

## Data Types Handled

### Clipboard Content
- **Text**: Plain text, rich text, HTML
- **Images**: Screenshots, photos, graphics
- **Files**: File references and URLs
- **Metadata**: Timestamps, file sizes, content types

### App Information
- **Source App**: Which application copied the content
- **Content Hash**: For deduplication (not reversible)
- **Preview Text**: First 200 characters for display

## Data Security

### Encryption
- All data encrypted at rest using system keychain
- No plaintext storage of sensitive information
- Automatic key rotation with system updates

### Sandboxing
- App runs in App Sandbox with minimal permissions
- No network access capabilities
- Limited file system access
- Process isolation from other applications

### Access Control
- Data only accessible by Clipboard Manager
- No background processes or daemons
- User-controlled data retention

## Data Retention

### Automatic Cleanup
- **History Limit**: 500 items by default (configurable)
- **LRU Eviction**: Oldest items removed when limit reached
- **Pinned Items**: Never automatically deleted
- **Size Limits**: Large items may be excluded

### Manual Cleanup
- **Clear History**: Remove all non-pinned items
- **Delete Individual**: Remove specific items
- **App Uninstall**: All data removed with app

## Third-Party Services

**We do not use any third-party services.**

Clipboard Manager:
- Does not integrate with external APIs
- Does not use analytics services
- Does not use crash reporting services
- Does not use advertising networks

## System Integration

### macOS Integration
- **System Preferences**: For accessibility settings
- **Keychain**: For secure data storage
- **SwiftData**: For local database
- **Accessibility API**: For pasting functionality

### No External Dependencies
- No network requests
- No external libraries
- No cloud services
- No data synchronization

## User Control

### Data Management
- **View History**: Browse all stored clipboard items
- **Delete Items**: Remove individual or all items
- **Pin Items**: Mark items to prevent deletion
- **Clear All**: Remove all clipboard history

### Privacy Settings
- **Ignored Apps**: Exclude specific applications
- **Content Filters**: Filter by content type
- **Accessibility**: Control paste functionality
- **Monitoring**: Pause clipboard monitoring

## Compliance

### Apple Guidelines
- Follows App Store Review Guidelines
- Complies with macOS privacy requirements
- Implements required privacy disclosures
- Uses system-provided privacy controls

### Data Protection
- No personal data collection
- No user tracking
- No data monetization
- No data sharing

## Updates and Changes

### Privacy Policy Updates
- Changes will be posted in this document
- Significant changes will be highlighted
- Continued use implies acceptance
- Previous versions available on request

### App Updates
- Updates may include privacy improvements
- No changes to data collection practices
- User consent required for new permissions
- Backward compatibility maintained

## Contact and Support

### Privacy Questions
- **Email**: privacy@clipboardmanager.app
- **GitHub**: [Privacy Issues](https://github.com/yourusername/clipboard-manager/issues)
- **Response Time**: Within 48 hours

### Data Requests
- **Data Export**: Available through app settings
- **Data Deletion**: Complete removal on app uninstall
- **Access Requests**: Contact support for assistance

## Technical Details

### Data Storage Format
- **Database**: SQLite via SwiftData
- **Encryption**: AES-256 via system keychain
- **Compression**: Automatic for large content
- **Indexing**: Optimized for search performance

### Security Measures
- **Code Signing**: All code cryptographically signed
- **Notarization**: Apple notarization for distribution
- **Sandboxing**: App Sandbox with minimal entitlements
- **Hardened Runtime**: Additional security restrictions

## Transparency Report

### Data Handling Summary
- **Data Collected**: Clipboard content only
- **Data Stored**: Locally on device only
- **Data Transmitted**: None
- **Data Shared**: None
- **Data Retained**: Until manually cleared

### Security Incidents
- **Incidents**: None reported
- **Vulnerabilities**: None known
- **Updates**: Regular security updates
- **Monitoring**: Continuous security review

## Your Rights

### Data Control
- **Access**: View all stored data
- **Correction**: Edit or update data
- **Deletion**: Remove data at any time
- **Portability**: Export data in standard format

### Privacy Controls
- **Consent**: Withdraw consent at any time
- **Opt-out**: Disable data collection
- **Transparency**: Full disclosure of practices
- **Accountability**: Clear responsibility and contact

---

**This privacy policy is effective as of the date listed above and applies to all versions of Clipboard Manager.**

For questions about this privacy policy, please contact us at privacy@clipboardmanager.app.
