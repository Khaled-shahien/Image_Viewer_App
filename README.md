# Image Viewer App

[![Flutter Quality Checks](https://github.com/Khaled-shahien/Image_Viewer_App/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/Khaled-shahien/Image_Viewer_App/actions/workflows/flutter-ci.yml)

A small photo viewer built with Flutter. It shows the photos you choose from your
phone, on the whole screen, with zoom, a slideshow and nothing in the way. It asks
for no permission and does not use the internet.

## Screenshots

Captured from the release build on an Android emulator (1080 × 1920). The photos are
the samples that come with the app.

| Start | Your photos | Viewer | Only the photo | Dark theme |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-start.png" width="180" alt="Gallery with the samples and a card that offers to add photos"> | <img src="docs/screenshots/02-your-photos.png" width="180" alt="Gallery with own photos above the samples"> | <img src="docs/screenshots/03-viewer.png" width="180" alt="Viewer with the thumbnail strip"> | <img src="docs/screenshots/04-only-the-photo.png" width="180" alt="Viewer after a tap, showing nothing but the photo"> | <img src="docs/screenshots/05-dark-theme.png" width="180" alt="Gallery in the dark theme"> |

## Features

- **Your own photos.** Choose them in the photo picker of the phone. The app sees only
  those, keeps its own copy and shows them again at the next start. Removing a photo
  can be undone, and never touches the original.
- **The whole screen for the photo.** Swipe to the next one, tap to hide everything
  else, pinch or double-tap to zoom, and pull the photo down to go back.
- **Slideshow.** Four seconds for each photo, with the screen kept on. It stops with a
  tap, with a zoom, or when you leave the app.
- Five sample pictures to try it with
- Light and dark themes, more columns on wide screens, and a layout for landscape
- Screen reader labels, arrow keys and Escape, 48 dp targets, text up to twice the
  size, and no animation when the device asks for reduced motion

## Privacy

There is no permission, no network access and no tracking. The copies live in the
private folder of the app and are left out of the cloud backup of Android. They are
deleted with the app.

## Tech stack

- Flutter with the `material_ui` package
- `image_picker` for the photo picker of the system, `path_provider` for the folder of
  the app, `wakelock_plus` to keep the screen on during a slideshow
- `flutter_test`, and GitHub Actions for formatting, analysis, tests and an Android build

## Architecture

```text
lib/
├── core/theme/              colours of the gallery and of the viewer
├── features/gallery/
│   ├── data/                Photo, PhotoLibrary (files), PhotoPicker
│   └── presentation/
│       ├── gallery.dart     the photos on show, a ChangeNotifier
│       ├── screens/         GalleryScreen, ViewerScreen
│       └── widgets/
└── main.dart
```

The folder of the app is the only record of the photos: a photo is there or it is not.
A copy gets its final name when it is complete, and a removed photo is renamed first and
deleted when the chance to undo it is over. What an interruption leaves behind in the
folder is cleared at the next start. Photos are decoded to the size that the screen needs, so a photo of 50
megapixels does not fill the memory.

## Getting started

```bash
git clone https://github.com/Khaled-shahien/Image_Viewer_App.git
cd Image_Viewer_App
flutter pub get
flutter run
```

No API keys, environment file, or remote service is required. In a browser only the
samples are shown.

## Testing

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
```

75 tests cover the photo files, the picker, the viewer, the slideshow, removing with undo,
and every page on five screens from a small phone with double text to a tablet, light and
dark, with contrast, labels and target sizes.

## Project status

Developed and tried on Android. The other platform folders come from the Flutter
template and are not tested. There is no published APK. See
[CONTRIBUTING.md](CONTRIBUTING.md) to propose changes.

## License

Released under the [MIT License](LICENSE).

## Maintainer

Built and maintained by [Khaled Shahien](https://github.com/Khaled-shahien).
