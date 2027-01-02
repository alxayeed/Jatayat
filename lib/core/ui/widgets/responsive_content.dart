import 'package:flutter/material.dart';

/// Breakpoint where Jatayat transitions from mobile bottom-nav layout to a
/// persistent desktop/web sidebar shell.
const double kDesktopBreakpoint = 840.0;

/// Centers content on wide desktop/web screens while keeping mobile layout
/// edge-to-edge with zero behavioral change.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? desktopPadding;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.desktopPadding,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= maxWidth) return child;
        Widget content = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        );
        if (desktopPadding != null) {
          content = Padding(padding: desktopPadding!, child: content);
        }
        return Align(
          alignment: Alignment.topCenter,
          child: content,
        );
      },
    );
  }
}
