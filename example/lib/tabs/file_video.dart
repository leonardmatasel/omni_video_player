import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omni_video_player/omni_video_player.dart';

class FileVideo extends StatefulWidget {
  const FileVideo({super.key});

  @override
  State<FileVideo> createState() => _FileVideoState();
}

const _videoExtensions = {'mp4', 'mov', 'm4v', 'webm', 'mkv'};

class _FileVideoState extends State<FileVideo> {
  File? _videoFile;

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles();
    if (!mounted) return;

    final file = result?.files.single;
    if (file?.path == null) return;

    // The picker does not filter by type: on iOS, .webm has no video UTI.
    if (!_videoExtensions.contains(file!.extension?.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choose a video: mp4, mov, m4v, webm or mkv'),
        ),
      );
      return;
    }

    setState(() {
      _videoFile = File(file.path!);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.pink,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ElevatedButton(
              onPressed: _pickVideo,
              child: const Text('Select a video from your phone'),
            ),
          ),

          Expanded(
            child:
                _videoFile != null
                    ? Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: OmniVideoPlayer(
                        // Using a unique ValueKey based on the file path ensures the OmniVideoPlayer
                        // is rebuilt from scratch whenever a new video file is selected.
                        key: ValueKey(_videoFile!.path),
                        callbacks: VideoPlayerCallbacks(
                          onControllerCreated: (controller) {
                            // For more details, see example/lib/example.dart or refer to the "Sync UI" section in the README.
                          },
                        ),
                        configuration: VideoPlayerConfiguration(
                          videoSourceConfiguration:
                              VideoSourceConfiguration.file(
                                videoFile: _videoFile!,
                              ),
                          playerUIVisibilityOptions: PlayerUIVisibilityOptions(
                            enableZoom: true,
                            useSafeAreaForBottomControls: true,
                            showPlaybackSpeedButton: true,
                          ),
                          customPlayerWidgets: CustomPlayerWidgets().copyWith(
                            loadingWidget: CircularProgressIndicator(
                              color: Colors.blueAccent,
                            ),
                          ),
                          playerTheme: OmniVideoPlayerThemeData().copyWith(
                            shapes: VideoPlayerShapeTheme().copyWith(
                              borderRadius: 0,
                            ),
                            colors: VideoPlayerColorScheme().copyWith(
                              active: Colors.blueAccent,
                            ),
                          ),
                        ),
                      ),
                    )
                    : Center(
                      child: const Text(
                        'No video selected',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
