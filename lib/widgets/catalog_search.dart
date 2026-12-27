import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';

class CatalogSearch extends StatelessWidget {
  const CatalogSearch({
    super.key,
    required this.hint,
    required this.onQueryChanged,
    this.controller,
    this.filters,
    this.searchAction,
    this.label,
    this.resultCount = 0,
  });

  final String hint;
  final String? label;
  final int resultCount;
  final ValueChanged<String> onQueryChanged;
  final TextEditingController? controller;
  final Widget? filters, searchAction;

  Widget _searchField(BuildContext context) {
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
        hintStyle: TextStyle(color: paperInk(context, slate)),
        prefixIcon: const Icon(Icons.search),
        isDense: true,
        suffixIcon: clear,
      ),
    );
  }

  Widget _header(BuildContext context, String label) => Row(
    spacing: 8,
    children: [
      Expanded(child: Text(label, style: headingStyle(context))),
      Text(
        '$resultCount shown',
        style: labelStyle(context).copyWith(color: paperInk(context, slate)),
      ),
    ],
  );

  Widget _controls(BuildContext context, {required bool wide}) {
    final search = _searchField(context);
    final action = searchAction;
    final extra = filters;
    if (action != null) {
      return Row(
        spacing: 8,
        children: [
          Expanded(child: search),
          action,
        ],
      );
    }
    if (extra == null) return search;
    if (wide) {
      return Row(
        spacing: 16,
        children: [
          Expanded(child: search),
          extra,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [search, extra],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (label case final label?) _header(context, label),
        _controls(
          context,
          wide:
              bounds.maxWidth >=
              MediaQuery.textScalerOf(context).scale(320) + 240,
        ),
      ],
    ),
  );
}
