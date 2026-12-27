import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/photo.dart';
import 'photo_image.dart';

/// A photo that zooms with a pinch or a double tap.
class ZoomablePhoto extends StatefulWidget {
  const ZoomablePhoto({
    super.key,
    required this.photo,
    required this.label,
    required this.onZoomChanged,
    required this.onTap,
    required this.onPull,
    required this.onPullEnd,
  });

  final Photo photo;
  final String label;
  final VoidCallback onTap;

  /// Called when the photo becomes zoomed in or goes back to its full size.
  final ValueChanged<bool> onZoomChanged;

  /// Called with the distance while one finger moves a photo that is not
  /// zoomed in, and with the speed of the finger when it lets go. The speed is
  /// `null` when a second finger comes down instead.
  final ValueChanged<double> onPull;
  final ValueChanged<double?> onPullEnd;

  @override
  State<ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  static const _doubleTapScale = 2.5;

  final _transform = TransformationController();
  late final AnimationController _zoom;
  Animation<Matrix4>? _path;
  Offset _tapPosition = Offset.zero;
  bool _isZoomed = false;
  bool _isPulling = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransformChanged);
    _zoom = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() => _transform.value = _path!.value);
  }

  @override
  void dispose() {
    _zoom.dispose();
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
    final target = _isZoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tapPosition.dx * (_doubleTapScale - 1),
              -_tapPosition.dy * (_doubleTapScale - 1),
              0,
              1,
            )
            ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1));
    if (MediaQuery.disableAnimationsOf(context)) {
      _transform.value = target;
      return;
    }
    _path = Matrix4Tween(
      begin: _transform.value,
      end: target,
    ).animate(CurvedAnimation(parent: _zoom, curve: Curves.easeOutCubic));
    _zoom.forward(from: 0);
  }

  void _onMove(ScaleUpdateDetails details) {
    if (details.pointerCount != 1 || (_isZoomed && !_isPulling)) return;
    _isPulling = true;
    widget.onPull(details.focalPointDelta.dy);
  }

  void _onMoveEnd(ScaleEndDetails details) {
    if (!_isPulling) return;
    _isPulling = false;
    widget.onPullEnd(
      details.pointerCount == 0 ? details.velocity.pixelsPerSecond.dy : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sharp when zoomed in, without decoding all of a 50 megapixel photo.
    final screen =
        MediaQuery.sizeOf(context).longestSide *
        MediaQuery.devicePixelRatioOf(context);
    final side = math.min(screen * 1.5, 4096).round();

    return Semantics(
      image: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onDoubleTapDown: (details) => _tapPosition = details.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: 6,
          // A pinch takes over from the double tap.
          onInteractionStart: (_) => _zoom.stop(),
          onInteractionUpdate: _onMove,
          onInteractionEnd: _onMoveEnd,
          child: SizedBox.expand(
            child: Hero(
              tag: widget.photo.id,
              child: Image(
                image: widget.photo.fitted(side),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                frameBuilder: (_, child, frame, _) => frame != null
                    ? child
                    // The small copy is there at once.
                    : PhotoThumbnail(widget.photo, fit: BoxFit.contain),
                errorBuilder: (_, _, _) => const _CannotBeShown(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CannotBeShown extends StatelessWidget {
  const _CannotBeShown();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            size: 64,
            color: Colors.white70,
          ),
          const SizedBox(height: 12),
          Text(
            'This picture cannot be shown.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    ),
  );
}
