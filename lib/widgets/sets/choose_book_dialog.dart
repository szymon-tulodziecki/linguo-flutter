import 'package:material_ui/material_ui.dart';

import '../../data/learning_path.dart';
import '../../data/library_book.dart';
import '../../data/set_catalog.dart';
import '../../data/word_collection.dart';

Future<WordCollection?> chooseBook(
  BuildContext context,
  LearningPath path,
  List<LibraryBook> library,
) => showDialog<WordCollection>(
  context: context,
  builder: (context) => SimpleDialog(
    title: const Text('New words come from'),
    children: [
      for (final item in path.books)
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context, item),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  sourceBook(item.words.first, library)?.title ?? item.title,
                ),
              ),
              if (item.id == path.book?.id) const Icon(Icons.check),
            ],
          ),
        ),
    ],
  ),
);
