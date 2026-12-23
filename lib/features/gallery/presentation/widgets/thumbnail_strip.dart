import 'package:material_ui/material_ui.dart';

/// Thumbnails under the viewer; keeps the current one in view.
class ThumbnailStrip extends StatefulWidget {
  const ThumbnailStrip({
    super.key,
    required this.imagePaths,
    required this.index,
    required this.onSelected,
  });

  final List<String> imagePaths;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  State<ThumbnailStrip> createState() => _ThumbnailStripState();
}

class _ThumbnailStripState extends State<ThumbnailStrip> {
  static const double _width = 72;
  static const double _gap = 10;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  @override
  void didUpdateWidget(covariant ThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _showCurrent();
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
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 84,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: widget.imagePaths.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final selected = i == widget.index;
          return Semantics(
            button: true,
            selected: selected,
            label: 'Show image ${i + 1}',
            excludeSemantics: true,
            onTap: () => widget.onSelected(i),
            child: GestureDetector(
              onTap: () => widget.onSelected(i),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                width: _width,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    width: selected ? 3 : 1,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Image.asset(
                  widget.imagePaths[i],
                  fit: BoxFit.cover,
                  cacheWidth:
                      (_width * 2 * MediaQuery.devicePixelRatioOf(context))
                          .round(),
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.image_not_supported_rounded,
                      color: colorScheme.outline,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
