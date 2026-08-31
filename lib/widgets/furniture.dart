import 'package:flutter/material.dart';

import '../theme/linguo_theme.dart';

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(label.toUpperCase(), style: LinguoType.eyebrow);
  }
}

class Rule extends StatelessWidget {
  const Rule({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: LinguoColors.rule);
  }
}

class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(LinguoSpace.xl),
      decoration: BoxDecoration(
        color: LinguoColors.page,
        border: Border.all(color: LinguoColors.rule),
        borderRadius: BorderRadius.circular(4),
      ),
      child: child,
    );
  }
}

class PrimaryAction extends StatelessWidget {
  const PrimaryAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LinguoColors.ink,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        splashColor: LinguoColors.page.withValues(alpha: 0.10),
        highlightColor: LinguoColors.page.withValues(alpha: 0.06),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          child: Text(label, style: LinguoType.action),
        ),
      ),
    );
  }
}
