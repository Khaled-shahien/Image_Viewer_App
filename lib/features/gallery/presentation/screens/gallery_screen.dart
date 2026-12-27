import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/photo.dart';
import '../gallery.dart';
import '../widgets/gallery_tile.dart';
import '../widgets/photo_image.dart';
import 'viewer_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key, this.gallery});

  final Gallery? gallery;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  late final Gallery _gallery = widget.gallery ?? Gallery();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Copies of many photos can take longer than the start of the app.
    _lifecycle = AppLifecycleListener(onResume: _addLost);
    unawaited(_gallery.load());
    _addLost();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (widget.gallery == null) _gallery.dispose();
    super.dispose();
  }

  void _addLost() {
    if (Gallery.canAdd) unawaited(_report(_gallery.addLost()));
  }

  /// Waits for photos to be added and says so when some could not be.
  Future<void> _report(Future<int> adding) async {
    String? message;
    try {
      final failed = await adding;
      if (failed == 1) message = 'One photo could not be added.';
      if (failed > 1) message = '$failed photos could not be added.';
    } on Exception {
      message = 'The photos could not be added. Please try again.';
    }
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _add() => unawaited(_report(_gallery.add()));

  void _view(int index, {bool slideshow = false}) {
    unawaited(
      Navigator.of(context).push(
        ViewerScreen.route(
          context,
          gallery: _gallery,
          index: index,
          slideshow: slideshow,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _gallery,
    builder: (context, _) {
      final own = _gallery.own;
      return Scaffold(
        floatingActionButton: own.isEmpty
            ? null
            : FloatingActionButton.extended(
                onPressed: _gallery.adding ? null : _add,
                icon: _gallery.adding
                    ? const _Working()
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(_gallery.adding ? 'Adding…' : 'Add photos'),
              ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                title: const Text('Gallery'),
                actions: [
                  IconButton(
                    tooltip: 'Start slideshow',
                    onPressed: () => _view(0, slideshow: true),
                    icon: const Icon(Icons.slideshow_rounded),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              if (_gallery.loadFailed)
                SliverToBoxAdapter(
                  child: _Notice(
                    icon: Icons.error_outline,
                    text:
                        'Your photos could not be opened. They are still on '
                        'this phone.',
                    button: 'Try again',
                    onPressed: () => unawaited(_gallery.load()),
                  ),
                )
              else if (own.isEmpty && Gallery.canAdd)
                SliverToBoxAdapter(
                  child: _Notice(
                    icon: Icons.photo_library_outlined,
                    text:
                        'See your own photos here. The app keeps a copy of '
                        'the ones you choose, and nothing leaves this device.',
                    button: _gallery.adding ? 'Adding…' : 'Add photos',
                    onPressed: _gallery.adding ? null : _add,
                  ),
                ),
              if (own.isNotEmpty) ...[
                _title(context, 'Your photos'),
                _grid(own, first: 0),
              ],
              _title(context, 'Samples'),
              _grid(samplePhotos, first: own.length),
              SliverPadding(
                // The last row can be scrolled clear of the button.
                padding: EdgeInsets.only(
                  bottom:
                      MediaQuery.paddingOf(context).bottom +
                      (own.isEmpty ? 16 : 96),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _title(BuildContext context, String text) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    sliver: SliverToBoxAdapter(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ),
    ),
  );

  Widget _grid(List<Photo> photos, {required int first}) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        // Three columns on most phones, more on wider screens.
        maxCrossAxisExtent: 160,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: photos.length,
      itemBuilder: (context, i) => GalleryTile(
        key: ValueKey(photos[i].id),
        photo: photos[i],
        label: 'Photo ${first + i + 1}, ${describePhoto(context, photos[i])}',
        onTap: () => _view(first + i),
      ),
    ),
  );
}

class _Working extends StatelessWidget {
  const _Working();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  );
}

/// A message with one thing to do about it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.button,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final String button;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 32, color: colors.onSecondaryContainer),
              const SizedBox(height: 12),
              Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onPressed, child: Text(button)),
            ],
          ),
        ),
      ),
    );
  }
}
