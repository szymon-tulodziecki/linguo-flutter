import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';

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
  @override
  Widget build(BuildContext context) {
    final paper = isEink(context);
    final search = TextField(
      controller: controller,
      onChanged: onQueryChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search),
        isDense: paper,
        suffixIcon: controller != null && controller!.text.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close),
                onPressed: () {
                  controller!.clear();
                  onQueryChanged('');
                },
              )
            : null,
      ),
    );
    return Material(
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
                Row(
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
                          child: headerAction!,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: paper ? 6 : 10),
                if (searchAction != null)
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(child: search),
                      if (wide) ?headerAction,
                      searchAction!,
                    ],
                  )
                else if (filters == null)
                  search
                else if (wide)
                  Row(
                    children: [
                      Expanded(child: search),
                      const SizedBox(width: 16),
                      filters!,
                    ],
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      search,
                      SizedBox(height: paper ? 7 : 10),
                      filters!,
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
