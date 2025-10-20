# Build Instructions for Clipboard Manager

## Prerequisites

### System Requirements
- **macOS**: 26.0 (Tahoe) or later
- **Xcode**: 16.0 or later
- **Swift**: 6.0 or later
- **SDK**: macOS 26.0 SDK

### Development Tools
- Xcode 16 with Command Line Tools
- Git for version control
- Terminal access for command-line operations

## Quick Start

### 1. Clone Repository
```bash
git clone https://github.com/yourusername/clipboard-manager.git
cd clipboard-manager
```

### 2. Open in Xcode
```bash
open ClipboardManager.xcodeproj
```

### 3. Build and Run
- Select the ClipboardManager scheme
- Press ⌘R to build and run
- Grant accessibility permission when prompted

## Detailed Build Process

### Xcode Build

#### Debug Build
```bash
# Clean build folder
xcodebuild clean -project ClipboardManager.xcodeproj -scheme ClipboardManager

# Build for debug
xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager -configuration Debug

# Run tests
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager
```

#### Release Build
```bash
# Build for release
xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager -configuration Release

# Archive for distribution
xcodebuild archive -project ClipboardManager.xcodeproj -scheme ClipboardManager -configuration Release -archivePath ClipboardManager.xcarchive
```

### Command Line Build

#### Using xcodebuild
```bash
# Set build directory
export BUILD_DIR=build

# Create build directory
mkdir -p $BUILD_DIR

# Build project
xcodebuild -project ClipboardManager.xcodeproj \
  -scheme ClipboardManager \
  -configuration Release \
  -derivedDataPath $BUILD_DIR \
  -archivePath $BUILD_DIR/ClipboardManager.xcarchive \
  archive
```

#### Using Swift Package Manager
```bash
# Build with SPM (if using package dependencies)
swift build -c release

# Test with SPM
swift test
```

## Build Configurations

### Debug Configuration
- **Optimization**: None (-Onone)
- **Debug Info**: Full (dwarf-with-dsym)
- **Assertions**: Enabled
- **Sanitizers**: Address, Thread, Undefined Behavior
- **Symbols**: Full debugging symbols

### Release Configuration
- **Optimization**: Speed (-O)
- **Debug Info**: Minimal
- **Assertions**: Disabled
- **Sanitizers**: Disabled
- **Symbols**: Stripped

### Distribution Configuration
- **Optimization**: Speed (-O)
- **Debug Info**: None
- **Assertions**: Disabled
- **Sanitizers**: Disabled
- **Symbols**: Stripped
- **Hardened Runtime**: Enabled
- **App Sandbox**: Enabled

## Code Signing and Notarization

### Developer ID Certificate
```bash
# List available certificates
security find-identity -v -p codesigning

# Sign the app
codesign --sign "Developer ID Application: Your Name" --force --deep ClipboardManager.app

# Verify signature
codesign --verify --verbose ClipboardManager.app
```

### Notarization Process
```bash
# Create notarization package
ditto -c -k --keepParent ClipboardManager.app ClipboardManager.zip

# Submit for notarization
xcrun notarytool submit ClipboardManager.zip \
  --keychain-profile "notarytool-profile" \
  --wait

# Staple notarization
xcrun stapler staple ClipboardManager.app
```

### App Store Distribution
```bash
# Create App Store package
xcodebuild -exportArchive \
  -archivePath ClipboardManager.xcarchive \
  -exportPath AppStore \
  -exportOptionsPlist ExportOptions.plist
```

## Testing

### Unit Tests
```bash
# Run all tests
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager

# Run specific test target
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager -only-testing:ClipboardManagerTests

# Run performance tests
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager -only-testing:ClipboardManagerTests/ClipboardManagerTests/testClipItemPerformance
```

### UI Tests
```bash
# Run UI tests
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager -destination 'platform=macOS'
```

### Code Coverage
```bash
# Generate coverage report
xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager -enableCodeCoverage YES

# View coverage report
xcrun xccov view --report ClipboardManager.xcresult
```

## Performance Testing

### Build Performance
```bash
# Measure build time
time xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager

# Profile build with instruments
instruments -t "Time Profiler" -D build.trace xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager
```

### Runtime Performance
```bash
# Profile app performance
instruments -t "Allocations" -D runtime.trace ClipboardManager.app

# Memory usage analysis
instruments -t "Leaks" -D memory.trace ClipboardManager.app
```

## Debugging

### Debug Build Setup
1. **Enable Debug Logging**:
   ```bash
   defaults write com.clipboardmanager.app DebugLogging -bool YES
   ```

2. **Enable Verbose Logging**:
   ```bash
   defaults write com.clipboardmanager.app VerboseLogging -bool YES
   ```

3. **Enable Performance Logging**:
   ```bash
   defaults write com.clipboardmanager.app PerformanceLogging -bool YES
   ```

### Debugging Tools
- **Xcode Debugger**: Set breakpoints and inspect variables
- **Instruments**: Profile performance and memory usage
- **Console**: View system logs and app output
- **Activity Monitor**: Monitor system resource usage

### Common Issues

#### Build Errors
- **Swift 6 Compatibility**: Ensure Xcode 16 and Swift 6
- **SDK Version**: Use macOS 26.0 SDK
- **Code Signing**: Verify certificates and provisioning
- **Entitlements**: Check App Sandbox configuration

#### Runtime Issues
- **Accessibility Permission**: Grant in System Preferences
- **App Sandbox**: Verify entitlements configuration
- **Memory Issues**: Check for retain cycles
- **Performance**: Profile with Instruments

## Continuous Integration

### GitHub Actions
```yaml
name: Build and Test
on: [push, pull_request]
jobs:
  build:
    runs-on: macos-latest
    steps:
    - uses: actions/checkout@v4
    - name: Setup Xcode
      uses: maxim-lobanov/setup-xcode@v1
      with:
        xcode-version: '16.0'
    - name: Build
      run: xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager
    - name: Test
      run: xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager
```

### Jenkins Pipeline
```groovy
pipeline {
    agent any
    stages {
        stage('Build') {
            steps {
                sh 'xcodebuild build -project ClipboardManager.xcodeproj -scheme ClipboardManager'
            }
        }
        stage('Test') {
            steps {
                sh 'xcodebuild test -project ClipboardManager.xcodeproj -scheme ClipboardManager'
            }
        }
        stage('Archive') {
            steps {
                sh 'xcodebuild archive -project ClipboardManager.xcodeproj -scheme ClipboardManager'
            }
        }
    }
}
```

## Distribution

### Direct Distribution
```bash
# Create DMG
hdiutil create -volname "Clipboard Manager" -srcfolder ClipboardManager.app -ov -format UDZO ClipboardManager.dmg

# Sign DMG
codesign --sign "Developer ID Application: Your Name" ClipboardManager.dmg
```

### App Store Distribution
1. **Archive in Xcode**: Product → Archive
2. **Upload to App Store Connect**: Distribute App → App Store Connect
3. **Submit for Review**: Complete metadata and submit

### Enterprise Distribution
1. **Create Enterprise Archive**: Use Enterprise certificate
2. **Distribute via MDM**: Deploy through mobile device management
3. **Internal Distribution**: Share via internal channels

## Maintenance

### Regular Tasks
- **Update Dependencies**: Keep Swift and Xcode updated
- **Security Updates**: Apply security patches
- **Performance Monitoring**: Track app performance
- **User Feedback**: Address user-reported issues

### Version Management
- **Semantic Versioning**: Follow semver.org guidelines
- **Changelog**: Maintain detailed change log
- **Release Notes**: Document new features and fixes
- **Migration**: Handle data model changes

## Troubleshooting

### Common Build Issues
1. **Swift Version Mismatch**: Update to Swift 6
2. **SDK Issues**: Use correct macOS SDK
3. **Code Signing**: Verify certificates
4. **Entitlements**: Check sandbox configuration

### Runtime Issues
1. **Permission Denied**: Grant accessibility permission
2. **App Crashes**: Check crash logs in Console
3. **Performance**: Profile with Instruments
4. **Memory**: Check for memory leaks

### Support Resources
- **Apple Developer Documentation**: developer.apple.com
- **Swift Forums**: forums.swift.org
- **Stack Overflow**: stackoverflow.com
- **GitHub Issues**: Report bugs and request features
