import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'deck_motion.dart';

/// One card of the deck: its face and its physical edge, both drawn at [pose].
///
/// The edge is a sibling of the face, not a parent: the face has its own repaint layer,
/// so its content is recorded once and only its transform changes per frame.
///
/// Every layer has the same widget shape, so a card keeps its element (and its State)
/// as it moves through the deck.
class CardLayer extends StatelessWidget {
  const CardLayer({
    required Key super.key,
    required this.pose,
    required this.perspective,
    required this.thickness,
    required this.edgeColor,
    required this.borderRadius,
    required this.shading,
    required this.shadow,
    required this.isTop,
    required this.isHidden,
    required this.child,
  });

  final CardPose pose;
  final double perspective;
  final double thickness;
  final Color edgeColor;
  final BorderRadius borderRadius;

  /// Strength of the light on a tilted card, 0–1.
  final double shading;

  /// How much (0–1) another card shades this one.
  final double shadow;

  /// Only the top card can be read, focused or tapped.
  final bool isTop;

  /// Kept alive and laid out, but not painted.
  final bool isHidden;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The card pivots around the middle of its thickness, but its face stays at z = 0
    // while it is flat so that a resting card is drawn at exactly its own size.
    final Matrix4 body = Matrix4.translationValues(0.0, pose.dy, 0.0)
      ..multiply(Matrix4.identity()..setEntry(3, 2, perspective))
      ..translateByDouble(0.0, 0.0, thickness / 2 * math.cos(pose.tilt), 1.0)
      ..rotateX(pose.tilt)
      ..scaleByDouble(pose.scale, pose.scale, 1.0, 1.0);
    final Matrix4 face = body.clone()..translateByDouble(0.0, 0.0, -thickness / 2, 1.0);

    // Lit from above: the face catches light as it tips up, and falls into shade as its
    // other side comes over.
    final double facing = math.sin(pose.tilt);
    final Color shade = facing < 0.0
        ? const Color(0xFFFFFFFF).withValues(alpha: -facing * shading * 0.3)
        : const Color(0xFF000000).withValues(alpha: math.min(1.0, math.max(facing, shadow) * shading));

    return Offstage(
      offstage: isHidden,
      child: IgnorePointer(
        ignoring: !isTop,
        child: ExcludeFocus(
          excluding: !isTop,
          child: ExcludeSemantics(
            excluding: !isTop,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Transform(
                  alignment: Alignment.center,
                  transform: face,
                  child: _Shade(color: shade, child: child),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: CardEdgePainter(
                        transform: body,
                        thickness: pose.tilt == 0.0 ? 0.0 : thickness,
                        color: edgeColor,
                        borderRadius: borderRadius,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the side wall of a card [thickness] deep: the outline of the card, swept from
/// its front face to its back face and projected through [transform].
///
/// Only the part of the wall that faces the viewer is drawn. It never overlaps the
/// face, so translucent cards do not show it through.
class CardEdgePainter extends CustomPainter {
  const CardEdgePainter({
    required this.transform,
    required this.thickness,
    required this.color,
    required this.borderRadius,
  });

  /// Maps card space (origin at the card's center) to the screen.
  final Matrix4 transform;
  final double thickness;
  final Color color;
  final BorderRadius borderRadius;

  static const int _segmentsPerCorner = 6;

  @override
  void paint(Canvas canvas, Size size) {
    if (thickness <= 0.0 || size.isEmpty) return;
    final Path? wall = visibleWall(size);
    if (wall != null) canvas.drawPath(wall, Paint()..color = color);
  }

  /// The visible part of the side wall, or null when there is none: the card is seen
  /// face-on, or it is so tall that its near edge swings past the camera.
  Path? visibleWall(Size size) {
    final List<Offset> outline = _outline(size);
    final int n = outline.length;
    final Offset center = size.center(Offset.zero);
    final List<Offset> near = <Offset>[];
    final List<Offset> far = <Offset>[];
    for (final Offset p in outline) {
      final Offset? a = _project(p, -thickness / 2);
      final Offset? b = _project(p, thickness / 2);
      if (a == null || b == null) return null;
      near.add(a + center);
      far.add(b + center);
    }

    // The outline runs clockwise, so a wall segment faces the viewer when the quad
    // near next → near → far → far next is clockwise on screen too.
    bool faces(int i) {
      final int j = (i + 1) % n;
      return _cross(far[i] - near[j], far[j] - near[i]) > 1e-6;
    }

    // The card is convex, so the visible segments are one continuous run.
    int start = -1;
    for (int i = 0; i < n; i++) {
      if (faces(i) && !faces((i + n - 1) % n)) {
        start = i;
        break;
      }
    }
    if (start < 0) return null;
    int count = 0;
    while (count < n && faces((start + count) % n)) {
      count++;
    }

    final Path path = Path()..moveTo(near[start].dx, near[start].dy);
    for (int k = 1; k <= count; k++) {
      final Offset p = near[(start + k) % n];
      path.lineTo(p.dx, p.dy);
    }
    for (int k = count; k >= 0; k--) {
      final Offset p = far[(start + k) % n];
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  static double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

  /// Null for a point at or behind the camera, which has no place on the screen.
  Offset? _project(Offset p, double z) {
    final List<double> m = transform.storage;
    final double w = m[3] * p.dx + m[7] * p.dy + m[11] * z + m[15];
    if (w < 0.1) return null;
    return Offset(
      (m[0] * p.dx + m[4] * p.dy + m[8] * z + m[12]) / w,
      (m[1] * p.dx + m[5] * p.dy + m[9] * z + m[13]) / w,
    );
  }

  /// The card's outline, clockwise from the top left, relative to its center.
  List<Offset> _outline(Size size) {
    final RRect r = borderRadius
        .toRRect(Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height))
        .scaleRadii();
    final List<Offset> points = <Offset>[];
    void corner(Offset center, double rx, double ry, double startAngle) {
      if (rx <= 0.0 || ry <= 0.0) {
        points.add(center);
        return;
      }
      for (int i = 0; i <= _segmentsPerCorner; i++) {
        final double a = startAngle + math.pi / 2 * i / _segmentsPerCorner;
        points.add(center + Offset(rx * math.cos(a), ry * math.sin(a)));
      }
    }

    corner(Offset(r.left + r.tlRadiusX, r.top + r.tlRadiusY), r.tlRadiusX, r.tlRadiusY, math.pi);
    corner(Offset(r.right - r.trRadiusX, r.top + r.trRadiusY), r.trRadiusX, r.trRadiusY, -math.pi / 2);
    corner(Offset(r.right - r.brRadiusX, r.bottom - r.brRadiusY), r.brRadiusX, r.brRadiusY, 0.0);
    corner(Offset(r.left + r.blRadiusX, r.bottom - r.blRadiusY), r.blRadiusX, r.blRadiusY, math.pi / 2);
    return points;
  }

  @override
  bool shouldRepaint(CardEdgePainter old) =>
      thickness != old.thickness ||
      (thickness > 0.0 && (transform != old.transform || color != old.color || borderRadius != old.borderRadius));

  @override
  bool? hitTest(Offset position) => false;
}

/// Tints the pixels its child paints, leaving transparent areas (such as outside a
/// rounded corner) alone. Costs nothing while [color] is transparent.
class _Shade extends SingleChildRenderObjectWidget {
  const _Shade({required this.color, required super.child});

  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderShade(color);

  @override
  void updateRenderObject(BuildContext context, _RenderShade renderObject) => renderObject.color = color;
}

class _RenderShade extends RenderProxyBox {
  _RenderShade(this._color);

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    final bool wasTinting = _isTinting;
    _color = value;
    if (_isTinting != wasTinting) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  bool get _isTinting => _color.a > 0.004;

  @override
  bool get alwaysNeedsCompositing => child != null && _isTinting;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null || !_isTinting) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushColorFilter(
      offset,
      ColorFilter.mode(_color, BlendMode.srcATop),
      super.paint,
      oldLayer: layer as ColorFilterLayer?,
    );
  }
}
