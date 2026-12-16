## 1.7.0

### JavaScript engine: QuickJS-NG 0.18

**Changed**

- SVG `<script>` and SVGator JavaScript exports run on QuickJS-NG 0.18.0
  through `quickjs_engine` 0.3.0. Before, they ran on QuickJS-NG 0.14.0.
  Scripts can use newer JavaScript, such as explicit resource management
  (`using`, `DisposableStack`) and iterator helpers like `chunks` and
  `windows`. The engine also brings many memory-safety and conformance
  fixes ([#76](https://github.com/denisnadey/flutter_full_svg_support/pull/76)).
- A script can no longer catch an `InternalError` with `try`/`catch`: out
  of memory, "string too long", or `throw new InternalError(...)`. Such an
  error ends that script like any uncaught error; the SVG keeps rendering.

**Maintenance**

- Requires `quickjs_engine: ^0.3.0`. Its Dart API changes (`JSTag` values,
  BigInt results) don't touch `full_svg_flutter`'s API. See its
  [changelog](https://pub.dev/packages/quickjs_engine/changelog).

## 1.6.1

### Ready for Flutter 3.50

**Maintenance**

- The package no longer imports `package:flutter/material.dart`, which
  Flutter 3.47 deprecated in favor of `package:material_ui`. It only needs
  `package:flutter/widgets.dart`, so it keeps working when Material leaves
  the framework, with no new dependency and no change to the supported
  Flutter versions.
- The repository is developed on Flutter 3.50.3. The example app runs on
  current Flutter on every platform: it uses `package:material_ui`, Swift
  Package Manager instead of CocoaPods on iOS and macOS, built-in Kotlin with
  Android Gradle Plugin 9 on Android, and current Linux and Windows runners.
  CI tests the package on Flutter 3.50.3 and 3.38.1.
- The example's SVG Examples page no longer reports "ListTile background
  color or ink splashes may be invisible" on Flutter 3.47+, and its Path
  Morphing page no longer fails layout.
- The test suite now also runs against `xml` 7.2.0, which pub picks on
  Dart 3.14. The `xml: '>=6.3.0 <8.0.0'` constraint is unchanged.

## 1.6.0

### context-fill / context-stroke, CSS animations inside @media

**New**

- SVG 2 `context-fill` and `context-stroke` paint values. Inside a marker
  they take the fill or stroke of the shape that references the marker, so
  one arrowhead marker matches every line it ends. Inside `<use>` content
  they take the `<use>` element's paint. Colors (including `currentColor`)
  resolve on the context element; outside markers and `<use>` both keywords
  mean `none`, as in browsers. Previously they rendered black.

**Fixed**

- CSS animations declared inside `@media` blocks play again. Rules inside
  `@media` were dropped, so avatars from DiceBear and other generators that
  wrap their animations in `@media (prefers-reduced-motion: no-preference)`
  stayed still
  ([#71](https://github.com/denisnadey/flutter_full_svg_support/issues/71)).
  Rules inside `@media` now apply when the query matches. Media types and
  `prefers-reduced-motion` are evaluated: `reduce` matches when the platform
  asks for reduced motion (iOS Reduce Motion, Android "Remove animations").
  Queries on the widget size or `prefers-color-scheme` still don't match.
- `var()` and `calc()` now work in `animation` and `animation-*` values, for
  example `animation: spin calc(var(--speed, 1) * 3.8s) infinite`. Such a
  duration used to be read as 0 s, so the animation did not play. `calc()`
  can mix `s` and `ms`.
- `animation-*` declarations from different `<style>` rules for one element
  now combine like other CSS properties: a rule that only sets
  `animation-play-state` affects the animation declared by another rule,
  and when two rules both set `animation`, only the more specific (or later)
  one applies instead of both.
- `:has()` selectors check the element's descendants, children or siblings.
  `svg:has(.x)` used to match every `<svg>` whether or not `.x` existed,
  and commas inside `:has(.a, .b)` split the selector in two.
- CSS comments and statement at-rules such as `@import url(x.css);` no
  longer swallow the rule that follows them in `<style>`.

**Maintenance**

- Requires `quickjs_engine: ^0.2.0`. Strings that scripts build by
  concatenation now reach Dart instead of `null`, and whole numbers arrive
  as `int`. `full_svg_flutter` reads script results as strings or `num`, so
  SVG rendering is unchanged; apps that also call `quickjs_engine` directly
  should see its [changelog](https://pub.dev/packages/quickjs_engine/changelog).
- CI: the macOS native link job runs on `macos-15` (GitHub retired the
  `macos-14` image), and Swift Package Manager builds are also tested on
  Flutter 3.50.3.
- Thanks to [@rbozan](https://github.com/rbozan) for reporting
  [#71](https://github.com/denisnadey/flutter_full_svg_support/issues/71)
  with a complete SVG, and to [@Hedon-dev](https://github.com/Hedon-dev) for
  the `quickjs_engine` fixes in
  [#72](https://github.com/denisnadey/flutter_full_svg_support/pull/72).

## 1.5.4

### Web builds compile again

**Fixed**

- Apps that use `full_svg_flutter` build for the web again, with both
  `flutter build web` (dart2js) and `flutter build web --wasm`. Since the
  JavaScript bridge arrived in 1.1.0, `quickjs_engine` (which needs
  `dart:ffi`) was imported on every platform. Every web build failed with
  "Dart library 'dart:ffi' is not available on this platform", and pub.dev
  did not list Web as a supported platform
  ([#64](https://github.com/denisnadey/flutter_full_svg_support/pull/64)).
- The animation-duration clamp, used when the playback rate changes and by
  the DevTools adapter, no longer uses the 64-bit literal
  `0x7fffffffffffffff`. dart2js rejects that literal. Native behaviour is
  unchanged, because `double.round()` already saturates at the int64
  maximum.

**Changed**

- On the web, SVG `<script>` elements are skipped. This covers inline
  scripts, `<script src>` and inline `on*="…"` handlers. Everything else
  renders and animates as before: static content, SMIL, CSS animations and
  filters. An SVGator JS-export file shows its static markup. The first
  skip prints one console line, and every skip sends an `SvgTraceEvent`
  (category `js`, level `warning`) to `onTrace`. Native platforms still run
  scripts in QuickJS as before. Scripts are deliberately not run in the
  browser's own JavaScript engine: that would give SVG scripts the host
  page's origin (cookies, storage, DOM). See
  [doc/limitations.md](doc/limitations.md#web-platform).

**Docs**

- README, `doc/supported_features.md` and `doc/limitations.md` now describe
  what works on the web. Besides `<script>`, `@font-face` fonts in
  compressed WOFF/WOFF2 are not decoded on the web (text falls back to
  other fonts), and `file://` is unavailable.

**Maintenance**

- Requires `xml: >=6.3.0`. The parser uses `XmlNode.value`, which
  `xml` 6.3.0 introduced, so resolving an older 6.x release (for example
  with `flutter pub downgrade` or a pinned lockfile) failed to compile
  ([#61](https://github.com/denisnadey/flutter_full_svg_support/pull/61)).
- The example app's macOS deployment target is now 12.0, the minimum
  Xcode 27 accepts
  ([#63](https://github.com/denisnadey/flutter_full_svg_support/pull/63)).

## 1.5.3

### quickjs_engine 0.1.7: Linux builds

**Fixed**

- Apps that use `full_svg_flutter` build on Linux. The `quickjs_engine`
  Linux plugin header used `FLUTTER_PLUGIN_EXPORT` without defining it, so
  every Linux build failed with "'FLUTTER_PLUGIN_EXPORT' does not name a
  type"
  ([#57](https://github.com/denisnadey/flutter_full_svg_support/pull/57)).

**Maintenance**

- Requires `quickjs_engine: ^0.1.7`. See its
  [changelog](https://pub.dev/packages/quickjs_engine/changelog).
- Thanks to [@StillMisty](https://github.com/StillMisty) for diagnosing and
  fixing the Linux build in
  [#57](https://github.com/denisnadey/flutter_full_svg_support/pull/57), and
  to [@DaAppLab](https://github.com/DaAppLab) for confirming it.

## 1.5.2

### quickjs_engine 0.1.6: JavaScript on iOS, Swift Package Manager, and AGP 9

**Fixed**

- JavaScript-driven SVGs (SVGator exports and inline `<script>` run through
  the JS bridge) work on iOS with CocoaPods. The `quickjs_engine` 0.1.5 pod
  exported none of the QuickJS bridge functions, so every SVG with a
  `<script>` failed to initialize with "Failed to lookup symbol
  'jsNewRuntime'".
- Android apps on Android Gradle Plugin 9 build with built-in Kotlin:
  `quickjs_engine` no longer applies the Kotlin Gradle Plugin, which failed
  the AGP 9 build (or, with built-in Kotlin off, triggered Flutter's KGP
  warning)
  ([#52](https://github.com/denisnadey/flutter_full_svg_support/issues/52)).

**New**

- Swift Package Manager support on iOS and macOS: Flutter no longer falls
  back to CocoaPods because of `quickjs_engine`
  ([#55](https://github.com/denisnadey/flutter_full_svg_support/issues/55)).

**Maintenance**

- Requires `quickjs_engine: ^0.1.6`. See its
  [changelog](https://pub.dev/packages/quickjs_engine/changelog) for the
  details, including a Podfile workaround for apps that link pods
  statically.
- Thanks to [@sufiyansayyed](https://github.com/sufiyansayyed) for reporting
  the Android Gradle Plugin 9 issue and for the initial migration in
  [#53](https://github.com/denisnadey/flutter_full_svg_support/pull/53), and
  to [@DomingoMG](https://github.com/DomingoMG) for reporting the missing
  Swift Package Manager support.

## 1.5.1

### Percentage lengths, objectBoundingBox effects, and per-instance paced timing

**Fixed**

- Percentage lengths resolve against the correct viewport everywhere: basic
  shapes, `<use>` geometry and instance viewports, nested `<svg>` and
  `<foreignObject>`, text coordinates, mask regions, and hit testing, including
  a dimensionless root whose viewport is the embedding widget size.
- SMIL animations between mixed percentage and absolute values keep both units
  through interpolation, additive composition, and `calcMode="paced"` timing;
  gradient, pattern, text, stroke, and opacity consumers resolve the deferred
  value at render time, including `calcMode="discrete"` and `<set>` values.
- `clipPathUnits`, `maskUnits`, and `maskContentUnits` objectBoundingBox
  coordinate systems use the unpainted object bounds: stroke and other paint
  effects no longer inflate the bounding box, group children are mapped through
  their own transforms, `<use>` targets keep their x/y offset, and `<text>` /
  `<tspan>` targets contribute layout-derived bounds instead of being clipped
  out. Hit testing shares the same bounds for container, use, image, and text
  targets.
- Animated percentages on `<mask>` region attributes are bounding-box fractions
  under `maskUnits="objectBoundingBox"` and no longer ignore the animation in
  favor of the static attribute. Percentages inside clipPath and mask content
  stay viewport-relative, matching browsers, and keep their unit through
  interpolation instead of being stripped to a number.
- Animated percentages on the `<filter>` region (`x`, `y`, `width`, `height`)
  now take effect: bounding-box fractions under `filterUnits="objectBoundingBox"`
  and viewport lengths under `userSpaceOnUse`. The region was previously
  parsed once from the source and never re-read during animation.
- Animated percentages on a `<mask maskUnits="userSpaceOnUse">` region resolve
  against the viewport instead of being stripped to bare numbers.
- Percentage-aware paced animations inside shared `<symbol>` and `<svg>`
  content are evaluated per `<use>` instance viewport in painting and hit
  testing, with a per-viewport key-time cache that invalidates when the
  instance viewport changes.
- `<tref>` painted text is hit-testable at its painted glyph positions.
- The QuickJS engine asset path uses `packages/quickjs_engine` after the
  package rename.

**Maintenance**

- Hit testing refreshes viewport-dependent animation values before resolving
  geometry instead of reading the last painted state.
- Thanks to [@oierxjn](https://github.com/oierxjn) for the percentage-length
  stack ([#33](https://github.com/denisnadey/flutter_full_svg_support/pull/33),
  [#39](https://github.com/denisnadey/flutter_full_svg_support/pull/39),
  [#41](https://github.com/denisnadey/flutter_full_svg_support/pull/41),
  [#43](https://github.com/denisnadey/flutter_full_svg_support/pull/43)), the
  `tref` hit-testing fix
  ([#48](https://github.com/denisnadey/flutter_full_svg_support/pull/48)), and
  the text object-bounds fix
  ([#49](https://github.com/denisnadey/flutter_full_svg_support/pull/49)), and
  to [@remtrik](https://github.com/remtrik) for the QuickJS asset path fix
  ([#45](https://github.com/denisnadey/flutter_full_svg_support/pull/45)).

## 1.5.0

### FullSVG DevTools Inspector

**New**

- Added an official Flutter DevTools companion extension that discovers every
  live FullSVG renderer in a connected debug application.
- Added scalable, lazy SVG DOM inspection with stable per-document node IDs,
  raw and resolved attributes, animation descriptors, and runtime statistics.
- Added live animation controls for play, pause, restart, seeking, and playback
  rate using the renderer's existing deterministic timeline.
- Added transformed geometry highlighting for selected SVG nodes inside the
  running application without modifying document attributes.

**Developer tooling**

- Added a versioned, structured VM service-extension protocol with validated
  commands and machine-readable errors.
- Added weak-reference instance tracking with deterministic lifecycle cleanup
  and debug-only registration, preserving release behavior.
- Added reconnect handling for hot reload, hot restart, main-isolate changes,
  disposed instances, and applications without the runtime bridge.
- Added a four-renderer manual verification screen, runtime and extension test
  coverage, publishing documentation, and repeatable build/validation tooling.

## 1.4.4

### Universal macOS QuickJS bridge

**Fixed**

- Updated `quickjs_engine` to `^0.1.5`, so universal macOS applications ship
  working QuickJS bridge slices for both Apple Silicon and Intel.
- The prebuilt macOS bridge now uses the package's declared deployment target
  instead of inheriting the build host's SDK default.

**Maintenance**

- Added a clean macOS release-build workflow that verifies the committed and
  rebuilt universal dylib, the application executable, and the embedded bridge.
- Thanks to [@OrPudding](https://github.com/OrPudding) for contributing the fix
  in [#40](https://github.com/denisnadey/flutter_full_svg_support/pull/40).

## 1.4.3

### Windows plugin registration

**Fixed**

- Updated `quickjs_engine` to `^0.1.4`, fixing Windows builds that failed when
  Flutter's generated plugin registrant called the missing
  `QuickjsEnginePluginRegisterWithRegistrar` symbol.
- The Windows plugin now declares its exported C API class consistently and
  provides the canonical header expected by Flutter's generated registrant.

**Maintenance**

- Added a clean Windows release-build workflow that compiles and links a fresh
  Flutter application against the local `quickjs_engine` package.
- Thanks to [@dariyooo](https://github.com/dariyooo) for reporting the issue
  and contributing the manifest fix in
  [#36](https://github.com/denisnadey/flutter_full_svg_support/pull/36).

## 1.4.2

### Correct SourceGraphic filters for repeated use instances

**Fixed**

- Source-based diffuse lighting, specular lighting, and displacement filters
  now keep separate precomputed rasters for each rendered `<use>` instance, so
  inherited properties such as `fill` no longer leak between instances of the
  same definition.
- SourceGraphic precomputation now stays in the filter target's local
  coordinate space. Scaled, rotated, nested, and x/y-positioned `<use>` chains
  therefore use the same cache dimensions as paint-time filter lookup instead
  of silently falling back to the unfiltered graphic.

**Maintenance**

- Centralized the supported `<use>` target whitelist and recursion-depth limit
  across painting, hit testing, and asynchronous filter precomputation.
- Added pixel regressions for flat and nested use inheritance, transformed use
  chains, lighting, displacement, and distinct id-less filter targets.

## 1.4.1

### Android 16 KB page-size compatibility

**Fixed**

- Updated `quickjs_engine` to `^0.1.3`, which links its Android native library
  with 16 KB ELF `LOAD` segment alignment for compatibility with devices that
  use a 16 KB memory page size.
- Added release APK verification for native ELF segment alignment and 16 KB
  ZIP alignment to prevent regressions in Android packaging.

## 1.4.0

### Complete group filters and geometry-accurate transform origins

This minor release completes the filter pipeline for container elements,
shares real SVG geometry bounds with bounding-box-based transforms, and adds a
new multilingual public documentation set.

**New**

- Added complete public usage guides in English, Simplified Chinese, and Hindi,
  plus dedicated migration, supported-features, and limitations documents.
- Added focused pixel regressions for group filter composition and
  `transform-box: fill-box` behavior across complex SVG geometry.

**Changed**

- Leaf elements and groups now use one ordered filter-pass executor, including
  specialized turbulence, displacement, lighting, image, and inner-shadow
  passes.
- Filter sizing and bounding-box transform origins now share one fill-geometry
  resolver for paths, polygons, polylines, text, containers, and referenced
  `<use>` content, including `<symbol>`/`<svg>` viewport and `viewBox` mapping.
- Source-based displacement and lighting precomputation now uses rendered
  geometry instead of requiring explicit width and height attributes.

**Fixed**

- Group filters no longer drop ordinary passes around specialized passes.
- `FillPaint` and `StrokePaint` channel restrictions remain isolated through
  descendants and nested filters.
- Groups combining filters with masks, opacity, or clipping now preserve the
  correct compositing order.
- Explicit identity filters still apply their declared filter-region clip.
- `objectBoundingBox` filters now resolve real bounds for path, polygon,
  polyline, text, switch, symbol, and use geometry, including transformed and
  visibility-controlled descendants.
- `transform-origin` with `transform-box: fill-box` now rotates and scales
  paths, polygons, polylines, text, and positioned/referenced use elements
  around their actual fill bounds instead of a zero-sized fallback.
- Source-filter precompute caches now use stable per-node identities, avoiding
  collisions between same-size elements that share a filter.

**Maintenance**

- Fixed the Android arm64 release workflow for current GitHub-hosted Ubuntu
  runners by resolving `sdkmanager` through `ANDROID_SDK_ROOT`.

## 1.3.1

**Fixed**

- Updated `quickjs_engine` to `^0.1.2`, which fixes Android clean CI release
  builds failing at native CMake linking because the QuickJS bridge used
  `__android_log_print` without linking Android `liblog`.
- The `quickjs_engine` update also aligns Android plugin Java/Kotlin JVM
  target settings for clean release builds on modern Flutter/Gradle toolchains.

## 1.3.0

### Android packaging + dependency refresh

This release folds in the Android `CMakeLists.txt` fix that explicitly links the
`log` library on Android, which resolves NDK 27+ builds for the native QuickJS
bridge.

**Changed**

- Added Android-specific `log` library linking in
  `packages/quickjs_engine/native/CMakeLists.txt`.
- Updated the package metadata to the new minor release.
- Refreshed the public-facing README install examples to `^1.3.0`.

**Fixed**

- Android builds with newer NDK versions no longer fail on
  `__android_log_print` symbol resolution in the native bridge.

## 1.2.0

### One self-contained rendering engine 🎉

Static SVG rendering no longer depends on the `vector_graphics` package
family. Both static (`SvgPicture`) and animated (`FSvgPicture` /
`AnimatedSvgPicture`) SVGs are now rendered by this package's own
DOM-preserving engine — one consistent code path, fewer transitive
dependencies, and the full feature set (filters, masks, gradients, text)
available to static SVGs too. The public `SvgPicture` / `FSvgPicture` API is
unchanged, so this is a drop-in upgrade for the common case.

**Changed**

- Removed the dependencies on `vector_graphics`, `vector_graphics_compiler`,
  and `vector_graphics_codec`. They are no longer pulled into your app.
- `SvgPicture` is now rendered by the built-in engine instead of
  `vector_graphics`' `createCompatVectorGraphic`. The public `SvgPicture`
  API — every constructor, `SvgTheme`, `ColorMapper`, and all loaders — is
  unchanged.
- Types previously re-exported from `vector_graphics` are now owned by this
  package:
  - `BytesLoader` resolves the raw UTF-8 SVG source rather than a compiled
    binary vector format.
  - `PictureInfo` is now this package's own class (`picture` + `size`),
    produced by the new `renderSvgToPicture` helper.
  - `RenderingStrategy` is retained for source compatibility but is now a
    no-op hint.
- Removed precompiled `.vec` asset support (`AssetBytesLoader`) — it was a
  `vector_graphics_compiler` feature. SVGs are parsed directly at runtime
  and the decoded source is cached.
- `vg` / `VectorGraphicUtilities` are no longer exported. Use
  `renderSvgToPicture` to render an SVG to a `ui.Picture` / `ui.Image`.
- WOFF/WOFF2 font decoding for SVG `@font-face` rules now lives in
  the new standalone [`woff2`](https://pub.dev/packages/woff2)
  package (added as a dependency). Same code, lifted out so apps
  that don't render SVGs but do need WOFF/WOFF2 font loading can
  use it directly. `es_compression` moved from a direct dependency
  to a `dev_dependencies` entry used only by the test config.
  The `SvgFontLoader` typedef (re-exported from
  `lib/src/animation.dart`) is now an alias for `WoffSrcResolver`
  with the same signature — no source changes required for callers.

**New**

- `renderSvgToPicture(String svg, {Size?, SvgTheme?, ColorMapper?})` renders
  an SVG to a `PictureInfo` outside the widget tree.
- `SvgTheme` (`currentColor`, `font-size`) and `ColorMapper` (per-attribute
  color substitution) are now honored by the engine for both static and
  animated SVGs.
- `AnimatedSvgPicture` accepts `theme` and `colorMapper`.
- `BoxFit` / `alignment` are now honored for non-`contain` fits.
- `SvgPicture` without an explicit `width`/`height` lays out at its
  intrinsic size in unbounded contexts (rows, columns, scroll views).
- New demo assets: an animated Flutter logo (`assets/flutter_logo_animated.svg`)
  and a CSS `@keyframes` loader (`assets/demo_css.svg`).

**Fixed**

- Relaxed the `meta` dependency constraint from `^1.17.0` to `^1.16.0` so it
  no longer conflicts with the `meta` version pinned by the SDK's
  `flutter_test` (Flutter 3.32 ships `meta 1.16.0`), which previously made
  version resolution fail for projects that also use `flutter_test`.

**Migration**

For static SVGs no code change is required — `SvgPicture.asset` /
`.network` / `.string` / `.memory` / `.file` work exactly as before. If you
imported `vector_graphics` types directly, switch to the package's own
(`BytesLoader`, `PictureInfo`, `renderSvgToPicture`) exported from
`package:full_svg_flutter/full_svg_flutter.dart`.

## 1.1.1

Documentation fixes for the 1.1.0 release — no code changes.

- Updated supported-features table: `JavaScript inside SVG` row now reads ✅ Supported (linking to the JavaScript runtime section) instead of the stale ❌ from previous versions.
- Updated FAQ entry on SVGator: both SMIL/CSS and JS-export modes are documented as working now.
- Added a **Native dependencies** + **Building the native library from source** section to the README covering macOS / Linux / Windows toolchain prerequisites and when end users actually need to recompile.
- Rewrote [`doc/limitations.md`](doc/limitations.md) JavaScript section: spelled out which DOM APIs the polyfill covers and which still aren't supported (full HTML DOM, inline `onclick=` handlers, browser frameworks).
- Updated [`doc/supported_features.md`](doc/supported_features.md): JavaScript runtime is its own table now with the polyfill surface; removed the obsolete row from "Not supported".
- Quick-start version pins refreshed from 1.0.3 → 1.1.0.

## 1.1.0

### JavaScript runtime + SVGator support 🎉

This release ships an embedded JavaScript engine and a polyfilled SVG DOM, so animated SVGs that drive their animation through inline `<script>` blocks now render natively — no WebView, no conversion to SMIL.

- **SVGator JS-export files now render correctly.** Coffee Match Cut, Glowing Gummies, Basketball Boy, Skating Girls, Dog Character, Ramen Raccoon and similar SVGator-exported scenes play with their original player script attached. SMIL/CSS export is no longer required.
- **Embedded JavaScript engine.** [QuickJS-NG][qjsng] 0.14.0 (May 2026 release) ships inside the app on every platform — Android, iOS, macOS, Linux, Windows — via the new [`quickjs_engine`][qjs-engine-pkg] runtime package. The same JS engine on every target eliminates the JSC-vs-old-QuickJS divergence that plagued cross-platform JS-in-SVG.
- **SVG DOM polyfill.** `document.getElementById`, `Element.setAttribute`/`setAttributeNS`, `style` property proxy, virtual `createElementNS('svg', 'path')` with real `getTotalLength()` and `getPointAtLength(distance)` for arc-length-parameterized bezier interpolation, `requestAnimationFrame`, `addEventListener`, timers, `fetch`/XHR via Dart `http`, plus the rest of the surface SVGator and similar players touch.
- **Cubic-bezier path arc-length math.** Virtual `<path>` elements compute real arc length via 100-sample subdivision + cumulative table; `getPointAtLength` does a binary search across the table and linearly interpolates between samples. Cached per-path keyed by the `d` attribute. This is the keystone fix that gets SVGator's `Ft()` interpolator to produce correct points instead of `{x:0, y:0}` mid-segment.
- Custom JS animations also work — any inline `<script>` that walks the SVG via `getElementById` + `setAttribute` will animate, even if it's not from SVGator.

[qjsng]: https://github.com/quickjs-ng/quickjs
[qjs-engine-pkg]: https://pub.dev/packages/quickjs_engine

## 1.0.3

- Fix `<image>` aspect ratio: when only `width` or `height` is specified, the missing dimension is now computed proportionally from the image's intrinsic size. Previously, the raw pixel dimension was used, causing images placed with a single size attribute to shift position and appear at incorrect scale.
- Fix `background-color` clipping with `clipToViewBox=true`: the SVG root `background-color` style was drawn before the viewBox clip was applied, causing it to fill the entire widget instead of being bounded by the SVG viewport. It is now drawn inside the transformed and clipped canvas context, matching browser behaviour.
- Add `clipToViewBox` toggle (default `true`) to the example playground, so SVG content that overflows the viewBox boundary is clipped by default — matching how browsers display SVG files opened directly.
- Fix playground SVG proportions: preview width and height are now derived from the SVG `viewBox` aspect ratio instead of forcing a square container, so portrait or landscape SVGs display at correct proportions.

## 1.0.2

- Add native `file://` URI support for `<image>` elements: local files load via `dart:io` on all non-web platforms. Web stub returns null gracefully.
- Improve pub.dev package description and topics for animated SVG discoverability.
- Rewrite README: clear animated-SVG positioning, comparison table, migration guide, SVGator notes, FAQ, and supported-features matrix.
- Add `docs/` directory: migration guide, feature compatibility matrix, limitations, and SEO notes.
- Add marketing article drafts in `docs/marketing/`.

## 1.0.1

* Fix filter rendering on `<g>` groups: filters applied to `<g>` elements with no opacity or blend-mode were silently discarded. Now correctly opens a `saveLayer` with the filter, improving fidelity for SVGs that animate filter primitives on groups.
* Fix SMIL sandwich model for multiple animations targeting the same attribute: additive animations no longer double-stack when chained via `computeRawValue` + `applyAdditiveWithBase`.
* Add `clipToViewBox` option to `AnimatedSvgPicture` and `AnimatedSvgPainter`: opt-in strict viewBox clipping to match browser direct-URL rendering behaviour (defaults to `false` for backward compatibility).
* Widen `xml` dependency constraint from `^6.0.0` to `>=6.0.0 <8.0.0` to support xml 7.x.
* Fix deprecated `FontWeight.index` usage — replaced with `FontWeight.value`.

## 1.0.0

* Initial release of `full_svg_flutter` — a comprehensive SVG rendering library for Flutter.
