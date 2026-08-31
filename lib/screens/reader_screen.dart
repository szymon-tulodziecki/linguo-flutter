import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../data/placeholder_content.dart';
import '../services/book_content.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';

final _edges = RegExp(r"^[^\wÀ-ɏ]+|[^\wÀ-ɏ]+$");

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.book});

  final LibraryBook book;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _recognizers = <String, TapGestureRecognizer>{};
  final _saved = <String>{};
  final _scroll = ScrollController();

  List<BookChapter>? _chapters;
  String? _error;
  late int _index = widget.book.lastChapter;

  @override
  void initState() {
    super.initState();
    _saved.addAll(capturedWords.map((w) => w.word.toLowerCase()));
    _open();
  }

  @override
  void dispose() {
    for (final r in _recognizers.values) {
      r.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final chapters = await BookContent.read(widget.book.filePath);
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _index = _index.clamp(0, chapters.isEmpty ? 0 : chapters.length - 1);
      });
      if (chapters.isNotEmpty && chapters.length != widget.book.chapterCount) {
        await LibraryService.updateProgress(
          widget.book,
          _index,
          chapterCount: chapters.length,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _goTo(int index) {
    final chapters = _chapters;
    if (chapters == null || index < 0 || index >= chapters.length) return;
    setState(() => _index = index);
    _scroll.jumpTo(0);
    LibraryService.updateProgress(widget.book, index);
  }

  String _strip(String token) => token.replaceAll(_edges, '');

  void _openWord(String raw, String sentence) {
    final word = _strip(raw);
    if (word.isEmpty) return;

    CapturedWord? known;
    for (final w in capturedWords) {
      if (w.word.toLowerCase() == word.toLowerCase()) {
        known = w;
        break;
      }
    }

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final alreadySaved = _saved.contains(word.toLowerCase());

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                word,
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                known?.translation ??
                    'Tłumaczenie pojawi się tu automatycznie.',
                style: TextStyle(
                  fontSize: 17,
                  color: known != null
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                  fontStyle: known != null ? null : FontStyle.italic,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'ZDANIE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sentence.trim(),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: bookTextStyle(sheetContext).copyWith(fontSize: 15),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: alreadySaved
                      ? null
                      : () {
                          setState(() => _saved.add(word.toLowerCase()));
                          Navigator.pop(sheetContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Zapisano „$word".')),
                          );
                        },
                  icon: Icon(alreadySaved ? Icons.check : Icons.bookmark_add),
                  label: Text(
                    alreadySaved ? 'Już w słowniku' : 'Zapisz słowo',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<InlineSpan> _spansFor(int p, String paragraph, TextStyle style) {
    final spans = <InlineSpan>[];
    final tokens = paragraph.split(' ');

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final isSaved = _saved.contains(_strip(token).toLowerCase());

      final recognizer = _recognizers.putIfAbsent(
        '$_index:$p:$i',
        TapGestureRecognizer.new,
      )..onTap = () => _openWord(token, paragraph);

      spans.add(
        TextSpan(
          text: i == tokens.length - 1 ? token : '$token ',
          recognizer: recognizer,
          style: isSaved
              ? style.copyWith(backgroundColor: wordMarkColor(context))
              : style,
        ),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chapters = _chapters;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        bottom: chapters == null || chapters.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: (_index + 1) / chapters.length,
                  minHeight: 4,
                ),
              ),
      ),
      body: _error != null
          ? _Message(
              icon: Icons.error_outline,
              title: 'Nie udało się otworzyć książki',
              detail: _error!,
            )
          : chapters == null
          ? const Center(child: CircularProgressIndicator())
          : chapters.isEmpty
          ? const _Message(
              icon: Icons.menu_book_outlined,
              title: 'Pusto w środku',
              detail: 'Nie znaleźliśmy tekstu w tym pliku EPUB.',
            )
          : _body(context, chapters, scheme),
    );
  }

  Widget _body(
    BuildContext context,
    List<BookChapter> list,
    ColorScheme scheme,
  ) {
    return GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -80) _goTo(_index + 1);
            if (v > 80) _goTo(_index - 1);
          },
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            children: [
              Text(
                list[_index].title,
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              for (var p = 0; p < list[_index].paragraphs.length; p++) ...[
                Text.rich(
                  TextSpan(
                    children: _spansFor(
                      p,
                      list[_index].paragraphs[p],
                      bookTextStyle(context),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Wstecz'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _index < list.length - 1
                          ? () => _goTo(_index + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Dalej'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
