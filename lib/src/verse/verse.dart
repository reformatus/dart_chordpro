class Verse {
  const Verse(this.type, this.index, this.parts, {this.label});

  final String type;
  final int? index;
  final String? label;
  final List<VersePart> parts;

  String get tag => label ?? '$type${index ?? ''}';

  String get lyrics =>
      parts.whereType<VerseLine>().map((line) => line.lyrics).join('\n');

  Verse copy() => Verse(
    type,
    index,
    parts.map((part) => part.copy()).toList(growable: false),
    label: label,
  );
}

sealed class VersePart {
  const VersePart();

  VersePart copy();

  factory VersePart.newSlide() => const NewSlide();
  factory VersePart.emptyLine() => const EmptyLine();
  factory VersePart.line(List<VerseLineSegment> segments) =>
      VerseLine(segments);
  factory VersePart.comment(String comment) => CommentLine(comment);
}

class VerseLine implements VersePart {
  VerseLine(List<VerseLineSegment> segments)
    : segments = List.unmodifiable(segments);

  final List<VerseLineSegment> segments;

  String get lyrics => segments.map((segment) => segment.lyrics).join();

  @override
  VerseLine copy() =>
      VerseLine(segments.map((segment) => segment.copy()).toList());
}

class NewSlide implements VersePart {
  const NewSlide();

  @override
  NewSlide copy() => const NewSlide();
}

class EmptyLine implements VersePart {
  const EmptyLine();

  @override
  EmptyLine copy() => const EmptyLine();
}

class CommentLine implements VersePart {
  const CommentLine(this.comment);

  final String comment;

  @override
  CommentLine copy() => CommentLine(comment);
}

class UnsupportedLine implements VersePart {
  const UnsupportedLine(this.original);

  final String original;

  @override
  UnsupportedLine copy() => UnsupportedLine(original);
}

class VerseLineSegment {
  const VerseLineSegment(this.chord, this.lyrics, {this.hyphenAfter = false});

  const VerseLineSegment.justLyrics(this.lyrics)
    : chord = null,
      hyphenAfter = false;

  const VerseLineSegment.justChord(this.chord)
    : lyrics = '',
      hyphenAfter = false;

  final String? chord;
  final String lyrics;
  final bool hyphenAfter;

  VerseLineSegment copy() =>
      VerseLineSegment(chord, lyrics, hyphenAfter: hyphenAfter);
}
