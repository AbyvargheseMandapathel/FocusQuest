<p align="center">
  <img src="docs/images/banner.png" alt="FocusQuest: open-source app blocker for Android">
</p>

FocusQuest is an Android app blocker that asks **"Do you really need this right now?"** every time you open a distracting app, even when you have time left. Built with Flutter and Kotlin. No account, no ads, no internet permission.

> **Status: early release.** It has been run on one Android phone and passes static analysis and a small unit test. It has not been tested across phone brands or Android versions yet. Bug reports are very welcome.

## Screenshots

<p align="center">
  <img src="docs/images/phone-home.jpg" width="19%" alt="Home">
  <img src="docs/images/phone-block.jpg" width="19%" alt="App Blocker">
  <img src="docs/images/phone-focus.jpg" width="19%" alt="Focus Mode">
  <img src="docs/images/phone-stats.jpg" width="19%" alt="Stats">
  <img src="docs/images/phone-rewards.jpg" width="19%" alt="Progress">
</p>

<sub>Taken on a real phone. App names and icons belong to their owners.</sub>

## Features

- **Ask on every open.** A short pause, then choose 2, 5, 10 or 15 minutes, or back out.
- **Daily limits** per app or per category. A limit of 0 blocks the app completely.
- **Emergency passes.** A few short extensions a day, each with a reason.
- **Focus mode.** 15, 25 or 50 minute sessions, with an optional strict mode and campfire sounds.
- **Screen time and stats** for the last 7 days.
- **Streaks, quests, XP, achievements** and unlockable themes.

Phone, SMS, settings and your launcher are never blocked.

## Install

1. Download the APK from the repository's **Releases** page, or [build it yourself](#build-from-source).
2. Open it on your phone and install.
3. In the app, allow **Usage access**.
4. Turn on the **FocusQuest blocker** under Accessibility.

### If installation is blocked

**Google Play Protect** may block APKs from a browser or chat app that use Accessibility. This protection exists because malware abuses that permission, so only override it for a build you trust, ideally one you compiled yourself. You can install over USB with `adb install FocusQuest-release.apk`.

**"Restricted setting"** when turning on the blocker: open the app's **App info → ⋮ → Allow restricted settings**.

**Blocking stops after a while:** some phones kill background services. Set the app's battery use to **Unrestricted**.

## Permissions

| Permission | Why |
| --- | --- |
| Usage access | Measure screen time and enforce limits |
| Accessibility service | Know which app is on screen and cover it with the prompt. It cannot read screen content |
| See launchable apps | List your apps so you can pick them |

See the [privacy policy](PRIVACY.md).

## Build from source

Requires Flutter 3.47 or newer, the Android SDK and JDK 17.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

Without `android/key.properties` the build is signed with your debug key. To sign releases, create a keystore and add:

```properties
# android/key.properties  (never commit this)
storeFile=../your-key.jks
storePassword=...
keyAlias=...
keyPassword=...
```

To regenerate the banner, icon and sample-data renders (the emoji font path is Windows-specific):

```bash
flutter test tool/screenshots_test.dart --update-goldens
```

## Project layout

```
lib/
  data.dart          app state, XP, streaks
  art.dart           pixel art drawn in code
  screens/           one file per screen
android/app/src/main/kotlin/.../
  BlockerService.kt  detects app opens, shows the prompt and block screens
  Usage.kt           screen time from UsageStats
  MainActivity.kt    bridge between Flutter and Android
```

## Known limits

- Android only.
- Blocks apps, not websites. Add your browser if needed.
- You can always turn the service off or uninstall. It is a speed bump for yourself, not parental control.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). To report a security problem, see [SECURITY.md](SECURITY.md).

## License

FocusQuest by [AbyvargheseMandapathel](https://github.com/AbyvargheseMandapathel).

[GPL-3.0-or-later](LICENSE). You may use, change and share it, but if you distribute it or a modified version, you must:

- release your source code under the same license, and
- keep the credit to the original author and project, as set out in [NOTICE](NOTICE).

<!-- openbot-details -->
## Detailed overview

- **Main language:** Dart
- **Last updated:** 2026-12-12
- **License:** GNU General Public License v3.0

### Project structure

- `.github/`
- `.gitignore`
- `.metadata`
- `CHANGELOG.md`
- `CONTRIBUTING.md`
- `LICENSE`
- `NOTICE`
- `PRIVACY.md`
- `SECURITY.md`
- `analysis_options.yaml`
- `android/`
- `docs/`
- `lib/`
- `pubspec.lock`
- `pubspec.yaml`
- `test/`
- `tool/`

### Getting started

```bash
flutter pub get
flutter run
```
