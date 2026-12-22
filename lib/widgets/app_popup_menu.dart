import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/compact_theme.dart';
import '../theme/eink_theme.dart';

class AppPopupMenu extends StatefulWidget {
  const AppPopupMenu({
    super.key,
    required this.tooltip,
    required this.heading,
    required this.icon,
    required this.actions,
    this.note,
    this.showLabel = false,
    this.framed = true,
    this.width = 230,
  });

  final String tooltip, heading;
  final IconData icon;
  final List<AppMenuAction> actions;
  final String? note;
  final bool showLabel, framed;
  final double width;

  @override
  State<AppPopupMenu> createState() => _AppPopupMenuState();
}

class _AppPopupMenuState extends State<AppPopupMenu> {
  static const _edge = 12.0;
  final _controller = MenuController();
  LocalHistoryEntry? _history;
  double _shift = 0;

  void _placeWithin(BuildContext trigger, double menuWidth) {
    final box = trigger.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context).width;
    final last = math.max(_edge, screen - _edge - menuWidth);
    final origin = box.localToGlobal(
      Offset.zero,
      ancestor: Overlay.maybeOf(trigger)?.context.findRenderObject(),
    );
    if (Directionality.of(context) == TextDirection.rtl) {
      final start = origin.dx + box.size.width - menuWidth;
      _shift = start - start.clamp(_edge, last);
    } else {
      _shift = origin.dx.clamp(_edge, last) - origin.dx;
    }
  }

  void _opened() {
    final entry = LocalHistoryEntry(
      impliesAppBarDismissal: false,
      onRemove: () {
        _history = null;
        if (_controller.isOpen) _controller.close();
      },
    );
    _history = entry;
    ModalRoute.of(context)?.addLocalHistoryEntry(entry);
  }

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final border = paper ? Colors.black : rule;
    final tint = paper ? Colors.white : const Color(0xFFE7EDE4);
    final width = math.min(
      widget.width,
      MediaQuery.sizeOf(context).width - 2 * _edge,
    );
    return MenuAnchor(
      controller: _controller,
      onOpen: _opened,
      onClose: () => _history?.remove(),
      consumeOutsideTap: true,
      alignmentOffset: Offset(_shift, 8),
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomStart,
        maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        backgroundColor: WidgetStatePropertyAll(
          paper ? Colors.white : glassFill,
        ),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(paper ? 0 : 8),
        shadowColor: WidgetStatePropertyAll(ink.withValues(alpha: .12)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border),
          ),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      menuChildren: [
        Container(
          width: width,
          color: tint,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            widget.heading,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: paperInk(context, teal),
            ),
          ),
        ),
        for (final action in widget.actions) ...[
          Divider(height: 1, color: border),
          action,
        ],
        if (widget.note case final note?) ...[
          Divider(height: 1, color: border),
          SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                note,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: paperInk(context, slate)),
              ),
            ),
          ),
        ],
      ],
      builder: (context, controller, _) {
        void toggle() {
          if (controller.isOpen) return controller.close();
          setState(() => _placeWithin(context, width));
          controller.open();
        }

        if (widget.showLabel) {
          return OutlinedButton.icon(
            onPressed: toggle,
            icon: Icon(widget.icon, size: 18),
            label: Text(widget.tooltip),
          );
        }
        return IconButton(
          tooltip: widget.tooltip,
          onPressed: toggle,
          padding: EdgeInsets.zero,
          icon: Container(
            width: roomy(context, 40.0, 48.0),
            height: roomy(context, 40.0, 48.0),
            decoration: widget.framed
                ? BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  )
                : null,
            child: Icon(widget.icon, color: paperInk(context, coral)),
          ),
        );
      },
    );
  }
}

class AppMenuAction extends StatelessWidget {
  const AppMenuAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.opensScreen = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool opensScreen;

  @override
  Widget build(BuildContext context) => MenuItemButton(
    onPressed: onPressed,
    leadingIcon: Icon(icon, size: 20),
    trailingIcon: opensScreen
        ? const Icon(Icons.arrow_forward_rounded, size: 18)
        : null,
    style: ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 54)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      foregroundColor: WidgetStatePropertyAll(
        onPressed == null
            ? Theme.of(context).disabledColor
            : paperInk(context, ink),
      ),
      iconColor: WidgetStatePropertyAll(
        onPressed == null
            ? Theme.of(context).disabledColor
            : paperInk(context, coral),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: uiFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    child: Text(label),
  );
}
