# The Witness Flutter - Claude Development Guide

## Project Overview
A Flutter application inspired by The Witness puzzle game. This is a cross-platform mobile/web/desktop app built with Flutter.

## Development Environment
- **Flutter Version**: 3.35.0-0.1.pre (beta channel)
- **Dart SDK**: ^3.8.1
- **Platforms**: Android, iOS, Web, Windows, macOS, Linux
- **IDE**: VS Code, Android Studio, or IntelliJ IDEA

## Project Structure
```
lib/
├── main.dart              # App entry point
test/
├── widget_test.dart       # Widget tests
android/                   # Android-specific code
ios/                      # iOS-specific code  
web/                      # Web-specific code
windows/                  # Windows-specific code
macos/                    # macOS-specific code
linux/                   # Linux-specific code
```

## Common Commands
- **Run app**: `flutter run`
- **Run tests**: `flutter test`
- **Build for release**: `flutter build <platform>`
- **Install dependencies**: `flutter pub get`
- **Check dependencies**: `flutter pub outdated`
- **Analyze code**: `flutter analyze`
- **Format code**: `dart format .`

## Dependencies
- `cupertino_icons: ^1.0.8` - iOS-style icons
- `flutter_lints: ^5.0.0` - Recommended linting rules

## Development Notes
- Project uses Material Design by default
- Hot reload is available for fast development
- All platforms are supported and configured
- Android SDK licenses may need to be accepted: `flutter doctor --android-licenses`

## Testing
- Widget tests are located in `test/widget_test.dart`
- Run all tests with `flutter test`
- Integration tests can be added in `integration_test/` directory

## Build & Deploy
- Debug builds: `flutter run`
- Release builds: `flutter build <platform>`
- Web deployment: `flutter build web`
- Mobile app stores: Follow platform-specific deployment guides

## Code Style
- Follow Dart/Flutter conventions
- Use `dart format` for consistent formatting
- Enable linting with `flutter_lints` package
- Use meaningful widget and variable names