// The legacy QuickJsRuntime looks the bridge up with
// DynamicLibrary.process(). Under `flutter test` the bridge is only in the
// process after the test library (native/build/ or LIBQUICKJSC_TEST_PATH) has
// been opened, and only macOS opens it with global symbol visibility.
@TestOn('mac-os')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_engine/quickjs_engine.dart';

void main() {
  setUpAll(() {
    // Opens the test library so DynamicLibrary.process() can resolve it.
    QuickJsRuntime2().dispose();
  });

  test("executePendingJob runs promise jobs", () {
    // QuickJS-NG 0.16+ no longer exports its own API (JS_ExecutePendingJob)
    // from the bridge library; this goes through the bridge's wrapper.
    final runtime = QuickJsRuntime("legacy_test.js");
    runtime.evaluate("globalThis.done = 'no';"
        "Promise.resolve().then(() => { globalThis.done = 'yes'; });");
    expect(runtime.evaluate("globalThis.done").stringResult, "no");
    expect(runtime.executePendingJob(), 1);
    expect(runtime.evaluate("globalThis.done").stringResult, "yes");
    expect(runtime.executePendingJob(), 0);
  });
}
