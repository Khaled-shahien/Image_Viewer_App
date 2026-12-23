import 'package:material_ui/material_ui.dart';

import '../widgets/dots_indicator.dart';
import '../widgets/thumbnail_strip.dart';
import '../widgets/zoomable_image.dart';

class ViewerScreen extends StatefulWidget {
  const ViewerScreen({
    super.key,
    required this.imagePaths,
    required this.initialIndex,
  });

  final List<String> imagePaths;
  final int initialIndex;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final PageController _controller;
  late int _index;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int targetIndex) {
    if (targetIndex < 0 || targetIndex >= widget.imagePaths.length) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(targetIndex);
      return;
    }
    _controller.animateToPage(
      targetIndex,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isFirst = _index == 0;
    final isLast = _index == widget.imagePaths.length - 1;
    // On a phone held sideways the image needs all the height there is.
    final showThumbnails = MediaQuery.sizeOf(context).height >= 480;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text('Image ${_index + 1}'),
        actions: [
          IconButton(
            tooltip: 'Previous',
            onPressed: isFirst ? null : () => _goTo(_index - 1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            tooltip: 'Next',
            onPressed: isLast ? null : () => _goTo(_index + 1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                // While zoomed in, dragging moves the image, not the page.
                physics: _isZoomed
                    ? const NeverScrollableScrollPhysics()
                    : null,
                itemCount: widget.imagePaths.length,
                onPageChanged: (value) => setState(() {
                  _index = value;
                  _isZoomed = false;
                }),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Material(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: ZoomableImage(
                      path: widget.imagePaths[i],
                      index: i,
                      onZoomChanged: (isZoomed) {
                        if (i == _index) setState(() => _isZoomed = isZoomed);
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: DotsIndicator(
                        count: widget.imagePaths.length,
                        index: _index,
                      ),
                    ),
                  ),
                  Text(
                    '${_index + 1} / ${widget.imagePaths.length}',
                    semanticsLabel:
                        'Image ${_index + 1} of ${widget.imagePaths.length}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
            if (showThumbnails) ...[
              ThumbnailStrip(
                imagePaths: widget.imagePaths,
                index: _index,
                onSelected: _goTo,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
