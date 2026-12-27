import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/photo.dart';
import '../gallery.dart';
import '../widgets/photo_image.dart';
import '../widgets/thumbnail_strip.dart';
import '../widgets/zoomable_photo.dart';

/// One photo on the whole screen. A tap hides everything around it, and
/// pulling the photo up or down goes back to the gallery.
class ViewerScreen extends StatefulWidget {
  const ViewerScreen({
    super.key,
    required this.gallery,
    required this.index,
    this.slideshow = false,
  });

  final Gallery gallery;

  /// The photo to begin with.
  final int index;

  /// Starts with the slideshow running.
  final bool slideshow;

  static const slideTime = Duration(seconds: 4);

  static Route<void> route(
    BuildContext context, {
    required Gallery gallery,
    required int index,
    bool slideshow = false,
  }) => PageRouteBuilder<void>(
    // The gallery shows through while the photo is pulled away.
    opaque: false,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260),
    reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) =>
        ViewerScreen(gallery: gallery, index: index, slideshow: slideshow),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen>
    with SingleTickerProviderStateMixin {
  late var _pages = PageController(initialPage: widget.index);
  late final _pull = AnimationController.unbounded(vsync: this);
  late final AppLifecycleListener _lifecycle;
  late int _index = widget.index;
  late Photo _photo;
  Timer? _slides;
  bool _isZoomed = false;
  bool _bare = false;
  bool _isRemoving = false;

  List<Photo> get _photos => widget.gallery.photos;
  bool get _playing => _slides != null;

  /// On a phone held sideways the photo needs all the height there is.
  bool get _hasThumbnails => MediaQuery.sizeOf(context).height >= 480;

  @override
  void initState() {
    super.initState();
    _photo = _photos[_index];
    _lifecycle = AppLifecycleListener(onHide: _stop);
    widget.gallery.addListener(_onGalleryChanged);
    if (widget.slideshow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _play();
      });
    }
  }

  @override
  void dispose() {
    _slides?.cancel();
    widget.gallery.removeListener(_onGalleryChanged);
    _lifecycle.dispose();
    _pull.dispose();
    _pages.dispose();
    unawaited(_keepScreenOn(false));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  void _setBare(bool bare) {
    // A screen reader needs the buttons to stay.
    if (bare && MediaQuery.accessibleNavigationOf(context)) return;
    if (_bare == bare) return;
    setState(() => _bare = bare);
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        bare ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  static Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } on Exception {
      // The slideshow works without it, until the phone goes to sleep.
      return;
    }
  }

  void _play() {
    setState(_startTimer);
    _setBare(true);
    unawaited(_keepScreenOn(true));
  }

  void _startTimer() {
    _slides?.cancel();
    _slides = Timer.periodic(ViewerScreen.slideTime, (_) {
      if (_index == _photos.length - 1) {
        _pages.jumpToPage(0);
      } else {
        _goTo(_index + 1);
      }
    });
  }

  void _stop() {
    if (!_playing) return;
    setState(() {
      _slides?.cancel();
      _slides = null;
    });
    unawaited(_keepScreenOn(false));
  }

  void _onTap() {
    if (_playing) {
      _stop();
      _setBare(false);
    } else {
      _setBare(!_bare);
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= _photos.length) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      unawaited(
        _pages.animateToPage(
          index,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  /// Photos came or went around the one on screen.
  void _onGalleryChanged() {
    final place = _photos.indexWhere((photo) => photo.id == _photo.id);
    if (place != _index) {
      _open(place >= 0 ? place : math.min(_index, _photos.length - 1));
    }
  }

  /// Shows the photo at [index] with nothing left over from the one before.
  void _open(int index) {
    final before = _pages;
    WidgetsBinding.instance.addPostFrameCallback((_) => before.dispose());
    setState(() {
      _pages = PageController(initialPage: index);
      _index = index;
      _photo = _photos[index];
      _isZoomed = false;
    });
  }

  void _onPageChanged(int index) {
    setState(() {
      _index = index;
      _photo = _photos[index];
      _isZoomed = false;
      // Every photo gets its full time, also after a swipe.
      if (_playing) _startTimer();
    });
  }

  void _onZoomChanged(bool isZoomed) {
    setState(() => _isZoomed = isZoomed);
    if (isZoomed) _stop();
  }

  void _onPullEnd(double? speed) {
    if (speed != null && (_pull.value.abs() > 120 || speed.abs() > 900)) {
      Navigator.of(context).pop();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pull.value = 0;
    } else {
      unawaited(
        _pull.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Future<void> _remove(OwnPhoto photo) async {
    if (_isRemoving) return;
    _isRemoving = true;
    final gallery = widget.gallery;
    final messenger = ScaffoldMessenger.of(context);
    final aboveBar = _hasThumbnails ? 124.0 : 60.0;
    final hasScreenReader = MediaQuery.accessibleNavigationOf(context);
    final int removal;
    try {
      removal = await gallery.remove(photo);
    } on FileSystemException {
      messenger.showSnackBar(
        const SnackBar(content: Text('The photo could not be removed.')),
      );
      return;
    } finally {
      _isRemoving = false;
    }

    // One message for all photos that can still be put back.
    final count = gallery.removed;
    final reason = await (messenger..clearSnackBars())
        .showSnackBar(
          SnackBar(
            content: Text(
              count == 1
                  ? 'Photo removed from the app'
                  : '$count photos removed from the app',
            ),
            duration: const Duration(seconds: 6),
            persist: hasScreenReader,
            behavior: SnackBarBehavior.floating,
            // Above the bar, whose buttons stay in reach.
            margin: EdgeInsets.fromLTRB(16, 0, 16, aboveBar),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => unawaited(_putBack(photo, messenger)),
            ),
          ),
        )
        .closed;
    if (reason != SnackBarClosedReason.action) {
      await gallery.forgetRemoved(removal: removal);
    }
  }

  /// Also called from the gallery, when the viewer was closed in the meantime.
  Future<void> _putBack(
    OwnPhoto photo,
    ScaffoldMessengerState messenger,
  ) async {
    final failed = await widget.gallery.putBackRemoved();
    if (failed > 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Not every photo could be put back.')),
      );
    }
    if (!mounted) return;
    final place = _photos.indexWhere((other) => other.id == photo.id);
    if (place >= 0) _open(place);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppTheme.viewer(),
    child: AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _goTo(_index + 1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _goTo(_index - 1),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(context).maybePop(),
        },
        child: Focus(
          autofocus: true,
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.gallery, _pull]),
            builder: (context, _) => _page(context),
          ),
        ),
      ),
    ),
  );

  Widget _page(BuildContext context) {
    final photos = _photos;
    final pulled = _pull.value;
    final index = _index.clamp(0, photos.length - 1);

    return Scaffold(
      backgroundColor: Colors.black.withValues(
        alpha: 1 - (pulled.abs() / 500).clamp(0, 0.8),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(0, pulled),
              child: PageView.builder(
                key: ObjectKey(_pages),
                controller: _pages,
                physics: _isZoomed
                    ? const NeverScrollableScrollPhysics()
                    : null,
                itemCount: photos.length,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, i) => ZoomablePhoto(
                  key: ValueKey(photos[i].id),
                  photo: photos[i],
                  label:
                      'Photo ${i + 1} of ${photos.length}, '
                      '${describePhoto(context, photos[i])}',
                  onTap: _onTap,
                  onZoomChanged: (isZoomed) {
                    if (i == _index) _onZoomChanged(isZoomed);
                  },
                  onPull: (distance) => _pull.value += distance,
                  onPullEnd: _onPullEnd,
                ),
              ),
            ),
          ),
          _Bar(
            alignment: Alignment.topCenter,
            hidden: _bare || pulled != 0,
            child: _topBar(context, photos[index]),
          ),
          _Bar(
            alignment: Alignment.bottomCenter,
            hidden: _bare || pulled != 0,
            child: _bottomBar(context, photos, index),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, Photo photo) => Row(
    children: [
      const BackButton(),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ExcludeSemantics(
            // The photo itself is described with the same words.
            child: Text(
              describePhoto(context, photo),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      ),
      if (photo is OwnPhoto)
        IconButton(
          tooltip: 'Remove from the app',
          onPressed: () => unawaited(_remove(photo)),
          icon: const Icon(Icons.delete_outline),
        ),
      IconButton(
        tooltip: _playing ? 'Stop slideshow' : 'Start slideshow',
        onPressed: _playing ? _stop : _play,
        icon: Icon(_playing ? Icons.pause : Icons.slideshow_rounded),
      ),
    ],
  );

  Widget _bottomBar(BuildContext context, List<Photo> photos, int index) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous photo',
              onPressed: index == 0 ? null : () => _goTo(index - 1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            ExcludeSemantics(
              child: Text(
                '${index + 1} of ${photos.length}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            IconButton(
              tooltip: 'Next photo',
              onPressed: index == photos.length - 1
                  ? null
                  : () => _goTo(index + 1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        if (_hasThumbnails)
          ThumbnailStrip(photos: photos, index: index, onSelected: _goTo),
      ],
    );
  }
}

/// A dark bar over the edge of the photo, dark enough for white text on any
/// picture. While hidden nothing in it can be reached.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.alignment,
    required this.hidden,
    required this.child,
  });

  final Alignment alignment;
  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: ExcludeFocus(
      excluding: hidden,
      child: IgnorePointer(
        ignoring: hidden,
        child: AnimatedOpacity(
          opacity: hidden ? 0 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          child: Material(
            color: Colors.black.withValues(alpha: 0.62),
            child: SafeArea(
              top: alignment == Alignment.topCenter,
              bottom: alignment == Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
