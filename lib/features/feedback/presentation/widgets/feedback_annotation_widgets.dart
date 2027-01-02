import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

/// Fixed-size icon button shared by the live map drawing toolbar and the
/// in-place live screen annotation overlay.
class FeedbackToolbarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback? onPressed;

  const FeedbackToolbarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.active = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final button = Material(
      color: active
          ? theme.colorScheme.primary
          : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: active
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 20,
            color: active
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
    // GlobalFeedbackHost sits above Navigator's Overlay, so only wrap in
    // Tooltip when an Overlay ancestor is present.
    if (Overlay.maybeOf(context) == null) {
      return Semantics(
        container: true,
        button: true,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: button,
      );
    }
    return Tooltip(
      message: tooltip,
      child: button,
    );
  }
}

/// Renders high-contrast white-cased orange strokes over maps or live screens.
class FeedbackStrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;

  FeedbackStrokePainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    final casing = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final core = Paint()
      ..color = Colors.deepOrange.shade700
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, casing);
      canvas.drawPath(path, core);
    }
  }

  @override
  bool shouldRepaint(covariant FeedbackStrokePainter oldDelegate) => true;
}

/// Bakes freehand logical-pixel strokes onto a decoded raster image snapshot.
void drawFeedbackStrokesOnImage(
  img.Image canvas,
  List<List<Offset>> strokes,
  double scaleX,
  double scaleY,
) {
  final strokeColor = img.ColorRgba8(230, 81, 0, 245);
  final outlineColor = img.ColorRgba8(255, 255, 255, 230);
  for (final stroke in strokes) {
    for (var i = 1; i < stroke.length; i++) {
      final x1 = (stroke[i - 1].dx * scaleX).round();
      final y1 = (stroke[i - 1].dy * scaleY).round();
      final x2 = (stroke[i].dx * scaleX).round();
      final y2 = (stroke[i].dy * scaleY).round();
      img.drawLine(
        canvas,
        x1: x1,
        y1: y1,
        x2: x2,
        y2: y2,
        color: outlineColor,
        thickness: 11,
      );
      img.drawLine(
        canvas,
        x1: x1,
        y1: y1,
        x2: x2,
        y2: y2,
        color: strokeColor,
        thickness: 6,
      );
    }
  }
}
