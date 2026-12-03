<h1 align="center">
  <img src="https://github.com/leonardmatasel/omni_video_player/blob/main/example/assets/logo_horizontal.png?raw=true" alt="omni_video_player" height="125"/>
</h1>

<p align="center">
  <strong>The ultimate All-in-One Flutter video solution. Stream YouTube, Vimeo, HLS, and local files with a single, unified controller.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/omni_video_player">
    <img src="https://img.shields.io/pub/v/omni_video_player.svg" alt="pub version">
  </a>
  <a href="https://pub.dev/packages/omni_video_player/score">
    <img src="https://img.shields.io/pub/points/omni_video_player" alt="pub points">
  </a>
  <a href="https://pub.dev/packages/omni_video_player/score">
    <img src="https://img.shields.io/badge/popularity-high-brightgreen" alt="pub popularity">
  </a>
</p>

## 🚀 Why Omni Video Player?

Stop juggling multiple packages for different video sources. **omni_video_player** wraps the complexity of specialized extractors and webviews into a **single, powerful widget**.

* **Smart YouTube Handling**: Direct extraction via `youtube_explode_dart` with an **automatic WebView fallback**. The player seamlessly switches to WebView if the primary method fails, ensuring uninterrupted playback and no black screens for your users.
* **Vimeo Ready**: Stable playback using optimized WebViews.
* **Adaptive Streaming**: Native support for **HLS (.m3u8)** with built-in **quality selection** UI.
* **Unified Controller**: One controller to rule them all. Manage state, volume, and seeking regardless of the source.

<br>

## 📊 Compatibility Matrix

| Source / Format        | Android | iOS | WebView (Android & iOS - alt/fallback) | Web | Notes                                             |
|------------------------|---------|-----|----------------------------------------|-----|---------------------------------------------------|
| **YouTube**            | ✅       | ✅   | ✅                                      | ✅   | Auto-fallback to WebView on primary method fails. |
| **Vimeo**              | -       | -   | ✅                                      | ✅   | High stability via WebView.                       |
| **HLS (.m3u8)**        | ✅       | ✅   | -                                      | ✅   | **Multi-quality switching** supported.            |
| **Network (.mp4/etc)** | ✅       | ✅   | -                                      | ✅   | Standard streaming.                               |
| **Assets/Files**       | ✅       | ✅   | -                                      | ✅   | Local storage & bundle support.                   |
| **AVI**                | ✅       | ❌   | -                                      | ✅   | Not supported on iOS (OS limitation).             |
| **WebM**               | ✅       | ❌   | ✅                                      | ✅   | **Requires WebView on iOS** (no native support), so on iOS WebM plays from a URL or a file, **not from bundled assets**; **seeking is disabled on iOS** (WebKit can't seek WebM without freezing). |

<br>

## ✨ Key Features

* 📦 **Universal Sources**: YouTube (Live/VOD), Vimeo, Network, Assets, and Local Files.
* ⚙️ **Quality Selector**: Built-in UI to switch resolutions for YouTube and HLS streams.
* 🎨 **Fully Skinnable**: Customize the UI, overlays, and controls to match your brand.
* ⏩ **Advanced UX**: Double-tap to seek, playback speed control (0.5x to 2.0x), and swipe gestures.
* 🔊 **Global Sync**: Synchronize volume and mute states across multiple player instances.
* ⛶ **Native Fullscreen**: Smooth transition to fullscreen mode on mobile.
* ♿ **Accessible**: TalkBack, VoiceOver and web screen readers, keyboard controls and reduced motion; every label is in `VideoPlayerAccessibilityTheme`.

<br>

## 🧪 Preview

<table border="0" cellpadding="0" cellspacing="0" align="center">
  <tr>
    <td align="center" style="padding: 10px;"><b>YouTube</b></td>
    <td align="center" style="padding: 10px;"><b>YouTube Live</b></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/leonardmatasel/omni_video_player/blob/main/example/assets/yt_omni_video_player.gif?raw=true" height="400" alt="YouTube"/></td>
    <td align="center"><img src="https://github.com/leonardmatasel/omni_video_player/blob/main/example/assets/yt_live_omni_video_player.gif?raw=true" height="400" alt="YouTube Live"/></td>
  </tr>
  <tr>
    <td align="center" style="padding: 10px;"><b>M3U8 Network Link</b></td>
    <td align="center" style="padding: 10px;"><b>Vimeo</b></td>
  </tr>
  <tr>
    <td align="center"><img src="https://github.com/leonardmatasel/omni_video_player/blob/main/example/assets/m3u8_omni_video_player.gif?raw=true" height="400" alt="M3U8"/></td>
    <td align="center"><img src="https://github.com/leonardmatasel/omni_video_player/blob/main/example/assets/vimeo_omni_video_player.gif?raw=true" height="400" alt="Vimeo"/></td>
  </tr>
</table>

<br>

## 🛠️ Quick Start

### 1. Requirements

| | Minimum |
|---|---|
| Flutter / Dart | 3.47 / 3.13 |
| Android | `minSdk` 24 |
| iOS | 15 (set by `video_player`) |

On iOS every plugin the package uses is a Swift Package: your app can build with Swift Package Manager and without CocoaPods.

### 2. Installation

```bash
flutter pub add omni_video_player
```

```dart
import 'package:omni_video_player/omni_video_player.dart';
```

### 3. Platform Setup

Only for the cases below; with `https` sources and local assets there is nothing to add.

#### **Android** (`android/app/src/main/AndroidManifest.xml`)

* **INTERNET**: required for any online video. Debug builds have it, release builds need it declared.
* **Cleartext**: only for insecure `http` links.

```xml
<manifest>
    <uses-permission android:name="android.permission.INTERNET"/>
    <application android:usesCleartextTraffic="true">
        ...
    </application>
</manifest>
```

#### **iOS** (`ios/Runner/Info.plist`)

* **Arbitrary Loads**: only for insecure `http` links.

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsArbitraryLoads</key>
  <true/>
</dict>
```

<br>

## 📦 Code Examples

### Standard Implementation

```dart
OmniVideoPlayer(
  callbacks: VideoPlayerCallbacks(),
  configuration: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      preferredQualities: [OmniVideoQuality.high720],
    ),
  ),
)
```

### Sources

Every source goes through the same widget; only `videoSourceConfiguration` changes:

```dart
VideoSourceConfiguration.youtube(videoUrl: Uri.parse('https://www.youtube.com/watch?v=dQw4w9WgXcQ'));
VideoSourceConfiguration.vimeo(videoId: '1017406920');
VideoSourceConfiguration.network(videoUrl: Uri.parse('https://example.com/video.m3u8')); // mp4, HLS, WebM…
VideoSourceConfiguration.asset(videoDataSource: 'assets/video.mp4');
VideoSourceConfiguration.file(videoFile: File('/path/to/video.mp4'));
```

## 🕹️ Example App

The [`example/`](example/) app is a configurator: pick a source, change any option, and it shows the matching Dart code ready to copy. Playlist and overlay have their own pages.

```bash
git clone https://github.com/leonardmatasel/omni_video_player.git
cd omni_video_player/example
flutter run
```

<br>

### Reactive UI with Controller

Control the player from anywhere in your widget tree:

```dart
OmniPlaybackController? _controller;

// Listen to state changes (play/pause, buffering, etc.)
void _onUpdate() => setState(() {});

OmniVideoPlayer(
  callbacks: VideoPlayerCallbacks(
    onControllerCreated: (controller) {
      _controller = controller..addListener(_onUpdate);
    },
  ),
);

@override
void dispose() {
  _controller?.removeListener(_onUpdate);
  super.dispose();
}

```

<br>

### Playlist

Play an ordered queue of videos with on-video previous/next buttons. Set `autoAdvance` to move to the next video automatically when one finishes, and `loop` to wrap around the ends:

```dart
OmniVideoPlaylist(
  playlistConfiguration: PlaylistConfiguration(
    autoAdvance: true,
    loop: true,
    items: [
      VideoSourceConfiguration.youtube(
        videoUrl: Uri.parse('https://www.youtube.com/watch?v=djV11Xbc914'),
      ),
      VideoSourceConfiguration.youtube(
        videoUrl: Uri.parse('https://www.youtube.com/watch?v=Zi_XLOBDo_Y'),
      ),
      VideoSourceConfiguration.youtube(
        videoUrl: Uri.parse('https://www.youtube.com/watch?v=fJ9rUzIMcZQ'),
      ),
    ],
  ),
  playerConfiguration: VideoPlayerConfiguration(
    videoSourceConfiguration: VideoSourceConfiguration.youtube(
      videoUrl: Uri.parse('https://www.youtube.com/watch?v=djV11Xbc914'),
    ),
  ),
  callbacks: VideoPlayerCallbacks(),
  playlistCallbacks: PlaylistCallbacks(
    onVideoChanged: (index) => debugPrint('Playlist: now at $index'),
    onPlaylistCompleted: () => debugPrint('Playlist: completed'),
  ),
)

```

<br>

## 🔊 Multiple Players on Screen

Only one **audible** player plays at a time: starting an audible player pauses the audible one before it. Muted players sit outside that rule — any number of them play together, and unmuting one makes it join the rule, pausing whoever was audible at that moment. Muting a playing video releases it from the rule without stopping it.

A player holds the wakelock while it is **audible or fullscreen**, so a list of decorative muted loops does not keep the device awake, while a video you muted and kept watching full screen still does.

For a row or list of muted looping videos, set `autoPlay: true` and `autoMuteOnStart: true`, and leave `pauseWhenOutOfView` at its default: playback starts when the player is fully visible and stops when it scrolls away. `onFinished` fires once at the real end of every playback and re-arms afterwards, so it can drive a "play N times" counter.

A player given an explicit `initialVolume` keeps it. The shared volume no longer overwrites it when the player is created, and later changes to the shared volume still reach it unless `synchronizeMuteAcrossPlayers` is `false`. When both are set, `autoMuteOnStart` wins and `initialVolume` becomes the level the player returns to once unmuted.

<br>

## 🔮 Roadmap

| Feature | Description | Status |
| --- | --- | --- |
| **Picture-in-Picture** | Play in floating overlay (OS level). | 🏗️ Researching |
| **Playlist Support** | Queue system for multiple videos. | ✅ (4.0.0) |
| **Download Mode** | Cache management for offline viewing. | 🔜 Planned |
| **Cast Support** | Google Cast & AirPlay integration. | 🔜 Planned |

<br>

## ❓ FAQ

### Known Issue: "Made for Kids" YouTube Videos

YouTube videos marked as **"Made for Kids"** in YouTube Studio fall back to the muxed 360p stream on mobile. See [Which YouTube qualities play on iOS?](#which-youtube-qualities-play-on-ios).

* **Solution 1:** If you own the video, uncheck the "Made for Kids" option in YouTube Studio.
* **Solution 2:** Initialize the player with `forceYoutubeWebViewOnly: true`. This bypasses the default extraction and plays the video via WebView.

### Which YouTube qualities play on iOS?

On iOS, direct playback uses YouTube's adaptive AVC streams, as on Android. The package hands them to AVPlayer as an HLS playlist, so `preferredQualities` and `availableQualities` work on iOS as they do on Android.

Two cases fall back to the muxed 360p stream, as on Android:

* **Videos that the visionOS client refuses**, such as restricted or "Made for Kids" videos.
* **Videos whose stream index can't be read.**

### Why don't screen readers see the player on web?

Flutter web builds its accessibility tree only on request: a screen reader user turns it on with Flutter's hidden "Enable accessibility" button. Calling `SemanticsBinding.instance.ensureSemantics()` in your app forces it on for everyone, and then the player's controls never auto-hide, since it treats every user as a screen reader user.

### Why is a WebM silent on iOS?

On iOS a WebM plays in WebKit, which decodes Opus audio but not Vorbis: a WebM with Vorbis audio plays without sound. For iOS, encode WebM as VP8 video with Opus audio (measured on the iOS 26.5 simulator, which doesn't decode VP9 either). The example's WebM samples are VP8 + Opus.

### Why can't I seek WebM videos on iOS?

WebM has no native iOS support, so it plays through a WebView. WebKit, however, cannot seek a WebM stream without freezing the decoder (the frame stalls and can't recover). To avoid a broken state, **seeking is disabled for WebM on iOS**: the seek bar and skip gestures are turned off, while play/pause and duration work normally. WebM seeking works on Android (native playback).

<br>

## 📄 License

Released under the **BSD 3-Clause License**. See [LICENSE](LICENSE) for details.

<br>

Built with ❤️ by [Leonard Matasel](https://github.com/leonardmatasel)
*Found a bug? Open an [issue](https://github.com/leonardmatasel/omni_video_player/issues) or submit a PR!*

