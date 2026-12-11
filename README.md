# Photo Sweep

A gesture-first Android photo declutter app built with Flutter.

One photo at a time. Swipe **left** to mark it for removal, swipe **right** to
keep it. Every swipe immediately moves to the next photo. Marked photos are
moved to Android's own recycle bin, so you can restore them or empty the bin
from the system Photos app.

## Why this app

Most gallery apps bury bulk cleanup behind long-press, multi-select and menus.
Photo Sweep turns cleanup into a single continuous gesture, with a clean,
dark, distraction-free UI.

## Features

- Loads the whole photo library on launch (paged, prefetched for zero-stutter
  swiping).
- Tinder-style swipe deck: drag, fling, or use the on-screen buttons.
- Left = remove, right = keep, with no per-photo confirmation dialog.
- Undo the last decision before the batch is sent to the bin.
- Batched moves to the Android recycle bin.
- High-resolution previews with a blurred backdrop, dates and dimensions.
- Progress counter, cleanup stats, and a short in-app guide.
- Handles Android 13/14 media permissions, including limited access.

## Important: how "delete" works on Android

Android does not let an app silently move another app's photos into the
recycle bin. On Android 11+ (`MediaStore.createTrashRequest`) the system shows
**one** confirmation dialog for a batch and then moves those photos to the
system recycle bin.

Photo Sweep therefore queues left-swipes and flushes them in a batch:

- Swiping left feels instant and never blocks the flow.
- The batch is sent when you tap **Recycle**, or automatically when you reach
  the end of the deck.
- Android shows a single system confirmation for the whole batch.
- After confirmation, photos land in the recycle bin exactly like a normal
  gallery delete, and can be restored/emptied from Google Photos →
  Library → Trash (or your OEM gallery's bin).

This is the closest possible behaviour to "delete with no second confirm" that
Android permits. A per-swipe silent trash is not available to third-party apps.

The recycle-bin feature requires **Android 11 (API 30) or newer**. On older
versions the app can still triage photos, but the batch move reports that the
bin is unavailable.

## Requirements

- Flutter 3.19+ (3.22+ recommended) with Dart 3.3+
- Android SDK, a device or emulator running Android 11+
- JDK 17 (bundled with current Android Studio)

## Setup and run

The repository ships the Dart app, the `photo_manager` dependency and the local
`trash_bridge` native plugin. Generate the standard Android platform folder
once, which fills in the Gradle wrapper, launcher icons and `MainActivity`:

```bash
cd photo_sweep
flutter create . --platforms=android --org com.example
flutter pub get
```

`flutter create` does not overwrite the existing `lib/`, `pubspec.yaml` or
`packages/`. Then build or run:

```bash
flutter run
```

Release build:

```bash
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

The required media permissions (`READ_MEDIA_IMAGES`,
`READ_MEDIA_VISUAL_USER_SELECTED`, `READ_EXTERNAL_STORAGE`) are declared in the
plugin's manifest and merged into the app automatically.

## Project structure

```
photo_sweep/
  lib/
    main.dart                     app entry, portrait + system UI setup
    app.dart                      MaterialApp + theme
    theme/app_theme.dart          colours and global theme
    models/                       decision + trash result models
    services/
      photo_repository.dart       paged gallery loading via photo_manager
      thumbnail_cache.dart        LRU cache + prefetch for smooth swiping
      trash_service.dart          wraps the native trash bridge
    state/triage_controller.dart  swipe/undo/queue state machine
    screens/
      permission_gate.dart        permission + splash flow
      triage_screen.dart          the deck screen, help sheet, states
    widgets/
      swipe_deck.dart             gesture + animation physics
      photo_card.dart             photo card with blurred backdrop
      action_bar.dart             undo / remove / keep + recycle queue
      top_bar.dart                progress and help
      complete_view.dart          summary screen
      skeleton_card.dart          loading placeholders
  packages/trash_bridge/          local Android plugin
    lib/trash_bridge.dart
    android/src/main/kotlin/.../TrashBridgePlugin.kt
```

## Native bridge

`TrashBridgePlugin` (Kotlin) exposes two methods over the
`photo_sweep/trash` method channel:

- `isSupported` → `true` on Android 11+.
- `moveToTrash(ids)` → builds `content://media/external/images/media/<id>`
  URIs and calls `MediaStore.createTrashRequest(...)`, forwarding the system
  dialog result back to Dart.

The plugin is registered automatically by Flutter's generated plugin
registrant; no edits to `MainActivity` are needed.

## Troubleshooting

- **No photos shown**: confirm photo permission was granted, and on Android 14
  choose "Allow all" rather than "Select photos".
- **"Moving to the recycle bin needs Android 11 or newer"**: the device runs
  Android 10 or lower; the system bin API is unavailable there.
- **Manifest merger error about `READ_EXTERNAL_STORAGE`**: if your
  `photo_manager` version also declares it with different attributes, remove
  the duplicate declaration from either manifest and rebuild.
- **Plugin not found / `MissingPluginException`**: run
  `flutter clean && flutter pub get` after generating the platform folder, and
  make sure the app was not built before `packages/trash_bridge` existed.
