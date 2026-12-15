// Runs against the native bridge built by `sh tool/build_native.sh`
// (native/build/), or the library named by LIBQUICKJSC_TEST_PATH.
import 'package:flutter_test/flutter_test.dart';
import 'package:quickjs_engine/quickjs_engine.dart';

void main() {
  late QuickJsRuntime2 runtime;
  setUp(() => runtime = QuickJsRuntime2());
  tearDown(() => runtime.dispose());

  dynamic eval(String js) {
    final result = runtime.evaluate(js);
    expect(result.isError, isFalse, reason: result.stringResult);
    return result.rawResult;
  }

  group("strings built by concatenation (QuickJS-NG ropes)", () {
    test("convert at the top level", () {
      expect(eval("'a' + 'b'.repeat(5000)"), hasLength(5001));
    });

    test("convert inside objects and arrays", () {
      final map = eval("({d: 'x'.repeat(3000) + 'y'.repeat(3000), "
          "l: ['p' + 'q'.repeat(3000)]})") as Map;
      expect(map["d"], hasLength(6000));
      expect((map["l"] as List).single, hasLength(3001));
    });
  });

  group("numbers", () {
    test("whole numbers from JSON.parse convert to int", () {
      final list = eval("JSON.parse('[1,2,255,-3]')") as List;
      expect(list, [1, 2, 255, -3]);
      expect(list, everyElement(isA<int>()));
    });

    test("fractional numbers stay double", () {
      expect(eval("JSON.parse('[1.5]')"), [1.5]);
      expect(eval("0.1 + 0.2"), isA<double>());
    });

    test("NaN, Infinity and numbers beyond 2^53 stay double", () {
      expect(eval("NaN"), isNaN);
      expect(eval("Infinity"), double.infinity);
      expect(eval("JSON.parse('1e300')"), isA<double>());
    });
  });
}
