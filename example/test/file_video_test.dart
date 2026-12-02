import 'package:example/choices_store.dart';
import 'package:example/configurator_page.dart';
import 'package:example/parameters.dart';
import 'package:example/sources.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final class _FakeFile extends PlatformFile {
  _FakeFile(this.name);

  @override
  final String name;

  @override
  Uri get uri => Uri.file('/tmp/$name');

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakePicker extends FilePickerPlatform {
  _FakePicker(this.file);

  final PlatformFile file;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => file;
}

void main() {
  final configurations = <VideoPlayerConfiguration>[];
  late ChoicesStore store;

  Future<void> openPage(WidgetTester tester, {AppPlatform? platform}) async {
    configurations.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = ChoicesStore();
    await tester.pumpWidget(
      MaterialApp(
        home: ConfiguratorPage(
          store: store,
          platform: platform,
          playerBuilder: ({required key, required configuration}) {
            configurations.add(configuration);
            return SizedBox(key: key, height: 100);
          },
        ),
      ),
    );
  }

  // The file entry is the last one, below the menu's fold.
  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.text(sourceSamples.first.label));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(fileSource.label),
      100,
      scrollable: find.byType(Scrollable).last,
    );
  }

  Future<void> chooseFile(WidgetTester tester, String name) async {
    FilePickerPlatform.instance = _FakePicker(_FakeFile(name));
    await openMenu(tester);
    await tester.tap(find.text(fileSource.label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a non-video file is refused with a message', (tester) async {
    await openPage(tester);
    await chooseFile(tester, 'manual.pdf');

    expect(find.textContaining('Choose a video'), findsOneWidget);
    expect(find.text('Apply'), findsNothing);
    expect(find.text(sourceSamples.first.label), findsOneWidget);
  });

  testWidgets('a video plays at once and is not saved', (tester) async {
    await openPage(tester);
    await chooseFile(tester, 'clip.mp4');
    expect(find.text('Apply'), findsNothing);

    final source = configurations.last.videoSourceConfiguration;
    expect(source.videoSourceType, VideoSourceType.file);
    expect(source.videoFile!.path, '/tmp/clip.mp4');
    expect((await store.loadChoices()).source, sourceSamples.first);
  });

  testWidgets('on the web the file entry is off, with the reason', (
    tester,
  ) async {
    await openPage(tester, platform: AppPlatform.web);
    expect(
      find.text("On the web the browser doesn't give the file path"),
      findsOneWidget,
    );
    await openMenu(tester);

    final entry = tester.widget<DropdownMenuItem<String>>(
      find.widgetWithText(DropdownMenuItem<String>, fileSource.label).last,
    );
    expect(entry.enabled, isFalse);
  });
}
