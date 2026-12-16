part of 'css_animations.dart';

List<CssKeyframes> _parseKeyframes(String cssText) {
  final keyframes = <CssKeyframes>[];

  // Regular expression for @keyframes with support for nested curly braces
  final keyframesRegex = RegExp(
    r'@keyframes\s+([\w-]+)\s*\{',
    multiLine: true,
    caseSensitive: false,
  );

  int pos = 0;
  while (pos < cssText.length) {
    final remainingText = cssText.substring(pos);
    final match = keyframesRegex.firstMatch(remainingText);
    if (match == null) break;

    final name = match.group(1)!.trim();
    final relativeStart = match.end;
    final start = pos + relativeStart;

    // Find the closing brace, accounting for nesting
    int depth = 1;
    int end = start;
    while (end < cssText.length && depth > 0) {
      if (cssText[end] == '{') depth++;
      if (cssText[end] == '}') depth--;
      end++;
    }

    if (depth == 0) {
      final body = cssText.substring(start, end - 1);
      final keyframeList = _parseKeyframeBody(body);
      keyframes.add(CssKeyframes(name: name, keyframes: keyframeList));
    }

    pos = end;
  }

  return keyframes;
}

List<CssSelectorRule> _parseSelectorRules(
  String cssText, {
  bool? reducedMotion,
}) {
  final rules = <CssSelectorRule>[];
  _collectSelectorRules(
    cssText.replaceAll(_cssCommentRegex, ' '),
    rules,
    reducedMotion: reducedMotion,
    depth: 0,
  );
  return rules;
}

final RegExp _cssCommentRegex = RegExp(r'/\*[\s\S]*?\*/');

/// Collects `selector { ... }` rules from [css] in source order.
///
/// Supported selectors: #id, .class, element, compound and combinator
/// selectors (see [_parseCssSelector]). Rules inside an `@media` block are
/// kept when its query matches (see [_mediaQueryListMatches]); every other
/// at-rule block (`@keyframes`, `@font-face`, `@supports`, ...) is skipped.
void _collectSelectorRules(
  String css,
  List<CssSelectorRule> rules, {
  required bool? reducedMotion,
  required int depth,
}) {
  int pos = 0;
  while (pos < css.length) {
    final braceOpen = css.indexOf('{', pos);
    if (braceOpen == -1) break;

    // A statement at-rule such as `@import url(x);` ends at its semicolon
    // and must not swallow the rule that follows it.
    final atPos = css.indexOf('@', pos);
    if (atPos != -1 && atPos < braceOpen) {
      final semicolon = css.indexOf(';', atPos);
      if (semicolon != -1 && semicolon < braceOpen) {
        pos = semicolon + 1;
        continue;
      }
    }

    final prelude = css.substring(pos, braceOpen).trim();

    // Find the matching closing brace, accounting for nesting.
    int nesting = 1;
    int braceClose = braceOpen + 1;
    while (braceClose < css.length) {
      final c = css[braceClose];
      if (c == '{') nesting++;
      if (c == '}' && --nesting == 0) break;
      braceClose++;
    }
    if (nesting != 0) break;

    final body = css.substring(braceOpen + 1, braceClose);
    pos = braceClose + 1;

    if (prelude.isEmpty) continue;

    if (prelude.startsWith('@')) {
      final media = RegExp(
        r'^@media\b(.*)$',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(prelude);
      if (media != null &&
          depth < 8 &&
          _mediaQueryListMatches(
            media.group(1)!,
            reducedMotion: reducedMotion,
          )) {
        _collectSelectorRules(
          body,
          rules,
          reducedMotion: reducedMotion,
          depth: depth + 1,
        );
      }
      continue;
    }

    final declarations = _parseProperties(body);
    if (declarations.isEmpty) continue;

    // Handle comma-separated multi-selectors: `#a, .b { ... }`. Commas inside
    // parentheses, as in `:has(.a, .b)`, do not separate selectors.
    for (final sel in _splitSelectorList(prelude)) {
      rules.add(CssSelectorRule(selector: sel, declarations: declarations));
    }
  }
}

/// Splits a selector list on top-level commas.
List<String> _splitSelectorList(String selectorList) {
  final result = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < selectorList.length; i++) {
    final c = selectorList[i];
    if (c == '(' || c == '[') depth++;
    if ((c == ')' || c == ']') && depth > 0) depth--;
    if (c == ',' && depth == 0) {
      result.add(selectorList.substring(start, i).trim());
      start = i + 1;
    }
  }
  result.add(selectorList.substring(start).trim());
  return result.where((s) => s.isNotEmpty).toList();
}

/// Parses the body of a @keyframes block
List<CssKeyframe> _parseKeyframeBody(String body) {
  final keyframes = <CssKeyframe>[];

  // Parse keyframe rules:
  //   0% { ... }, 16.666667% { ... }, from { ... }, to { ... }
  // and selector lists:
  //   0%, 50% { ... }
  final keyframeRegex = RegExp(
    r'((?:\d*\.?\d+%|from|to)(?:\s*,\s*(?:\d*\.?\d+%|from|to))*)\s*\{([^}]*)\}',
    multiLine: true,
    caseSensitive: false,
  );

  final matches = keyframeRegex.allMatches(body);

  for (final match in matches) {
    final selectorsStr = match.group(1)!;
    final propertiesStr = match.group(2)!;

    // Parse CSS properties
    final properties = _parseProperties(propertiesStr);

    // Extract per-keyframe animation-timing-function (not an animatable property)
    final perKeyframeTiming = properties.remove('animation-timing-function');

    final selectors = selectorsStr
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty);

    for (final selector in selectors) {
      // Convert offset to a number in range 0.0-1.0
      final offset = switch (selector) {
        'from' => 0.0,
        'to' => 1.0,
        _ => (double.tryParse(selector.replaceAll('%', '')) ?? 0.0) / 100.0,
      };

      keyframes.add(
        CssKeyframe(
          offset: offset,
          properties: Map<String, String>.from(properties),
          timingFunction: perKeyframeTiming,
        ),
      );
    }
  }

  // Sort by offset
  keyframes.sort((a, b) => a.offset.compareTo(b.offset));

  return keyframes;
}

/// Parses CSS properties from a string
Map<String, String> _parseProperties(String propertiesStr) {
  final properties = <String, String>{};

  // Split by ; and parse each property
  final lines = propertiesStr.split(';');

  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;

    final colonIndex = trimmed.indexOf(':');
    if (colonIndex == -1) continue;

    final name = trimmed.substring(0, colonIndex).trim();
    final value = trimmed.substring(colonIndex + 1).trim();

    if (name.isNotEmpty && value.isNotEmpty) {
      properties[name] = value;
    }
  }

  return properties;
}

/// Parses CSS properties and returns them as ordered list of (name, value) pairs.
///
/// This preserves declaration order which is important for proper cascade
/// resolution when shorthands and longhands interact.
List<(String, String)> _parsePropertiesOrdered(String propertiesStr) {
  final declarations = <(String, String)>[];

  final lines = propertiesStr.split(';');

  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;

    final colonIndex = trimmed.indexOf(':');
    if (colonIndex == -1) continue;

    final name = trimmed.substring(0, colonIndex).trim().toLowerCase();
    final value = trimmed.substring(colonIndex + 1).trim();

    if (name.isNotEmpty && value.isNotEmpty) {
      declarations.add((name, value));
    }
  }

  return declarations;
}

/// Parses CSS properties from string and expands shorthand properties.
///
/// This is the preferred function for parsing CSS that may contain
/// shorthand properties like font, margin, padding, animation, etc.
///
/// Per CSS cascade rules, when shorthand and longhand properties are declared
/// at the same specificity level, the later declaration wins. This function
/// preserves declaration order to ensure proper cascade behavior.
Map<String, String> _parsePropertiesWithShorthandExpansion(
  String propertiesStr,
) {
  final orderedDeclarations = _parsePropertiesOrdered(propertiesStr);
  return CssShorthandExpander.expandAllOrdered(orderedDeclarations);
}
