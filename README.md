# dart_chordpro

Partial ChordPro parser for applications that need structured verses, verse lines,
comments, and inline chords without the full ChordPro feature set.

Currently supported:

- inline bracket chords like `[C]Amazing [G]grace`
- `start_of_verse`, `start_of_chorus`, and `start_of_bridge` blocks
- `chorus` recall
- `comment`, `comment_italic`, and `comment_box`
- `new_page` and `column_break`
- hash comments and line continuation using trailing `\`

