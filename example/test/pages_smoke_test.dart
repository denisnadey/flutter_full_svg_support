// Opens every page of the example app at a desktop size and fails on any
// framework error (layout overflows, unbounded constraints, assertions such
// as Flutter 3.47's "ListTile background color or ink splashes may be
// invisible"). Run from example/: flutter test test/pages_smoke_test.dart
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_svg_example/l10n/app_localizations.dart';
import 'package:flutter_svg_example/main.dart' show appState;
import 'package:flutter_svg_example/pages/astronaut_helmet_page.dart';
import 'package:flutter_svg_example/pages/controller_demo_page.dart';
import 'package:flutter_svg_example/pages/custom_svg_viewer_page.dart';
import 'package:flutter_svg_example/pages/devtools_inspector_page.dart';
import 'package:flutter_svg_example/pages/examples_page.dart';
import 'package:flutter_svg_example/pages/gallery_page.dart';
import 'package:flutter_svg_example/pages/helmet_demo_page.dart';
import 'package:flutter_svg_example/pages/home_page.dart';
import 'package:flutter_svg_example/pages/js_demo_page.dart';
import 'package:flutter_svg_example/pages/metrics_demo_page.dart';
import 'package:flutter_svg_example/pages/path_morphing_page.dart';
import 'package:flutter_svg_example/pages/svgator_demo_page.dart';
import 'package:flutter_svg_example/pages/unified_examples_page.dart';
import 'package:flutter_svg_example/pages/w3c_playground_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pages = <String, Widget Function()>{
    'Home': () => const HomePage(),
    'SVG Examples': () => ExamplesPage(state: appState),
    'Unified examples': () => const UnifiedExamplesPage(),
    'Animation Gallery': () => const GalleryPage(),
    'Controller Demo': () => const ControllerDemoPage(),
    'SVG Playground': () => const CustomSvgViewerPage(),
    'FullSVG DevTools': () => const DevToolsInspectorPage(),
    'Coins demo': () => const CoinsDemoPage(),
    'Astronaut Helmet': () => const AstronautHelmetPage(),
    'JS Bridge': () => const JsDemoPage(),
    'Metrics': () => const MetricsDemoPage(),
    'Path Morphing': () => const PathMorphingPage(),
    'SVGator Animation': () => const SvgatorDemoPage(),
    'W3C Playground': () => const W3cPlaygroundPage(),
  };

  for (final MapEntry(key: name, value: buildPage) in pages.entries) {
    testWidgets('$name opens without framework errors', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final errors = <String>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) =>
          errors.add(details.exceptionAsString().split('\n').first);
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: buildPage(),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      } finally {
        FlutterError.onError = previousOnError;
      }

      expect(errors.toSet(), isEmpty, reason: '$name reported errors');

      // Dispose the page so its timers and animations stop.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
