import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/paper_surface.dart';

class CatalogSearch extends StatelessWidget {
  const CatalogSearch({
    super.key,
    required this.label,
    required this.hint,
    required this.resultCount,
    required this.onQueryChanged,
    this.controller,
    this.filters,
    this.headerAction,
    this.searchAction,
    this.resultLabel,
  });
  final String label, hint;
  final int resultCount;
  final ValueChanged<String> onQueryChanged;
  final TextEditingController? controller;
  final Widget? filters, headerAction, searchAction;
  final String? resultLabel;
  Widget _searchField(bool paper) {
    final field = controller;
    final clear = field != null && field.text.isNotEmpty
        ? IconButton(
            tooltip: 'Clear search',
            icon: const Icon(Icons.close),
            onPressed: () {
              field.clear();
              onQueryChanged('');
            },
          )
        : null;
    return TextField(
      controller: field,
      onChanged: onQueryChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search),
        isDense: paper,
        suffixIcon: clear,
      ),
    );
  }

  Widget _header(BuildContext context, bool wide) => Row(
    children: [
      Text(
        label,
        style: TextStyle(
          fontFamily: 'IBMPlexMono',
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
          color: paperInk(context, coral),
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Align(
          alignment: headerAction == null
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Text(
            resultLabel ?? '$resultCount shown',
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 10,
              color: paperInk(context, slate),
            ),
          ),
        ),
      ),
      if (!wide && headerAction != null)
        Flexible(
          flex: 2,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: headerAction,
          ),
        ),
    ],
  );

  Widget _controls(bool paper, bool wide) {
    final search = _searchField(paper);
    final action = searchAction;
    final extra = filters;
    if (action != null) {
      return Row(
        spacing: 8,
        children: [
          Expanded(child: search),
          if (wide) ?headerAction,
          action,
        ],
      );
    }
    if (extra == null) return search;
    if (wide) {
      return Row(
        children: [
          Expanded(child: search),
          const SizedBox(width: 16),
          extra,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        search,
        SizedBox(height: paper ? 7 : 10),
        extra,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    return PaperMaterial(
      color: paper ? Colors.white : glassFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(paper ? 12 : 18),
        side: BorderSide(color: paper ? Colors.black : rule),
      ),
      child: Padding(
        padding: EdgeInsets.all(paper ? 8 : 14),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide =
                bounds.maxWidth >=
                MediaQuery.textScalerOf(context).scale(320) + 240;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context, wide),
                SizedBox(height: paper ? 6 : 10),
                _controls(paper, wide),
              ],
            );
          },
        ),
      ),
    );
  }
}
