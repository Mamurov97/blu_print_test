# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a standard Flutter project (`blu_print_test`) using Flutter SDK 3.12.1+. It's a basic counter app starter template with multi-platform support (iOS, Android, Web, Linux, macOS, Windows).

## Development Commands

### Running the Application
```bash
# Run on default device
flutter run

# Run on specific device
flutter devices  # List available devices
flutter run -d <device-id>

# Run with hot reload (default)
flutter run

# Run in debug mode
flutter run --debug

# Run in release mode
flutter run --release
```

### Testing
```bash
# Run all tests
flutter test

# Run a specific test file
flutter test test/widget_test.dart

# Run tests with coverage
flutter test --coverage
```

### Code Quality
```bash
# Analyze code for issues
flutter analyze

# Format code
flutter format .
flutter format lib/

# Format and check if files need formatting
flutter format --set-exit-if-changed .
```

### Building
```bash
# Build APK for Android
flutter build apk

# Build App Bundle for Android
flutter build appbundle

# Build for iOS
flutter build ios

# Build for web
flutter build web

# Build for macOS
flutter build macos

# Build for Linux
flutter build linux

# Build for Windows
flutter build windows
```

### Dependencies
```bash
# Get dependencies
flutter pub get

# Update dependencies
flutter pub upgrade

# Check for outdated dependencies
flutter pub outdated
```

### Cleanup
```bash
# Clean build artifacts
flutter clean

# Full rebuild (clean + get dependencies)
flutter clean && flutter pub get
```

## Code Architecture

### Project Structure
- **lib/main.dart**: Entry point with `MyApp` (root widget) and `MyHomePage` (stateful counter demo)
- **test/widget_test.dart**: Widget tests for the counter functionality

### Linting
Uses `flutter_lints` package with recommended lints for Flutter apps. Configuration in `analysis_options.yaml` follows standard Flutter linting rules.

### Platform Support
Multi-platform setup with native directories for:
- Android (`android/`)
- iOS (`ios/`)
- Web (`web/`)
- Linux (`linux/`)
- macOS (`macos/`)
- Windows (`windows/`)

## Dependencies
- **cupertino_icons**: iOS-style icons
- **flutter_lints**: Linting rules for code quality

## Notes
- This is a private package (`publish_to: 'none'`)
- SDK constraint: `^3.12.1`
- No custom state management, code generation, or build tools configured
- Standard Material Design app structure
