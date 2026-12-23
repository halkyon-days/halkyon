# Others' plugins, patched

Plugins whose latest release needs a change for Halkyon, each taken from here by the
root `pubspec.yaml` through `dependency_overrides`. Each folder is the release from
pub.dev as it was (its `example/`, `test/` and lint options left out), under its own
licence, but for what this file names.

**An Android plugin**, `keyboard_height_plugin`, whose latest release still applies the Kotlin Gradle plugin itself,
which Flutter warns will fail builds once Kotlin is built into the Android Gradle
plugin (`android.builtInKotlin=true`, which every Halkyon app sets since 4 Nov 2026):
`android/build.gradle` changed as
[Flutter's guide for plugin authors](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-plugin-authors)
has it: `apply plugin: 'kotlin-android'`, the Kotlin Gradle plugin's classpath, the
`kotlinOptions` block and the explicit `kotlin-stdlib` dropped, a `kotlin {
compilerOptions { jvmTarget } }` block added with the same JVM target.

**`package_info_plus`**, every app's version: its web half finds `version.json` beside
the page through the page's origin, which Dart's `Uri.origin` refuses for any scheme
but http and https; it special-cases Chromium's `chrome-extension:` alone, so it throws
before the first frame in Firefox's extension pages, where Halkyon's reading companion
runs (Halkyon's ADR 0047). In `lib/src/package_info_plus_web.dart`, `moz-extension:` is
taken as `chrome-extension:` is.

**`vector_map_tiles`**, Train's maps (`vector_tiles` in Train's `map_tiles.dart`): its
raster mode renders each tile through Flutter's `ImageCache`, which hands one pending
load to every tile asking for it, and cancels that load once the tile that started it
goes (flutter_map's `cancelLoading`), as it does while zooming; a load its tile queue
gives up (the oldest past 100 waiting, or one another request joined, carrying that
request's cancellation) ends the same way. The release then evicts the entry and leaves
its stream unresolved, so a tile still waiting for it stays dark until the map drops it:
blocks of the map dark for seconds after zooming (found 20 Nov 2026 on a phone). In
`lib/src/raster/future_tile_provider.dart`, a load ending in `CancellationException`
starts again while its stream still has a listener (`_start`, `stillWanted`), which
evicting leaves only where a tile waits; tested in Train's
`test/feature/map/tile_cancellation_test.dart`. Its `gallery/`, the README's pictures
and `analysis_options.yaml` are left out with its `example/` and `test/`.

| Package | Release | Licence | Used by |
|---|---|---|---|
| `keyboard_height_plugin` | 0.3.0 | BSD-3-Clause | `appflowy_editor` (`halkyon_editor`, Learn's notes) |
| `package_info_plus` | 10.2.2 | BSD-3-Clause | every app (its version) |
| `vector_map_tiles` | 9.0.0-beta.13 | BSD-3-Clause | Train (its maps) |
