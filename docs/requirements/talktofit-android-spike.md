# TalktoFit Android player spike

Ticket t_dbb63c7b. Branch `feat/talktofit-spike`. Throwaway prototype, not for main.

Upstream: <https://github.com/cihataykas/talktofit-3d-exercises>, tag `v2.2.4`, `exercise-player.aar` (153 KB, MIT).
The requirements file `docs/requirements/talktofit-3d-exercise-import.md` was not on any branch I could find
(branch `fitsanny/t_4d053a0b-...` has no `docs/requirements/`), so this spike is based on the ticket text and the owner comments.

## Result in one paragraph

`ExercisePlayerView` runs inside a Flutter `AndroidView` with a small Kotlin glue class. One exercise (Barbell Squat)
plays with the sex, speed, muscle and mistake switches. The player needs no Compose and adds no Gradle dependency when
the AAR is used as a local file. The blocker is the AAR's `minSdk 31`: the app is `minSdk 24`, and the build fails until
you either raise it or override it. Hiding the 3D view on API 24-30 works (tested on an API 30 emulator). Nothing was
measured on a real phone, and no low-end device was available, so the performance numbers below are emulator only.

## 1. Does it render, and how fast

Tested: an Android 12 (API 31) arm64 emulator, host GPU, 1080x2340 (Pixel 5 profile), and a "low-spec" API 31 emulator:
2 cores, 720x1280, software OpenGL (SwiftShader, `-gpu swiftshader_indirect`). No physical device was attached, so there is
**no real low-end Android number**. The software-GL emulator is a CPU-bound stand-in, not a phone. The Mac (Apple M4 Pro)
runs the emulator, so treat all of this as optimistic.

| | Android 12 emulator, host GPU | low-spec emulator, software GL |
| --- | --- | --- |
| Player surface | 1080x1109 | 720x507 |
| `load()` -> first frame, 5 cold starts each | profile: 196-346 ms, median 242 (10 runs); release: 187-230 ms, median 190 | 347-1875 ms, median 508 (10 runs) |
| view created -> first frame | 232-495 ms | 705-2203 ms |
| Clip frames drawn per second, speed 1x (the clips are 30 fps) | 29.0-31.3 | 24.9-32.4 (mostly 28-30) |
| Same, speed 0.25x | 7.5 | 7.4-7.6 |
| Presented frames per second of the GL layer (SurfaceFlinger) | 60.0 | 24.7-29.9 |

Notes:
- "Clip frames per second" counts `onFrame` callbacks (one per new clip frame). "Presented" is `dumpsys SurfaceFlinger --latency`
  on the `SurfaceView ... (BLAST)` layer. The player asks for 60 Hz.
- First-frame time includes reading the data files and building the scene on the player's loader thread, then one GL draw.
  The app's own cold start was 560-750 ms (`am start -W`), unchanged by the player.
- Switches, checked by reading the GL surface with `PixelCopy` (pixel diffs, no human look; see Not verified):
  speed 1x -> 0.25x gives 30 -> 7.5 frames/s; with playback paused, two reads 1.2 s apart are identical (0 changed px);
  one muscle vs all muscles changes 13448 px (host GPU emulator); "mistake: wrong form" vs "right form" changes 99208 px and the
  accent-colour pixels go from 10786 to 0; "no mistake" gives the same pixel counts as before the switch; male -> female changes 175766 px;
  pause freezes the image and play resumes it.
- Release build (R8 on, signed with a throwaway key) behaves the same as profile.
- The view works as a plain `AndroidView` (default constructor). SurfaceFlinger shows the GL surface as its own layer.

## 2. minSdk

- `flutter.minSdkVersion` is 24 in Flutter 3.44.0 (`FlutterExtension.kt:26`); `android/app/build.gradle.kts` line 57 is
  `minSdk = flutter.minSdkVersion`. The AAR manifest says `minSdkVersion 31`.
- Without a change the build fails: `Manifest merger failed : uses-sdk:minSdkVersion 24 cannot be smaller than version 31
  declared in library [exercise-player.aar]` (reproduced).
- **Option A, raise to 31.** Drops Android 7-11 for the whole app, not only 3D. StatCounter, worldwide Android web traffic,
  Aug 2026: Android 11 = 8.3%, Android 10 and older = 10.0%, so about **18%** of Android devices (Android 12 = 10.1%
  stays in). These are web-traffic shares, not FitSanny users: the repo has no install analytics and I could not find a store
  listing, so the real number is for the owner to judge. Those users could not install updates and would stay on the last
  version with their local data.
- **Option B, keep 24 and hide 3D below 31.** Works: the spike uses `tools:overrideLibrary="app.talktofit.exerciseplayer"` in the
  manifest and checks `Build.VERSION.SDK_INT >= 31` before creating the view. Tested on an API 30 emulator with the profile
  APK (a release build was not run on API 30): it installs (`minSdk=24`), starts, logs `sdk=30 supported=false`, shows the "needs Android 12" message, no crash. The player
  classes are only loaded when the view is created. The catalog (names, muscles, mistake labels) is plain JSON, so the exercise list can
  stay on every API level; only the animated view needs 31.
- Recommendation: option B. It costs a runtime check and a fallback UI, and keeps every current user.
- Side effect of the AAR manifest: `uses-feature glEsVersion=0x30000 required=true` is merged into the app. Google Play would
  then hide the app from devices without OpenGL ES 3.0. Not tested; `tools:node="replace"` with `required="false"` would avoid it.

## 3. Compose, Gradle dependencies, size

- `ExercisePlayerView` does not need Compose at runtime. The app has no Compose classes and the player runs (debug, profile,
  release). Release dex has 0 `androidx.compose` packages.
- Local AAR (`implementation(files("libs/exercise-player.aar"))`): a file dependency carries no POM, so **no Gradle
  dependencies are added**. `./gradlew :app:dependencies --configuration releaseRuntimeClasspath` is identical before and
  after (534 lines each). The player's `api(compose-ui)` is not seen.
- Upstream says the host app has to use Compose; that is for the `ExercisePlayer` composable. Not needed for the View.
- What Compose would add if it were on the classpath (e.g. a Maven publication, or the `ExercisePlayer` composable): measured by
  adding `compose-bom:2026.02.00` + `androidx.compose.ui:ui`: compose-ui/runtime 1.10.3 plus lifecycle, collection, core,
  coroutines (~88 more resolved coordinates). Release APK (arm64) 20,988,941 -> 21,096,156 bytes (+107 KB), because R8 removes
  the unused classes. The build still passed.
- Release APK size, arm64 only, same commit (47a9dba) with and without the spike: 20,939,737 -> 20,988,941 bytes (**+49 KB**);
  download size 9,819,264 -> 9,864,900 (+45 KB). Release APK min SDK is still 24.
- **Kotlin version problem.** The AAR is built with Kotlin 2.5.0 (metadata 2.5.0); the app uses Kotlin plugin 2.2.20, which reads up to
  2.3.0. Kotlin glue code fails to compile (`Class 'app.talktofit.exerciseplayer.ExercisePlayerView' was compiled with an
  incompatible version of Kotlin`). The spike adds `freeCompilerArgs += "-Xskip-metadata-version-check"` and it works for the
  paths I ran. Cleaner options, not tried: write the glue in Java, or raise the Kotlin plugin in `settings.gradle.kts` (the Flutter
  build already warns that the Kotlin Gradle plugin setup is going away).
- Other build changes in the spike: `android/app/libs/exercise-player.aar`, `MainActivity` registers the platform view factory.
  AGP in the app is 8.11.1, upstream builds with 9.5.3; the AAR needed no change for that.

## 4. Data loading

- The player reads plain files. `ExerciseLibrary(File folder)` takes any directory with the upstream layout, so no asset copy
  is needed. `ExerciseLibrary(AssetManager, folder)` also exists. The spike downloads to `filesDir/talktofit/` and
  passes that path.
- One exercise and one body needs 7 files: the clip, the skin, the rig (`.json` + `.bin`), and the equipment (`.json` + `.bin`).
  Plus `catalog.json`, which the player parses whole.

| Barbell Squat, v2.2.4 | bytes |
| --- | --- |
| `clips/barbell-squat-male.bin` | 175,120 |
| `skins/male.jpg` (shared by all exercises of that sex) | 752,393 |
| `rigs/body-grip-male.{json,bin}` (shared by exercises on that rig) | 1,231,267 |
| `equipment/bar-heavy.{json,bin}` (shared) | 454,827 |
| **one exercise, one body** | **2,613,607 (2.6 MB)** |
| `catalog.json`, all 682 exercises | 422,136 |
| both bodies + catalog (what the spike downloads, 11 files) | 5,183,716 (5.2 MB) |

  Only the clip (about 156 KB on average: 213 MB / 1364 files) is per exercise; skins, rigs and equipment are shared. The full
  `data/` folder is 294 MB (clips 213 MB, equipment 70 MB, rigs 9.7 MB, skins 1.4 MB). A subset script for the file list is the
  clip header: `rig`, `stationary`, `prop`, `pieces[].name` and `rigid` name the shared files (see `ExerciseLibrary.files()`).
  A downloader has to read the clip first, then fetch what it names.
- Download from `raw.githubusercontent.com/cihataykas/talktofit-3d-exercises/v2.2.4/data/...` with `dart:io HttpClient`, one
  request per file, sequentially: 11 files, 5.18 MB in 7.1 s and 7.9 s (profile, two emulators) and 4.2 s (release), over the
  Mac's Wi-Fi. About 0.2-0.5 s per request, and 3.4 s for the first (connection setup). Not a mobile network number. No retry,
  resume, checksum or version check yet. Hosting on raw GitHub has no SLA or size guarantee; the owner may want a mirror.
- Reading: `catalog.json` parse of 682 exercises takes 10-187 ms (84-110 ms typical on the first emulator, 325 ms once on the
  low-spec one). `load()` -> first frame is in section 1. Reads must not run on the main thread; the spike uses a worker thread.
- One catch: `Exercise.list` fails on the whole file if one entry is bad, and the catalog is read in full every time the library
  is opened. A one-entry catalog (498 bytes) is enough to play one exercise, but then there is no list.

## 5. INTERNET permission

- Confirmed: the release manifest (merged, both with and without the spike) has no `INTERNET`. Debug and profile
  manifests have it (`android/app/src/debug|profile`), so a download works in `flutter run` and fails in release.
- Reproduced on a release APK without the permission: `SocketException: Failed host lookup: 'raw.githubusercontent.com'
  (OS Error: No address associated with hostname, errno = 7)`. After adding
  `<uses-permission android:name="android.permission.INTERNET" />` to `android/app/src/main/AndroidManifest.xml`, the release
  APK downloaded all 11 files and played.
- Nothing else is needed: INTERNET is a normal permission, granted at install, no runtime prompt. Cleartext is not needed (https).
  Files go to app-private `filesDir`, so no storage permission, and they are not part of the backup in `Documents/Fitsanny`
  (the database backup code is untouched). An app update keeps `filesDir`; an uninstall removes it.
- Consequence for the owner: this is the first network use in the app. The permission shows in the store listing and the
  privacy statement.

## What is in the branch

- `android/app/libs/exercise-player.aar` (v2.2.4, 152,875 bytes)
- `android/app/build.gradle.kts`: AAR dependency and the Kotlin metadata flag
- `android/app/src/main/AndroidManifest.xml`: `overrideLibrary`, INTERNET
- `android/app/src/main/kotlin/com/example/fitsanny/MainActivity.kt` and `TalkToFitSpike.kt`: platform view and method channels
- `lib/spike/talktofit_spike_page.dart`, `lib/main_spike.dart`: prototype screen with its own entry point. Production
  `lib/` is untouched, and the real `main.dart` does not reference the spike.

Run it: `flutter run -t lib/main_spike.dart --profile` on an Android 12+ device, tap Download, then the chips. Add
`--dart-define=AUTORUN=true` to download and cycle every switch by itself, `--dart-define=PAUSED=true` to freeze playback for the
pixel checks. Logs: `adb logcat -s flutter TalkSpike`. Running it on a low-end phone would give the number this spike is missing.
(The spike calls `debugPrint` for its logs, so they also show in release; `AUTORUN` and `PAUSED` are compile-time flags.)

## Not verified

- Any real phone, and any low-end phone. All timings are emulator timings on an Apple M4 Pro host.
- That the pictures look right to a person. I could not view images in this run; switch behaviour is checked by pixel diffs of
  the GL surface only. Please look at the spike once.
- Touch input through the `AndroidView` (drag to turn, pinch, tap a muscle). The Kotlin side forwards `onMuscle`, but no touch was sent.
- Hybrid composition vs texture-layer behaviour with the player inside a scrolling Flutter page, or two players at once.
- Memory and battery. The player redraws at 60 Hz while playing; no profile taken.
- iOS (the app also ships on iOS; 3D would need the Swift player or be hidden there).
- Play Store effects of `uses-feature glEsVersion`, 16 KB page size, or the AAR's `targetSdk`.
- Upstream's own test and licence notes: `data/equipment/gym3d-LICENSE.txt` must ship with the files (PROVENANCE.md); the
  body models are the author's own, generated with Tripo. Licence review is the owner's call.

## Decisions needed from the owner

1. minSdk: option A (raise to 31, about 18% of Android web traffic lost) or option B (keep 24, hide 3D below 31). Recommendation: B.
2. Kotlin compatibility: accept `-Xskip-metadata-version-check`, write the glue in Java, or upgrade Kotlin.
3. Hosting for the data download (raw GitHub at a pinned tag, or a mirror), and whether to download per exercise or all at once
   (294 MB full).
4. Whether a real-device performance check on a low-end phone is a gate before the tracks run.
