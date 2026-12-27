import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/photo.dart';
import 'photo_image.dart';

/// Thumbnails under the viewer; keeps the current one in view.
class ThumbnailStrip extends StatefulWidget {
  const ThumbnailStrip({
    super.key,
    required this.photos,
    required this.index,
    required this.onSelected,
  });

  final List<Photo> photos;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  State<ThumbnailStrip> createState() => _ThumbnailStripState();
}

class _ThumbnailStripState extends State<ThumbnailStrip> {
  static const double _width = 56;
  static const double _gap = 6;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  @override
  void didUpdateWidget(covariant ThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.photos.length != widget.photos.length) {
      // After the layout, which knows how long the strip has become.
      WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _showCurrent() {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    final centred =
        widget.index * (_width + _gap) -
        (position.viewportDimension - _width) / 2;
    final target = centred.clamp(0.0, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(target);
    } else {
      unawaited(
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 64,
    child: ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      scrollDirection: Axis.horizontal,
      itemCount: widget.photos.length,
      separatorBuilder: (_, _) => const SizedBox(width: _gap),
      itemBuilder: (context, i) {
        final selected = i == widget.index;
        return Semantics(
          button: true,
          selected: selected,
          label: 'Show photo ${i + 1}',
          child: AnimatedContainer(
            key: ValueKey(widget.photos[i].id),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            width: _width,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(width: 3, color: Colors.white)
                  : null,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PhotoThumbnail(widget.photos[i]),
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: () => widget.onSelected(i)),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
