# Game of Fifteen

Slide the numbered tiles into order, leaving the bottom-right square empty. Play at your own pace or start a timed game on a 3×3, 4×4 or 5×5 board.

[Google Play](https://play.google.com/store/apps/details?id=com.artemchep.fifteenpuzzle) · [Play online](http://gh.artemchep.com/15puzzle/) · [Snap Store](https://snapcraft.io/fifteenpuzzle)

## Controls

- Tap a tile in the blank’s row or column to slide the whole line. Drag or fling towards the empty square, or use the arrow keys in the direction you want the tiles to move.
- **Play** shuffles and starts the clock. Time continues while the app is in the background. **Stop** switches to free play. **Reset** starts another timed puzzle during a run and returns to the solved board during free play.
- **Settings** changes board size, switches between system, dark and light themes and enables speed run mode. In speed run mode tiles move on touch-down and dragging is disabled.
- A timed tap on an out-of-line tile counts as a step, as in version 2. Solving a restored game shows the result locally. Start a fresh timed game for a ranked attempt on Google Play.

## Build locally

Use the stable Flutter version in [`.fvmrc`](.fvmrc). The current baseline is Flutter 3.50.3 with Dart 3.14.3. Install that SDK directly or run `fvm install` and prefix the following Flutter and Dart commands with `fvm`. Run `flutter doctor -v` to check your host tools.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub
```

Choose a target for development.

| Target | Requirements | Run |
| --- | --- | --- |
| Android | API 24+, JDK 21 with Java 17 bytecode, Android SDK 35 and 36, build tools 36, NDK 28.2.13676358, CMake 3.22.1 | `flutter run --flavor opensource` or `flutter run --flavor playstore` |
| Web | Chrome | `flutter run -d chrome` |
| Linux | GTK 3, Clang, CMake, Ninja, pkg-config and OpenGL | `flutter run -d linux` |
| iOS | iOS 15+, macOS and Xcode with Swift Package Manager | `flutter run -d <simulator-id>` |
| macOS | macOS 12+ and Xcode with Swift Package Manager | `flutter run -d macos` |

The Android build uses the Gradle wrapper and built-in Kotlin. Both debug variants work without signing secrets. The open-source variant excludes Play Games, removes the billing permission and skips store calls. Flutter still registers the shared billing plugin, so this variant includes the billing SDK. Donations are disabled by default. See [purchase verification](docs/purchases.md).

## Test and package

The tests cover game rules, legacy upgrades, store callbacks, controls, accessibility and board screenshots. Review changes to the [board and dialog screenshots](test/goldens) before accepting them with `flutter test --update-goldens test/board_widget_test.dart`.

Run integration tests in a disposable profile or emulator. They play a game and replace the saved board. On Linux, the following commands isolate preferences and run the GTK window under Xvfb.

```sh
profile="$(mktemp -d)"
XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" \
  LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a dbus-run-session -- flutter test -d linux integration_test
```

Build a release for the existing Pages subdirectory. The optional web test uses Node 22+, npm and Chrome. Set `CHROME_EXECUTABLE` to the browser executable if it is outside your search path. The test uses intercepted local files in a temporary browser profile.

```sh
flutter build web --release --base-href /15puzzle/ --no-web-resources-cdn
npm --prefix tool/web ci --ignore-scripts
npm --prefix tool/web test
```

For Android use `flutter build appbundle --release --flavor playstore`. For Linux use `flutter build linux --release`, then `snapcraft pack` on an amd64 Snapcraft host with a supported build provider. Keep the Linux executable, data and libraries together. See [release checks and recovery](docs/releasing.md), [upgrade fixtures](docs/compatibility.md), [data use](docs/privacy.md) and [changes](CHANGELOG.md).

## Contributing

Search [existing issues](https://github.com/AChep/15puzzle/issues?q=is%3Aissue) before [reporting a problem](https://github.com/AChep/15puzzle/issues/new). Include the platform, OS and app version, steps to reproduce and expected behavior. Keep receipts and other private data out of reports.

Releases follow [Semantic Versioning](https://semver.org/). A breaking compatibility change increments the major version, a compatible feature increments the minor version and a fix increments the patch version. The build number after `+` increases separately.

The source is available under the [Apache License 2.0](LICENSE). Please use your own logo when distributing a derivative app.
