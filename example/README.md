# omni_video_player example

A configurator for the player. It starts from the package defaults and shows every
parameter in groups, each with a sentence on what it does, its name in the code and the
chosen value:

- pick the video from a catalog of sources: YouTube, Vimeo, network links, HLS, a YouTube
  live stream, or a file on the phone;
- changes wait for **Apply**, then the player is rebuilt and the video restarts; applied
  choices are saved and come back on the next launch;
- a parameter that does not apply to the chosen source or to this platform is turned off,
  with the reason;
- **Reset to defaults** brings everything back, with an undo;
- **Dart code** shows the configuration as code and copies it to the clipboard;
- the app speaks English, Italian, French, Arabic (right to left) and Hindi, player texts
  included.

Playlist and overlay are two separate examples, opened from the configurator.

```bash
flutter pub get
flutter run
```

Arabic, Hindi and French texts are machine-translated: corrections are welcome.
