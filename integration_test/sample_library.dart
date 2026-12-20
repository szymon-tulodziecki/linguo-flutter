import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'sample_epub.dart';

const lanternKeeper = SampleBook(
  title: 'The Lantern Keeper',
  author: 'Mara Quill',
  cover: 0xff495728,
  accent: 0xffe5f1f7,
  chapters: {
    'The Harbour at Dusk': [
      'Every evening Ada climbed the stone stairs of the old tower and lit '
          'the lantern before the fishing boats came home.',
      'The harbour below was quiet, and the gulls had settled on the wet '
          'roofs of the market.',
      'She cleaned the glass with a soft cloth, because a dirty lantern '
          'throws a weak and yellow light.',
      'From the top of the tower she could see the whole bay, the dark '
          'cliffs and the narrow road to the village.',
      'Her grandfather had kept the same lantern for forty years, and he '
          'had written every storm into a thick blue notebook.',
      'Ada liked to read the notebook while the oil warmed, tracing his '
          'careful letters with one finger.',
      'Some nights were calm, and the sea was as flat as a kitchen table.',
      'Other nights the wind shook the windows, and she counted the boats '
          'one by one until the last of them was safe.',
    ],
    'A Letter from the Island': [
      'One morning a letter arrived from the island across the bay.',
      'The envelope was damp and smelled of salt, and the address had been '
          'written in a hurry.',
      'Inside was a short message asking whether the lantern could burn a '
          'little longer during the winter months.',
      'Ada read it twice, then walked down to the harbour to ask the '
          'fishermen what they thought.',
      'They agreed at once, because the winter fog was thick and the rocks '
          'near the island were sharp.',
      'That evening she carried two extra cans of oil up the stairs and '
          'promised herself she would not sleep before dawn.',
    ],
  },
);

const saltAndClockwork = SampleBook(
  title: 'Salt and Clockwork',
  author: 'Tomas Wren',
  cover: 0xff42518d,
  accent: 0xffd5e8f2,
  chapters: {
    'The Workshop': [
      'The clockmaker kept his workshop behind a bakery, so every clock in '
          'the room smelled faintly of bread.',
      'He repaired watches for sailors, who often brought them back full '
          'of sand and salt water.',
      'His favourite tool was a tiny brass key that opened almost any case.',
      'Customers waited on a wooden bench and listened to the ticking, '
          'which sounded like rain on a tin roof.',
    ],
    'The Silent Clock': [
      'One winter a woman brought him a clock that had never made a sound.',
      'It kept perfect time, but its hands moved without a single tick.',
      'He opened the case and found, instead of gears, a folded map of the '
          'coast drawn in silver ink.',
    ],
  },
);

const smallHours = SampleBook(
  title: 'A Garden of Small Hours',
  author: 'Ida Fenn',
  cover: 0xff6e5839,
  accent: 0xffefebe3,
  chapters: {
    'Before Breakfast': [
      'The garden woke before anyone in the house, and the bees were busy '
          'long before the kettle boiled.',
      'Nell walked between the rows of beans with a basket on her arm and '
          'bare feet in the cold grass.',
      'She picked only what they would eat that day, because her mother '
          'said a garden should never be rushed.',
    ],
  },
);

const List<SampleBook> sampleLibrary = [
  lanternKeeper,
  saltAndClockwork,
  smallHours,
];

Future<List<File>> writeSampleEpubs(Directory into) async => [
  for (final book in sampleLibrary)
    await File('${into.path}/${book.id}.epub').writeAsBytes(book.epub()),
];

final class _PickedFile extends PlatformFile {
  _PickedFile(this.file);
  final File file;

  @override
  String get name => file.uri.pathSegments.last;
  @override
  Uri get uri => file.uri;
  @override
  Never get xFile => throw UnsupportedError('LibraryService reads the path.');
  @override
  Future<int> length() => file.length();
  @override
  Future<Uint8List> readAsBytes() => file.readAsBytes();
  @override
  Stream<Uint8List> readAsByteStream() =>
      file.openRead().map(Uint8List.fromList);
}

class QueuedFilePicker extends FilePickerPlatform {
  QueuedFilePicker(Iterable<File> files) : _files = [...files];
  final List<File> _files;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    void Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _files.isEmpty ? null : _PickedFile(_files.removeAt(0));
}
