import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 24,
    this.onTap,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final corner = BorderRadius.circular(radius);

    return ClipRRect(
      borderRadius: corner,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: corner,
            border: Border.all(
              color: tint == null
                  ? glassEdge
                  : tint!.withValues(alpha: 0.28),
              width: 1.5,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: tint == null
                  ? [
                      Colors.white.withValues(alpha: 0.78),
                      Colors.white.withValues(alpha: 0.52),
                    ]
                  : [
                      tint!.withValues(alpha: 0.34),
                      tint!.withValues(alpha: 0.14),
                    ],
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: corner,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = coral,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;
  final bool expand;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base = enabled ? widget.color : slate.withValues(alpha: 0.35);
    final lip = HSLColor.fromColor(base)
        .withLightness(
          (HSLColor.fromColor(base).lightness - 0.16).clamp(0.0, 1.0),
        )
        .toColor();

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onPressed,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(top: _down ? 4 : 0, bottom: _down ? 0 : 4),
        child: Container(
          width: widget.expand ? double.infinity : null,
          height: 54,
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(18),
            boxShadow: _down
                ? null
                : [BoxShadow(color: lip, offset: const Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, color: Colors.white, size: 22),
                const SizedBox(width: 10),
              ],
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.expand ? 0 : 22,
                ),
                child: Text(
                  widget.label,
                  style: const TextStyle(
                    fontFamily: uiFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
