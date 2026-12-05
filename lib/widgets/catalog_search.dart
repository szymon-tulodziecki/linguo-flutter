import 'package:flutter/material.dart';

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
  });
  final String label, hint;
  final int resultCount;
  final ValueChanged<String> onQueryChanged;
  final TextEditingController? controller;
  final Widget? filters;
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
        child: Column(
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
                const Spacer(),
                Text(
                  '$resultCount shown',
                  style: TextStyle(
                    fontFamily: 'IBMPlexMono',
                    fontSize: 10,
                    color: paperInk(context, slate),
                  ),
                ),
              ],
            ),
            SizedBox(height: paper ? 6 : 10),
            if (filters == null)
              search
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >=
                      MediaQuery.textScalerOf(context).scale(320) + 240) {
                    return Row(
                      children: [
                        Expanded(child: search),
                        const SizedBox(width: 16),
                        filters!,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      search,
                      SizedBox(height: paper ? 7 : 10),
                      filters!,
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
