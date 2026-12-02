import 'package:example/tabs/file_video.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakePicker extends FilePicker {
  _FakePicker(this.file);

  final PlatformFile file;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async => FilePickerResult([file]);
}

void main() {
  testWidgets('a non-video file is refused with a message', (tester) async {
    FilePicker.platform = _FakePicker(
      PlatformFile(name: 'manual.pdf', size: 1, path: '/tmp/manual.pdf'),
    );

    await tester.pumpWidget(const MaterialApp(home: FileVideo()));
    await tester.tap(find.text('Select a video from your phone'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Choose a video'), findsOneWidget);
    expect(find.text('No video selected'), findsOneWidget);
  });
}
