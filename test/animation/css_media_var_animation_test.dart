import 'package:flutter_test/flutter_test.dart';
import 'package:full_svg_flutter/src/animation/css_animations.dart';
import 'package:full_svg_flutter/src/animation/smil/smil_animation.dart';
import 'package:full_svg_flutter/src/animation/smil/smil_parser.dart';
import 'package:full_svg_flutter/src/animation/svg_parser.dart';

/// Shape of the DiceBear "Clay" avatar from
/// https://github.com/denisnadey/flutter_full_svg_support/issues/71:
/// animations declared inside `@media (prefers-reduced-motion: ...)`, with
/// durations computed from custom properties set by `svg:has(...)`.
const _diceBearSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
  <defs>
    <g id="eyes">
      <g class="dbcl-ep"><circle cx="12" cy="11" r="2" fill="#120e17"/></g>
    </g>
    <g id="body">
      <g class="dbcl-t"><path d="M16 30v-8" stroke="#d99277"/></g>
      <use href="#eyes"/>
    </g>
    <g id="animation-slow">
      <g class="dbcl-slow"/>
      <style>
        svg:has(.dbcl-slow) {
          --dbcl-t: 1.15;
          --dbcl-p: running
        }

        @media (prefers-reduced-motion: no-preference) {
          @keyframes dbclSquash {
            0%, 100% { transform: scale(1, 1) }
            50% { transform: scale(1.015, .955) }
          }
          @keyframes dbclPeek {
            0%, 100% { transform: translate(0, 0) }
            30% { transform: translate(.5px, -.8px) }
          }
          @keyframes dbclJiggle {
            0%, 100% { transform: rotate(0deg) }
            50% { transform: rotate(3.5deg) }
          }
          .dbcl-c {
            transform-box: fill-box;
            transform-origin: 50% 100%;
            animation: dbclSquash calc(var(--dbcl-t, 1)*3.8s) ease-in-out infinite
          }
          .dbcl-ep {
            animation: dbclPeek calc(var(--dbcl-t, 1)*4.6s) ease-in-out infinite
          }
          .dbcl-t {
            animation: dbclJiggle calc(var(--dbcl-t, 1)*5.2s) ease-in-out infinite
          }
          .dbcl-c,
          .dbcl-ep,
          .dbcl-t {
            animation-play-state: var(--dbcl-p, paused)
          }
        }
      </style>
    </g>
  </defs>
  <g class="dbcl-c"><use href="#body"/></g>
  <use href="#animation-slow"/>
</svg>
''';

List<SmilAnimation> _animationsOf(String svg) =>
    SmilParser.parseAnimations(SvgParser.parse(svg));

SmilAnimation _animationFor(List<SmilAnimation> animations, String cls) =>
    animations.singleWhere((a) => a.targetNode.className == cls);

Duration _ms(int ms) => Duration(milliseconds: ms);

void main() {
  group('issue #71: DiceBear animations', () {
    test('rules inside a matching @media block animate', () {
      final animations = _animationsOf(_diceBearSvg);

      expect(animations.map((a) => a.targetNode.className).toSet(), {
        'dbcl-c',
        'dbcl-ep',
        'dbcl-t',
      });
      for (final animation in animations) {
        expect(animation.attributeName, 'transform');
        expect(animation.repeatCount, double.infinity);
        expect(animation.isPaused, isFalse);
      }
    });

    test('durations use the custom property set through svg:has()', () {
      final animations = _animationsOf(_diceBearSvg);

      // 1.15 × 3.8s, 1.15 × 4.6s and 1.15 × 5.2s, as in browsers.
      expect(
        _animationFor(animations, 'dbcl-c').dur.inMilliseconds,
        closeTo(4370, 1),
      );
      expect(
        _animationFor(animations, 'dbcl-ep').dur.inMilliseconds,
        closeTo(5290, 1),
      );
      expect(
        _animationFor(animations, 'dbcl-t').dur.inMilliseconds,
        closeTo(5980, 1),
      );
    });

    test('without the svg:has() subject, var() fallbacks apply', () {
      final animations = _animationsOf(
        _diceBearSvg.replaceFirst('<g class="dbcl-slow"/>', ''),
      );

      // --dbcl-t falls back to 1 and --dbcl-p to paused.
      final squash = _animationFor(animations, 'dbcl-c');
      expect(squash.dur.inMilliseconds, closeTo(3800, 1));
      expect(squash.isPaused, isTrue);
    });
  });

  group('@media in <style>', () {
    const css = '''
      .a { fill: red }
      @media (prefers-reduced-motion: no-preference) {
        .b { animation: spin 1s }
      }
      @media (prefers-reduced-motion: reduce) {
        .c { animation: none }
      }
      @media (prefers-color-scheme: dark) {
        .d { fill: white }
      }
      .e { fill: blue }
    ''';

    List<String> selectors({required bool reducedMotion}) =>
        CssParser.parseSelectorRules(
          css,
          reducedMotion: reducedMotion,
        ).map((r) => r.selector).toList();

    test('keeps rules whose query matches, in source order', () {
      expect(selectors(reducedMotion: false), ['.a', '.b', '.e']);
    });

    test('follows the reduced-motion preference', () {
      expect(selectors(reducedMotion: true), ['.a', '.c', '.e']);
    });

    test('evaluates media types, not, only, and, or and lists', () {
      bool matches(String query, {bool reduce = false}) =>
          CssParser.mediaQueryMatches(query, reducedMotion: reduce);

      expect(matches(''), isTrue);
      expect(matches('all'), isTrue);
      expect(matches('screen'), isTrue);
      expect(matches('print'), isFalse);
      expect(matches('not print'), isTrue);
      expect(
        matches('only screen and (prefers-reduced-motion: no-preference)'),
        isTrue,
      );
      expect(
        matches(
          'screen and (prefers-reduced-motion: no-preference)',
          reduce: true,
        ),
        isFalse,
      );
      expect(matches('not all and (prefers-reduced-motion: reduce)'), isTrue);
      expect(matches('not (prefers-reduced-motion: reduce)'), isTrue);
      expect(matches('(prefers-reduced-motion)'), isFalse);
      expect(matches('(prefers-reduced-motion)', reduce: true), isTrue);
      expect(
        matches('(prefers-reduced-motion: no-preference) or (min-width: 1px)'),
        isTrue,
      );
      expect(matches('print, (prefers-reduced-motion: no-preference)'), isTrue);
      expect(
        matches('PRINT and (prefers-reduced-motion: no-preference)'),
        isFalse,
      );
      // Features that depend on the widget size or theme are not evaluated.
      expect(matches('(prefers-color-scheme: dark)'), isFalse);
      expect(matches('(min-width: 400px)'), isFalse);
      expect(matches('not (prefers-color-scheme: dark)'), isFalse);
    });

    test('handles nested @media, comments and statement at-rules', () {
      final rules = CssParser.parseSelectorRules('''
        @import url("x.css");
        /* a comment { with braces } */
        .a { fill: red }
        @media screen {
          @media (prefers-reduced-motion: no-preference) {
            .b { fill: blue }
          }
        }
      ''', reducedMotion: false);

      expect(rules.map((r) => r.selector), ['.a', '.b']);
    });
  });

  group(':has()', () {
    test('matches only when a descendant matches', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>
            @keyframes k { to { opacity: 0 } }
            g:has(.x) { animation: k 2s }
            g:has(.missing) { animation: k 5s }
          </style>
          <g id="with"><rect class="x" width="1" height="1"/></g>
          <g id="without"><rect width="1" height="1"/></g>
        </svg>
      ''');

      expect(animations, hasLength(1));
      expect(animations.single.targetNode.id, 'with');
      expect(animations.single.dur, const Duration(seconds: 2));
    });

    test('supports child, sibling and list arguments', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>
            @keyframes k { to { opacity: 0 } }
            #a:has(> .x) { animation: k 1s }
            #b:has(> .x) { animation: k 1s }
            #c:has(+ .x) { animation: k 1s }
            #d:has(.nope, .y) { animation: k 1s }
          </style>
          <g id="a"><rect class="x"/></g>
          <g id="b"><g><rect class="x"/></g></g>
          <g id="c"/>
          <rect class="x"/>
          <g id="d"><rect class="y"/></g>
        </svg>
      ''');

      expect(animations.map((a) => a.targetNode.id).toSet(), {'a', 'c', 'd'});
    });
  });

  group('animation-* cascade', () {
    test('a separate rule can pause an animation', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>
            @keyframes k { to { opacity: 0 } }
            .a { animation: k 1s }
            .a { animation-play-state: paused }
          </style>
          <rect class="a" width="1" height="1"/>
        </svg>
      ''');

      expect(animations.single.isPaused, isTrue);
    });

    test('the more specific rule wins over a later one', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>
            @keyframes k1 { to { opacity: 0 } }
            @keyframes k2 { to { opacity: 0.5 } }
            #r { animation: k1 3s }
            .a { animation: k2 1s }
          </style>
          <rect id="r" class="a" width="1" height="1"/>
        </svg>
      ''');

      expect(animations, hasLength(1));
      expect(animations.single.dur, const Duration(seconds: 3));
    });
  });

  group('var() and calc() in animation values', () {
    test('resolve in inline style', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>@keyframes k { to { opacity: 0 } }</style>
          <g style="--d: 2s">
            <rect style="animation: k var(--d) linear infinite" width="1"/>
          </g>
        </svg>
      ''');

      expect(animations.single.dur, const Duration(seconds: 2));
      expect(animations.single.repeatCount, double.infinity);
    });

    test('calc() mixes seconds and milliseconds', () {
      final animations = _animationsOf('''
        <svg xmlns="http://www.w3.org/2000/svg">
          <style>
            @keyframes k { to { opacity: 0 } }
            .a {
              animation: k calc(500ms * 2 + 0.5s) linear calc(1s / 4) both
            }
          </style>
          <rect class="a" width="1" height="1"/>
        </svg>
      ''');

      final animation = animations.single;
      expect(animation.dur, _ms(1500));
      expect(animation.begin, _ms(250));
    });
  });
}
