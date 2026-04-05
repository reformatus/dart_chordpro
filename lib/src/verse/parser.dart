import 'verse.dart';

List<Verse> getVersesFromString(String source) {
  final verses = <Verse>[];
  final chorusByLabel = <String, Verse>{};
  Verse? lastChorus;

  String currentType = '';
  int? currentIndex;
  String? currentLabel;
  bool currentStarted = false;
  bool currentIsExplicit = false;
  final currentParts = <VersePart>[];
  String? ignoredBlockEndDirective;

  void resetCurrent() {
    currentType = '';
    currentIndex = null;
    currentLabel = null;
    currentStarted = false;
    currentIsExplicit = false;
    currentParts.clear();
  }

  void finalizeCurrent() {
    if (!currentStarted || currentParts.isEmpty) {
      resetCurrent();
      return;
    }

    final verse = Verse(
      currentType,
      currentIndex,
      List.unmodifiable(List<VersePart>.from(currentParts)),
      label: currentLabel,
    );
    verses.add(verse);

    if (currentType == 'C') {
      lastChorus = verse.copy();
      final labelKey = _normalizeLabel(currentLabel);
      if (labelKey != null) {
        chorusByLabel[labelKey] = lastChorus!;
      }
    }

    resetCurrent();
  }

  void startImplicitVerseIfNeeded() {
    if (currentStarted) {
      return;
    }
    currentStarted = true;
    currentIsExplicit = false;
  }

  void addPart(VersePart part) {
    startImplicitVerseIfNeeded();
    currentParts.add(part);
  }

  void startSection(String type, String? args) {
    finalizeCurrent();
    final marker = _parseSectionMarker(type, args);
    currentType = marker.type;
    currentIndex = marker.index;
    currentLabel = marker.label;
    currentStarted = true;
    currentIsExplicit = true;
  }

  for (final rawLine in _normalizeLines(source)) {
    final line = rawLine.trimRight();
    final trimmed = line.trim();

    if (ignoredBlockEndDirective != null) {
      final directive = _parseDirective(trimmed);
      if (directive != null && directive.name == ignoredBlockEndDirective) {
        ignoredBlockEndDirective = null;
      }
      continue;
    }

    if (trimmed.isEmpty) {
      if (currentStarted) {
        if (currentIsExplicit) {
          currentParts.add(const EmptyLine());
        } else {
          finalizeCurrent();
        }
      }
      continue;
    }

    if (trimmed.startsWith('#')) {
      continue;
    }

    final directive = _parseDirective(trimmed);
    if (directive != null) {
      switch (directive.name) {
        case 'start_of_verse':
        case 'sov':
          startSection('V', directive.argument);
        case 'end_of_verse':
        case 'eov':
          finalizeCurrent();
        case 'start_of_chorus':
        case 'soc':
          startSection('C', directive.argument);
        case 'end_of_chorus':
        case 'eoc':
          finalizeCurrent();
        case 'start_of_bridge':
        case 'sob':
          startSection('B', directive.argument);
        case 'end_of_bridge':
        case 'eob':
          finalizeCurrent();
        case 'start_of_tab':
        case 'sot':
          finalizeCurrent();
          ignoredBlockEndDirective = 'end_of_tab';
        case 'start_of_grid':
          finalizeCurrent();
          ignoredBlockEndDirective = 'end_of_grid';
        case 'comment':
        case 'c':
        case 'comment_italic':
        case 'ci':
        case 'comment_box':
          if ((directive.argument ?? '').trim().isNotEmpty) {
            addPart(CommentLine(directive.argument!.trim()));
          }
        case 'new_page':
        case 'np':
        case 'column_break':
          addPart(const NewSlide());
        case 'chorus':
          finalizeCurrent();
          final chorus =
              chorusByLabel[_normalizeLabel(directive.argument)] ?? lastChorus;
          if (chorus != null) {
            verses.add(chorus.copy());
          }
        default:
          continue;
      }
      continue;
    }

    addPart(_parseVerseLine(line));
  }

  finalizeCurrent();

  return verses;
}

typedef _Directive = ({String name, String? argument});
typedef _SectionMarker = ({String type, int? index, String? label});

List<String> _normalizeLines(String source) {
  final logicalLines = <String>[];
  final lines = source
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n');

  String? pending;
  for (final rawLine in lines) {
    final current = pending == null ? rawLine : '$pending${rawLine.trimLeft()}';
    if (_endsWithContinuation(current)) {
      pending = current.substring(0, current.length - 1);
      continue;
    }

    logicalLines.add(current);
    pending = null;
  }

  if (pending != null) {
    logicalLines.add(pending);
  }

  return logicalLines;
}

bool _endsWithContinuation(String line) =>
    line.isNotEmpty && RegExp(r'(?<!\\)\\$').hasMatch(line);

_Directive? _parseDirective(String line) {
  if (!line.startsWith('{') || !line.endsWith('}')) {
    return null;
  }

  final inner = line.substring(1, line.length - 1).trim();
  if (inner.isEmpty) {
    return null;
  }

  final separatorIndex = _directiveSeparatorIndex(inner);
  final rawName = separatorIndex == -1
      ? inner
      : inner.substring(0, separatorIndex);
  final rawArgument = separatorIndex == -1
      ? null
      : inner
            .substring(separatorIndex + 1)
            .trimLeft()
            .replaceFirst(':', '')
            .trim();

  return (
    name: _normalizeDirectiveName(rawName),
    argument: _normalizeDirectiveArgument(rawArgument),
  );
}

int _directiveSeparatorIndex(String value) {
  final colonIndex = value.indexOf(':');
  final spaceMatch = RegExp(r'\s').firstMatch(value);
  final spaceIndex = spaceMatch?.start ?? -1;

  if (colonIndex == -1) {
    return spaceIndex;
  }
  if (spaceIndex == -1) {
    return colonIndex;
  }
  return colonIndex < spaceIndex ? colonIndex : spaceIndex;
}

String _normalizeDirectiveName(String value) {
  final lower = value.trim().toLowerCase();
  return lower.contains('-') ? lower.split('-').first : lower;
}

String? _normalizeDirectiveArgument(String? value) {
  if (value == null) {
    return null;
  }

  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return null;
  }

  if ((trimmed.startsWith('"') && trimmed.endsWith('"')) ||
      (trimmed.startsWith("'") && trimmed.endsWith("'"))) {
    return trimmed.substring(1, trimmed.length - 1);
  }

  return trimmed;
}

_SectionMarker _parseSectionMarker(String type, String? argument) {
  final trimmedArgument = argument?.trim();
  if (trimmedArgument == null || trimmedArgument.isEmpty) {
    return (type: type, index: null, label: null);
  }

  final index = int.tryParse(trimmedArgument);
  if (index != null) {
    return (type: type, index: index, label: null);
  }

  final match = RegExp(r'([0-9]+)$').firstMatch(trimmedArgument);
  if (match != null) {
    final prefix = trimmedArgument.substring(0, match.start).trim();
    if (prefix.toLowerCase() == _defaultSectionLabel(type).toLowerCase()) {
      return (type: type, index: int.parse(match.group(1)!), label: null);
    }
  }

  return (type: type, index: null, label: trimmedArgument);
}

String _defaultSectionLabel(String type) => switch (type) {
  'V' => 'Verse',
  'C' => 'Chorus',
  'B' => 'Bridge',
  _ => type,
};

String? _normalizeLabel(String? value) {
  final trimmed = value?.trim().toLowerCase();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

VerseLine _parseVerseLine(String line) {
  final segments = <VerseLineSegment>[];
  final buffer = StringBuffer();
  String? pendingChord;
  var index = 0;

  void flushSegment() {
    final lyrics = buffer.toString();
    if (pendingChord == null && lyrics.isEmpty) {
      return;
    }
    if (pendingChord != null || lyrics.isNotEmpty) {
      segments.add(VerseLineSegment(pendingChord, lyrics, hyphenAfter: false));
    }
    buffer.clear();
    pendingChord = null;
  }

  while (index < line.length) {
    final char = line[index];

    if (char == '\\' && index + 1 < line.length && line[index + 1] == '[') {
      buffer.write('[');
      index += 2;
      continue;
    }

    if (char == '[') {
      final closing = line.indexOf(']', index + 1);
      if (closing == -1) {
        buffer.write(char);
        index++;
        continue;
      }

      final token = line.substring(index + 1, closing).trim();
      if (token.startsWith('*')) {
        index = closing + 1;
        continue;
      }

      flushSegment();
      pendingChord = token.isEmpty ? null : token;
      index = closing + 1;
      continue;
    }

    buffer.write(char);
    index++;
  }

  flushSegment();

  if (segments.isEmpty) {
    return VerseLine(const [VerseLineSegment.justLyrics('')]);
  }

  return VerseLine(_applyHyphenation(segments));
}

List<VerseLineSegment> _applyHyphenation(List<VerseLineSegment> segments) {
  final result = <VerseLineSegment>[];

  for (var i = 0; i < segments.length; i++) {
    final current = segments[i];
    final nextLyrics = i + 1 < segments.length ? segments[i + 1].lyrics : null;
    final hyphenAfter =
        nextLyrics != null &&
        current.lyrics.isNotEmpty &&
        !current.lyrics.endsWith(' ') &&
        nextLyrics.isNotEmpty &&
        !nextLyrics.startsWith(' ');

    result.add(
      VerseLineSegment(current.chord, current.lyrics, hyphenAfter: hyphenAfter),
    );
  }

  return result;
}
