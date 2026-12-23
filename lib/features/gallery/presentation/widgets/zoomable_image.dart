import 'package:material_ui/material_ui.dart';

import 'image_missing_full.dart';

/// An image that zooms with a pinch or a double tap.
class ZoomableImage extends StatefulWidget {
  const ZoomableImage({
    super.key,
    required this.path,
    required this.index,
    required this.onZoomChanged,
  });

  final String path;
  final int index;

  /// Called when the image becomes zoomed in or goes back to its full size.
  final ValueChanged<bool> onZoomChanged;

  @override
  State<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<ZoomableImage> {
  static const _doubleTapScale = 2.5;

  final _transform = TransformationController();
  Offset _tapPosition = Offset.zero;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final isZoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (isZoomed == _isZoomed) return;
    _isZoomed = isZoomed;
    widget.onZoomChanged(isZoomed);
  }

  void _toggleZoom() {
    // Keeps the tapped point under the finger.
    _transform.value = _isZoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tapPosition.dx * (_doubleTapScale - 1),
              -_tapPosition.dy * (_doubleTapScale - 1),
              0,
              1,
            )
            ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _tapPosition = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        child: SizedBox.expand(
          child: Hero(
            tag: 'img_${widget.index}',
            child: Image.asset(
              widget.path,
              fit: BoxFit.contain,
              semanticLabel: 'Image ${widget.index + 1}',
              errorBuilder: (_, _, _) => ImageMissingFull(index: widget.index),
            ),
          ),
        ),
      ),
    );
  }
}
