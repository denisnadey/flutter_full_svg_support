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

  group("BigInt", () {
    // QuickJS-NG tags BigInts that fit in 32 bits JS_TAG_SHORT_BIG_INT and
    // larger ones JS_TAG_BIG_INT.
    test("small values convert to Dart BigInt", () {
      expect(eval("10n"), BigInt.from(10));
      expect(eval("-7n"), BigInt.from(-7));
      expect(eval("0n"), BigInt.zero);
    });

    test("values beyond 64 bits convert exactly", () {
      expect(eval("2n ** 100n"), BigInt.two.pow(100));
      expect(eval("-(2n ** 70n) - 1n"), -BigInt.two.pow(70) - BigInt.one);
    });

    test("convert inside objects and arrays", () {
      final map = eval("({a: [1n, 2n ** 64n]})") as Map;
      expect(map["a"], [BigInt.one, BigInt.two.pow(64)]);
    });
  });

  group("engine", () {
    // Guards against testing a stale bridge: these exist since QuickJS-NG
    // 0.15 (explicit resource management) and 0.16 (iterator chunking).
    test("supports `using` and iterator chunking", () {
      expect(
        eval("""
          const log = [];
          {
            using r = { [Symbol.dispose]() { log.push('disposed'); } };
            log.push('body');
          }
          log.concat([...[1, 2, 3].values().chunks(2)].map(String))
        """),
        ['body', 'disposed', '1,2', '3'],
      );
    });
  });
}
