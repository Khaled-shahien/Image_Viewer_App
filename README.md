# Image Viewer App

Image Viewer App is a focused Flutter gallery for browsing bundled images and
opening them in a full-screen, swipeable viewer. It demonstrates responsive
layout, navigation, empty-image handling, and widget-level regression coverage.

## Interface

<p align="center">
  <img src="screenshot/Screenshot_1.png" width="30%" alt="Image Viewer gallery">
  <img src="screenshot/Screenshot_3.png" width="30%" alt="Image Viewer full-screen image">
  <img src="screenshot/Screenshot_6.png" width="30%" alt="Image Viewer navigation">
</p>

## What it demonstrates

- Responsive gallery tiles for local image assets
- Full-screen viewing with swipe navigation and position indicators
- Graceful fallback UI when an image cannot be loaded
- Shared theme and image-path constants
- Focused widget and regression tests

```text
lib/
├── core/
│   ├── constants/
│   └── theme/
├── features/gallery/presentation/
│   ├── screens/
│   └── widgets/
└── main.dart
```

## Run locally

```bash
git clone https://github.com/Khaled-shahien/Image_Viewer_App.git
cd Image_Viewer_App
flutter pub get
flutter run
```

No API keys, environment file, or remote service is required.

## Quality checks

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```

The current suite contains two passing tests. GitHub Actions runs formatting,
analysis, tests, and a debug Android build on pull requests to `main`.

## Scope

This is a deliberately small local-asset project rather than a cloud gallery.
It does not request device-photo permissions, sync images, or provide a
published APK.

## License

Licensed under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
