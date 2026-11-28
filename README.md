# Veto

**Say no to the scroll.** Veto is a focus app for Android that actually enforces what you decide:

- **Lockdowns.** Start a focus session and the apps you picked are blocked until the timer runs out.
- **Daily limits.** Give an app a daily allowance. When it's spent, a full-screen block page appears.
- **Deep blocks.** Remove *parts* of apps, such as YouTube Shorts or Instagram Reels, and keep the rest.
- **Website blocking.** A local, on-device DNS filter. No traffic ever leaves through a third-party proxy.
- **Planner, bedtime mode, ambient sounds, streaks, badges and a home-screen widget.**

Everything runs on your phone. Veto has no account, no analytics and no servers.

## Design

Veto's look is "red ink on black paper": a veto is a refusal you *stamp*.

| Token | Colour | Meaning |
|---|---|---|
| Ink | `#0C0B0A` | Background paper |
| Bone | `#EEE7DB` | Text |
| Veto | `#FF4D2E` | Locked, blocked, primary actions |
| Amber | `#F5B841` | Time and schedules |
| Sage | `#8FD5A6` | Reclaimed time, done |
| Lilac | `#A99BFF` | Night and calm |

Typefaces (bundled under the SIL Open Font License, see `assets/fonts/OFL-*.txt`) are
**Big Shoulders Display** for headlines and numbers, **IBM Plex Sans** for body text and
**IBM Plex Mono** for labels.

The icons are Veto's own. They're drawn as code in `tool/glyphs/build_glyphs.py` and
compiled into `assets/fonts/VetoGlyphs.ttf`. To add or change one, edit that script and run:

```bash
pip install fonttools skia-pathops
python tool/glyphs/build_glyphs.py
```

## Building

Requirements: Flutter **3.35.x**, JDK 17 and the Android SDK (platform 35, build-tools 35).

```bash
export JAVA_HOME=~/Android/jdk17 ANDROID_HOME=~/Android/Sdk
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

`android/gradle.properties` is tuned for an 8 GB machine: one 2 GB Gradle JVM, Kotlin
compiled in-process, and two workers.

## Permissions and why Veto needs them

| Permission | Used for |
|---|---|
| Accessibility service | Detecting Shorts and Reels screens, and blocked apps during a lockdown |
| Usage access | Measuring today's time in each app, for daily limits |
| Display over other apps | The full-screen "limit reached" page |
| VPN (local only) | On-device DNS filter for website blocking |
| Do Not Disturb access | Optional notification silencing during focus |
| Notifications, exact alarms | Planner reminders and session alerts |
