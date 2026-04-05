import 'package:dart_chordpro/dart_chordpro.dart';
import 'package:test/test.dart';

void main() {
  group('getVersesFromString', () {
    test('parses inline chords into verse line segments', () {
      final verses = getVersesFromString('[C]A[D]ma[G]zing grace');

      expect(verses, hasLength(1));
      final line = verses.single.parts.single as VerseLine;

      expect(
        line.segments
            .map(
              (segment) => (segment.chord, segment.lyrics, segment.hyphenAfter),
            )
            .toList(),
        equals([
          ('C', 'A', true),
          ('D', 'ma', true),
          ('G', 'zing grace', false),
        ]),
      );
    });

    test('supports explicit sections, comments, and chorus recall', () {
      final verses = getVersesFromString('''
{start_of_verse: 1}
[C]Amazing [G]grace
{comment: Softly}
{end_of_verse}
{soc: Refrain}
[F]Hal[G]lelujah
{eoc}
{chorus: Refrain}
''');

      expect(verses, hasLength(3));
      expect(
        (verses[0].type, verses[0].index, verses[0].label),
        ('V', 1, null),
      );
      expect((verses[1].type, verses[1].label), ('C', 'Refrain'));
      expect((verses[2].type, verses[2].label), ('C', 'Refrain'));
      expect((verses[0].parts[1] as CommentLine).comment, equals('Softly'));
      expect(
        ((verses[2].parts.single as VerseLine).segments[0].chord),
        equals('F'),
      );
    });

    test('ignores metadata and merges continued lines', () {
      final verses = getVersesFromString('''
{title: Example}
# ignored
[C]Long \\
  line
''');

      expect(verses, hasLength(1));
      expect(
        (verses.single.parts.single as VerseLine).lyrics,
        equals('Long line'),
      );
    });

    test('skips unsupported tab blocks', () {
      final verses = getVersesFromString('''
{start_of_tab}
e|-----|
{end_of_tab}
[C]Text
''');

      expect(verses, hasLength(1));
      expect(
        (verses.single.parts.single as VerseLine).segments.single.chord,
        'C',
      );
    });
  });
}
