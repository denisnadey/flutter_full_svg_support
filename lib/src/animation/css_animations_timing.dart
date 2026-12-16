part of 'css_animations.dart';

CssAnimation? _parseAnimation(String animationValue) {
  final parts = _tokenizeAnimationShorthand(animationValue.trim());
  if (parts.isEmpty) return null;

  String name = parts[0];
  Duration duration = const Duration(seconds: 1);
  String timingFunction = 'ease';
  Duration delay = Duration.zero;
  double iterationCount = 1.0;
  String direction = 'normal';
  String fillMode = 'none';
  String playState = 'running';

  bool durationFound = false;

  // Parse the remaining parts
  for (int i = 1; i < parts.length; i++) {
    final part = parts[i];

    // Duration (e.g. "2s", "500ms") - first time value encountered
    final parsedTime = _parseTimeToken(part);
    if (parsedTime != null && !durationFound) {
      duration = parsedTime;
      durationFound = true;
      continue;
    }

    // Timing function
    if (_isTimingFunction(part)) {
      timingFunction = part;
      continue;
    }

    // Delay - second time value encountered (after duration)
    if (parsedTime != null) {
      delay = parsedTime;
      continue;
    }

    // Play state
    if (part == 'running' || part == 'paused') {
      playState = part;
      continue;
    }

    // Iteration count
    if (part == 'infinite') {
      iterationCount = double.infinity;
      continue;
    } else {
      final count = double.tryParse(part);
      if (count != null) {
        iterationCount = count;
        continue;
      }
    }

    // Direction
    if ([
      'normal',
      'reverse',
      'alternate',
      'alternate-reverse',
    ].contains(part)) {
      direction = part;
      continue;
    }

    // Fill mode
    if (['none', 'forwards', 'backwards', 'both'].contains(part)) {
      fillMode = part;
      continue;
    }
  }

  return CssAnimation(
    name: name,
    duration: duration,
    timingFunction: timingFunction,
    delay: delay,
    iterationCount: iterationCount,
    direction: direction,
    fillMode: fillMode,
    playState: playState,
  );
}

/// Checks whether the string is a timing function
bool _isTimingFunction(String value) {
  final normalized = value.toLowerCase().trim();
  return [
        'ease',
        'linear',
        'ease-in',
        'ease-out',
        'ease-in-out',
        'step-start',
        'step-end',
      ].contains(normalized) ||
      (normalized.startsWith('cubic-bezier(') && normalized.endsWith(')')) ||
      (normalized.startsWith('steps(') && normalized.endsWith(')'));
}

CssAnimation? _parseAnimationFromStyle(String styleText) {
  // Use ordered parsing to respect cascade order
  final orderedDeclarations = _parsePropertiesOrdered(styleText);
  final expandedProperties = CssShorthandExpander.expandAllOrdered(
    orderedDeclarations,
  );

  // Get animation properties from expanded map
  // This handles both:
  // 1. animation shorthand that was expanded to longhands
  // 2. Individual animation-* properties that may override shorthand values
  String? animationName = expandedProperties['animation-name'];
  String? animationDuration = expandedProperties['animation-duration'];
  String? animationTimingFunction =
      expandedProperties['animation-timing-function'];
  String? animationDelay = expandedProperties['animation-delay'];
  String? animationIterationCount =
      expandedProperties['animation-iteration-count'];
  String? animationDirection = expandedProperties['animation-direction'];
  String? animationFillMode = expandedProperties['animation-fill-mode'];
  String? animationPlayState = expandedProperties['animation-play-state'];

  // If no animation name, nothing to do
  if (animationName == null || animationName == 'none') {
    return null;
  }

  // Parse duration
  Duration duration = const Duration(seconds: 1);
  if (animationDuration != null && animationDuration != '0s') {
    final parsed = _parseDurationString(animationDuration);
    if (parsed != null) duration = parsed;
  }

  // Parse delay (supports negative values)
  Duration delay = Duration.zero;
  if (animationDelay != null) {
    final parsed = _parseDurationString(animationDelay);
    if (parsed != null) delay = parsed;
  }

  // Parse iteration count
  double iterationCount = 1.0;
  if (animationIterationCount != null) {
    if (animationIterationCount == 'infinite') {
      iterationCount = double.infinity;
    } else {
      iterationCount = double.tryParse(animationIterationCount) ?? 1.0;
    }
  }

  return CssAnimation(
    name: animationName,
    duration: duration,
    timingFunction: animationTimingFunction ?? 'ease',
    delay: delay,
    iterationCount: iterationCount,
    direction: animationDirection ?? 'normal',
    fillMode: animationFillMode ?? 'none',
    playState: animationPlayState ?? 'running',
  );
}

/// Parse comma-separated animation values into multiple CssAnimation objects
List<CssAnimation> _parseMultipleAnimations(String animationValue) {
  final animations = <CssAnimation>[];
  final rawAnimations = _splitAnimationValues(animationValue);

  for (final raw in rawAnimations) {
    final animation = _parseAnimation(raw.trim());
    if (animation != null) {
      animations.add(animation);
    }
  }

  return animations;
}

/// Split comma-separated animation values, respecting parentheses
List<String> _splitAnimationValues(String value) {
  final result = <String>[];
  final buffer = StringBuffer();
  int parenDepth = 0;

  for (int i = 0; i < value.length; i++) {
    final char = value[i];
    if (char == '(') {
      parenDepth++;
      buffer.write(char);
    } else if (char == ')') {
      parenDepth--;
      buffer.write(char);
    } else if (char == ',' && parenDepth == 0) {
      final trimmed = buffer.toString().trim();
      if (trimmed.isNotEmpty) {
        result.add(trimmed);
      }
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }

  final remaining = buffer.toString().trim();
  if (remaining.isNotEmpty) {
    result.add(remaining);
  }

  return result;
}

/// Parse duration string that may be negative (e.g., "-0.5s", "500ms", "-100ms")
Duration? _parseDurationString(String durationStr) {
  final str = durationStr.trim();
  if (str.endsWith('ms')) {
    final ms = double.tryParse(str.replaceAll('ms', ''));
    if (ms != null) return Duration(microseconds: (ms * 1000).toInt());
  } else if (str.endsWith('s')) {
    final seconds = double.tryParse(str.replaceAll('s', ''));
    if (seconds != null) {
      return Duration(microseconds: (seconds * 1000000).toInt());
    }
  }
  return null;
}

Duration? _parseTimeToken(String token) {
  final match = RegExp(
    r'^([+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)\s*(ms|s)$',
    caseSensitive: false,
  ).firstMatch(token.trim());
  if (match == null) {
    return null;
  }

  final value = double.tryParse(match.group(1) ?? '');
  final unit = (match.group(2) ?? '').toLowerCase();
  if (value == null) {
    return null;
  }

  if (unit == 'ms') {
    return Duration(milliseconds: value.toInt());
  }
  return Duration(milliseconds: (value * 1000).toInt());
}

List<String> _tokenizeAnimationShorthand(String input) {
  final tokens = <String>[];
  final buffer = StringBuffer();
  int parenthesesDepth = 0;

  for (int i = 0; i < input.length; i++) {
    final char = input[i];
    if (char == '(') {
      parenthesesDepth++;
      buffer.write(char);
      continue;
    }
    if (char == ')') {
      if (parenthesesDepth > 0) {
        parenthesesDepth--;
      }
      buffer.write(char);
      continue;
    }

    final isWhitespace = char.trim().isEmpty;
    if (isWhitespace && parenthesesDepth == 0) {
      if (buffer.isNotEmpty) {
        tokens.add(buffer.toString());
        buffer.clear();
      }
      continue;
    }

    buffer.write(char);
  }

  if (buffer.isNotEmpty) {
    tokens.add(buffer.toString());
  }

  return tokens;
}

/// Parse multiple animations from style attribute or style string.
///
/// This handles both the animation shorthand and individual animation-*
/// properties, respecting CSS cascade order (later declarations win).
List<CssAnimation> _parseMultipleAnimationsFromStyle(String styleText) {
  // Use ordered parsing to respect cascade order
  final orderedDeclarations = _parsePropertiesOrdered(styleText);
  final expandedProperties = CssShorthandExpander.expandAllOrdered(
    orderedDeclarations,
  );

  // Get animation name(s) - determines how many animations we have
  final animationName = expandedProperties['animation-name'];
  if (animationName == null || animationName == 'none') {
    return [];
  }

  // Split animation names by comma
  final names = _splitAnimationValues(animationName);
  if (names.isEmpty) {
    return [];
  }

  // Get other animation properties
  final durationStr = expandedProperties['animation-duration'] ?? '0s';
  final timingStr = expandedProperties['animation-timing-function'] ?? 'ease';
  final delayStr = expandedProperties['animation-delay'] ?? '0s';
  final iterationStr = expandedProperties['animation-iteration-count'] ?? '1';
  final directionStr = expandedProperties['animation-direction'] ?? 'normal';
  final fillModeStr = expandedProperties['animation-fill-mode'] ?? 'none';
  final playStateStr = expandedProperties['animation-play-state'] ?? 'running';

  // Split each property by comma to match animation count
  final durations = _splitAnimationValues(durationStr);
  final timings = _splitAnimationValues(timingStr);
  final delays = _splitAnimationValues(delayStr);
  final iterations = _splitAnimationValues(iterationStr);
  final directions = _splitAnimationValues(directionStr);
  final fillModes = _splitAnimationValues(fillModeStr);
  final playStates = _splitAnimationValues(playStateStr);

  final animations = <CssAnimation>[];

  for (int i = 0; i < names.length; i++) {
    final name = names[i].trim();
    if (name.isEmpty || name == 'none') continue;

    // Use modulo to cycle through values if fewer than animation count
    final durationVal = durations.isNotEmpty
        ? durations[i % durations.length].trim()
        : '0s';
    final timingVal = timings.isNotEmpty
        ? timings[i % timings.length].trim()
        : 'ease';
    final delayVal = delays.isNotEmpty
        ? delays[i % delays.length].trim()
        : '0s';
    final iterationVal = iterations.isNotEmpty
        ? iterations[i % iterations.length].trim()
        : '1';
    final directionVal = directions.isNotEmpty
        ? directions[i % directions.length].trim()
        : 'normal';
    final fillModeVal = fillModes.isNotEmpty
        ? fillModes[i % fillModes.length].trim()
        : 'none';
    final playStateVal = playStates.isNotEmpty
        ? playStates[i % playStates.length].trim()
        : 'running';

    // Parse duration
    final duration =
        _parseDurationString(durationVal) ?? const Duration(seconds: 1);
    final delay = _parseDurationString(delayVal) ?? Duration.zero;

    double iterationCount = 1.0;
    if (iterationVal == 'infinite') {
      iterationCount = double.infinity;
    } else {
      iterationCount = double.tryParse(iterationVal) ?? 1.0;
    }

    animations.add(
      CssAnimation(
        name: name,
        duration: duration,
        timingFunction: timingVal,
        delay: delay,
        iterationCount: iterationCount,
        direction: directionVal,
        fillMode: fillModeVal,
        playState: playStateVal,
      ),
    );
  }

  return animations;
}

/// Parse CSS transition property
CssTransition? _parseTransition(String transitionValue) {
  final parts = _tokenizeAnimationShorthand(transitionValue.trim());
  if (parts.isEmpty) return null;

  String property = 'all';
  Duration duration = Duration.zero;
  String timingFunction = 'ease';
  Duration delay = Duration.zero;
  bool durationFound = false;

  for (final part in parts) {
    final parsedTime = _parseTimeToken(part);
    if (parsedTime != null && !durationFound) {
      duration = parsedTime;
      durationFound = true;
      continue;
    }

    if (parsedTime != null) {
      delay = parsedTime;
      continue;
    }

    if (_isTimingFunction(part)) {
      timingFunction = part;
      continue;
    }

    // Property name (first non-time, non-timing-function value)
    if (!['all', 'none'].contains(part.toLowerCase()) &&
        !_isTimingFunction(part)) {
      property = part;
    } else if (part.toLowerCase() == 'all' || part.toLowerCase() == 'none') {
      property = part.toLowerCase();
    }
  }

  return CssTransition(
    property: property,
    duration: duration,
    timingFunction: timingFunction,
    delay: delay,
  );
}

/// Parse multiple CSS transitions from style string
List<CssTransition> _parseTransitionsFromStyle(String styleText) {
  final properties = _parseProperties(styleText);
  final transitionValue = properties['transition'];

  if (transitionValue != null) {
    final transitions = <CssTransition>[];
    final rawTransitions = _splitAnimationValues(transitionValue);

    for (final raw in rawTransitions) {
      final transition = _parseTransition(raw.trim());
      if (transition != null) {
        transitions.add(transition);
      }
    }
    return transitions;
  }

  // Fall back to individual transition-* properties
  final transitionProperty = properties['transition-property'];
  if (transitionProperty == null) return [];

  final durationStr = properties['transition-duration'] ?? '0s';
  final timingStr = properties['transition-timing-function'] ?? 'ease';
  final delayStr = properties['transition-delay'] ?? '0s';

  final props = transitionProperty.split(',').map((p) => p.trim()).toList();
  final durations = durationStr
      .split(',')
      .map((d) => _parseDurationString(d.trim()))
      .toList();
  final timings = timingStr.split(',').map((t) => t.trim()).toList();
  final delays = delayStr
      .split(',')
      .map((d) => _parseDurationString(d.trim()))
      .toList();

  final transitions = <CssTransition>[];
  for (int i = 0; i < props.length; i++) {
    transitions.add(
      CssTransition(
        property: props[i],
        duration: durations.length > i
            ? (durations[i] ?? Duration.zero)
            : (durations.isNotEmpty
                  ? (durations.last ?? Duration.zero)
                  : Duration.zero),
        timingFunction: timings.length > i
            ? timings[i]
            : (timings.isNotEmpty ? timings.last : 'ease'),
        delay: delays.length > i
            ? (delays[i] ?? Duration.zero)
            : (delays.isNotEmpty
                  ? (delays.last ?? Duration.zero)
                  : Duration.zero),
      ),
    );
  }

  return transitions;
}

/// Parse @media rules from CSS text
List<CssMediaRule> _parseMediaRules(String cssText) {
  final mediaRules = <CssMediaRule>[];

  final mediaRegex = RegExp(
    r'@media\s+([^{]+)\s*\{',
    multiLine: true,
    caseSensitive: false,
  );

  int pos = 0;
  while (pos < cssText.length) {
    final remainingText = cssText.substring(pos);
    final match = mediaRegex.firstMatch(remainingText);
    if (match == null) break;

    final query = match.group(1)!.trim();
    final relativeStart = match.end;
    final start = pos + relativeStart;

    // Find closing brace, accounting for nesting
    int depth = 1;
    int end = start;
    while (end < cssText.length && depth > 0) {
      if (cssText[end] == '{') depth++;
      if (cssText[end] == '}') depth--;
      end++;
    }

    if (depth == 0) {
      final body = cssText.substring(start, end - 1);
      final rules = _parseSelectorRules(body);
      final condition = _parseMediaCondition(query);

      mediaRules.add(
        CssMediaRule(query: query, rules: rules, condition: condition),
      );
    }

    pos = end;
  }

  return mediaRules;
}

/// Parse a media query condition
CssMediaCondition? _parseMediaCondition(String query) {
  final normalized = query.toLowerCase().trim();

  // prefers-color-scheme
  final colorSchemeMatch = RegExp(
    r'\(\s*prefers-color-scheme\s*:\s*(dark|light)\s*\)',
  ).firstMatch(normalized);
  if (colorSchemeMatch != null) {
    return CssMediaCondition(
      feature: CssMediaFeature.prefersColorScheme,
      value: colorSchemeMatch.group(1),
    );
  }

  // min-width / max-width / min-height / max-height
  final sizeMatch = RegExp(
    r'\(\s*(min-width|max-width|min-height|max-height)\s*:\s*([\d.]+)(px|em|rem|vw|vh)?\s*\)',
  ).firstMatch(normalized);
  if (sizeMatch != null) {
    final featureName = sizeMatch.group(1)!;
    final numValue = double.tryParse(sizeMatch.group(2) ?? '');
    final unit = sizeMatch.group(3) ?? 'px';

    final feature = switch (featureName) {
      'min-width' => CssMediaFeature.minWidth,
      'max-width' => CssMediaFeature.maxWidth,
      'min-height' => CssMediaFeature.minHeight,
      'max-height' => CssMediaFeature.maxHeight,
      _ => CssMediaFeature.unknown,
    };

    return CssMediaCondition(
      feature: feature,
      numericValue: numValue,
      unit: unit,
    );
  }

  return null;
}

/// Whether a `@media` query list (the text after `@media`) matches.
///
/// Rules are applied once, when the SVG is parsed, so only features that
/// do not depend on the widget's size or theme are evaluated:
///
/// - media types: `all` and `screen` match, every other type does not;
/// - `prefers-reduced-motion`: `reduce` matches when the platform asks for
///   reduced motion ([ui.AccessibilityFeatures.reduceMotion] or
///   [ui.AccessibilityFeatures.disableAnimations]), `no-preference`
///   otherwise. [reducedMotion] overrides the platform setting.
///
/// `not`, `only`, `and`, `or` and comma-separated lists are supported. A
/// query that needs any other feature (`prefers-color-scheme`, `min-width`,
/// ...) is treated as not matching, so its rules are skipped as before.
bool _mediaQueryListMatches(String queryList, {bool? reducedMotion}) {
  final reduce = reducedMotion ?? _platformPrefersReducedMotion();
  final normalized = queryList.trim().toLowerCase();
  if (normalized.isEmpty) return true;

  for (final query in _splitTopLevelCommas(normalized)) {
    if (_evalMediaQuery(_mediaTokens(query), reduce) == true) return true;
  }
  return false;
}

bool _platformPrefersReducedMotion() {
  try {
    final features = ui.PlatformDispatcher.instance.accessibilityFeatures;
    return features.reduceMotion || features.disableAnimations;
  } catch (_) {
    return false;
  }
}

List<String> _splitTopLevelCommas(String value) {
  final result = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < value.length; i++) {
    final c = value[i];
    if (c == '(') depth++;
    if (c == ')' && depth > 0) depth--;
    if (c == ',' && depth == 0) {
      result.add(value.substring(start, i));
      start = i + 1;
    }
  }
  result.add(value.substring(start));
  return result;
}

/// Splits a media query into words and parenthesized groups.
List<String> _mediaTokens(String query) {
  final tokens = <String>[];
  var i = 0;
  while (i < query.length) {
    final c = query[i];
    if (c.trim().isEmpty) {
      i++;
      continue;
    }
    final start = i;
    if (c == '(') {
      var depth = 0;
      while (i < query.length) {
        if (query[i] == '(') depth++;
        if (query[i] == ')' && --depth == 0) {
          i++;
          break;
        }
        i++;
      }
    } else {
      while (i < query.length &&
          query[i].trim().isNotEmpty &&
          query[i] != '(') {
        i++;
      }
    }
    tokens.add(query.substring(start, i));
  }
  return tokens;
}

/// Evaluates one media query. `null` means it uses an unsupported feature.
bool? _evalMediaQuery(List<String> tokens, bool reduce) {
  if (tokens.isEmpty) return false;
  var i = 0;
  var negate = false;
  if (tokens[0] == 'only') {
    i++;
  } else if (tokens[0] == 'not' &&
      tokens.length > 1 &&
      !tokens[1].startsWith('(')) {
    negate = true;
    i++;
  }

  bool? result;
  if (i < tokens.length && !tokens[i].startsWith('(') && tokens[i] != 'not') {
    final type = tokens[i++];
    result = type == 'all' || type == 'screen';
    if (i < tokens.length) {
      if (tokens[i] != 'and') return null;
      result = _mediaAnd(
        result,
        _evalMediaCondition(tokens.sublist(i + 1), reduce),
      );
    }
  } else {
    result = _evalMediaCondition(tokens.sublist(i), reduce);
  }

  if (result == null) return null;
  return negate ? !result : result;
}

bool? _evalMediaCondition(List<String> tokens, bool reduce) {
  if (tokens.isEmpty) return null;
  if (tokens[0] == 'not') {
    if (tokens.length != 2) return null;
    final inner = _evalMediaInParens(tokens[1], reduce);
    return inner == null ? null : !inner;
  }

  var result = _evalMediaInParens(tokens[0], reduce);
  String? op;
  for (var i = 1; i < tokens.length; i += 2) {
    final next = tokens[i];
    if (i + 1 >= tokens.length || (next != 'and' && next != 'or')) return null;
    // `and` and `or` cannot be mixed without parentheses.
    if (op != null && op != next) return null;
    op = next;
    final operand = _evalMediaInParens(tokens[i + 1], reduce);
    result = next == 'and'
        ? _mediaAnd(result, operand)
        : _mediaOr(result, operand);
  }
  return result;
}

bool? _evalMediaInParens(String group, bool reduce) {
  if (!group.startsWith('(') || !group.endsWith(')')) return null;
  final inner = group.substring(1, group.length - 1).trim();
  final innerTokens = _mediaTokens(inner);
  if (innerTokens.isNotEmpty &&
      (innerTokens[0].startsWith('(') || innerTokens[0] == 'not')) {
    return _evalMediaCondition(innerTokens, reduce);
  }
  return _evalMediaFeature(inner, reduce);
}

bool? _evalMediaFeature(String feature, bool reduce) {
  final colon = feature.indexOf(':');
  final name = (colon == -1 ? feature : feature.substring(0, colon)).trim();
  final value = colon == -1 ? null : feature.substring(colon + 1).trim();
  if (name == 'prefers-reduced-motion') {
    return switch (value) {
      null => reduce,
      'reduce' => reduce,
      'no-preference' => !reduce,
      _ => null,
    };
  }
  return null;
}

bool? _mediaAnd(bool? a, bool? b) {
  if (a == false || b == false) return false;
  if (a == null || b == null) return null;
  return true;
}

bool? _mediaOr(bool? a, bool? b) {
  if (a == true || b == true) return true;
  if (a == null || b == null) return null;
  return false;
}
