# Image Viewer App

Image Viewer App is a focused Flutter gallery for browsing bundled images and
opening them in a full-screen, swipeable viewer. It demonstrates responsive
layout, navigation, empty-image handling, and widget-level regression coverage.

## Screenshots

Captured from the running app on Android.

| Gallery | Full-screen viewer | Swipe navigation | Wide image | Zoomed in |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-gallery.png" width="200" alt="Gallery grid of bundled images"> | <img src="docs/screenshots/02-viewer-image-1.png" width="200" alt="Full-screen viewer on image 1 of 5 with the thumbnail strip"> | <img src="docs/screenshots/04-viewer-image-3.png" width="200" alt="Viewer after swiping to image 3 of 5"> | <img src="docs/screenshots/06-viewer-image-5.png" width="200" alt="Viewer fitting a wide image, image 5 of 5"> | <img src="docs/screenshots/07-zoomed.png" width="200" alt="Image 1 enlarged with a double tap"> |

## Features

- Gallery grid with two columns on a phone and more on wider screens
- Full-screen viewing with swipe navigation and position indicators
- Pinch or double-tap to zoom; while zoomed in, dragging moves the image instead
  of changing the page
- Thumbnail strip that keeps the current image in view (hidden on phones in
  landscape to leave room for the image)
- Previous and next buttons that stop at the ends, and labels for screen readers
- Animations are skipped when the device asks for reduced motion
- Graceful fallback UI when an image cannot be loaded
- Shared theme and image-path constants

## Tech stack

- Flutter 3.50 with the `material_ui` package
- `flutter_test` for widget and regression tests
- GitHub Actions for formatting, analysis, tests, and a debug Android build

## Architecture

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

The image list lives in `core/constants/image_paths.dart`. `ViewerScreen` owns the
page and tells the page view to hold still while `ZoomableImage` is zoomed in.

## Getting started

```bash
git clone https://github.com/Khaled-shahien/Image_Viewer_App.git
cd Image_Viewer_App
flutter pub get
flutter run
```

No API keys, environment file, or remote service is required.

## Testing

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```

The suite contains seven widget tests: opening the viewer, navigation limits,
zooming, the thumbnail strip, wide screens and landscape. GitHub Actions runs formatting, analysis,
tests, and a debug Android build on pull requests to `main`.

## Project status

This is a deliberately small local-asset project rather than a cloud gallery.
It does not request device-photo permissions, sync images, or provide a
published APK. See [CONTRIBUTING.md](CONTRIBUTING.md) to propose changes.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
