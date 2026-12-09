import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/grid/text/cell_text_run.dart';
import 'package:rosebase/grid/text/glyph_atlas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GlyphAtlas atlas;
  late GlyphStyle style;

  setUp(() {
    atlas = GlyphAtlas(devicePixelRatio: 1);
    style = atlas.addStyle(fontSize: 13);
  });

  tearDown(() => atlas.dispose());

  CellTextRun run(
    String text, {
    double startX = 0,
    double maxWidth = 1000,
    bool alignRight = false,
  }) {
    return buildCellTextRun(
      text: text,
      atlas: atlas,
      style: style,
      startX: startX,
      maxWidth: maxWidth,
      alignRight: alignRight,
      color: 0xFF000000,
    )!;
  }

  AtlasGlyph glyphOf(String char, [int bin = 0]) =>
      atlas.glyph(style, char.codeUnitAt(0), bin)!;

  /// Pen position of glyph [i] in physical pixels.
  double penOf(CellTextRun r, int i, String char) =>
      r.dx[i] + glyphOf(char).marginX;

  test('isAtlasCodeUnit accepts simple scripts and rejects shaped text', () {
    for (final c in 'Az09 ñßЖжΩ…€かカ漢'.codeUnits) {
      expect(isAtlasCodeUnit(c), isTrue, reason: String.fromCharCode(c));
    }
    expect(isAtlasCodeUnit(0x0301), isFalse); // combining acute accent
    expect(isAtlasCodeUnit(0x0627), isFalse); // Arabic alef (RTL)
    expect(isAtlasCodeUnit(0xD83D), isFalse); // emoji surrogate
    expect(isAtlasCodeUnit(0x200D), isFalse); // zero-width joiner
  });

  test('text that needs shaping falls back to a paragraph', () {
    final result = buildCellTextRun(
      text: 'ok 👍',
      atlas: atlas,
      style: style,
      startX: 0,
      maxWidth: 1000,
      alignRight: false,
      color: 0,
    );
    expect(result, isNull);
  });

  test('glyphs advance by their measured widths', () {
    final a = atlas.advance(style, 'a'.codeUnitAt(0));
    final r = run('abc', startX: 8);
    expect(r.length, 3);
    expect(penOf(r, 0, 'a'), 8);
    expect(penOf(r, 1, 'b'), (8 + a).floorToDouble());
  });

  test('overflowing text keeps what fits together with an ellipsis', () {
    final a = atlas.advance(style, 'a'.codeUnitAt(0));
    final e = atlas.advance(style, 0x2026);
    final maxWidth = 3 * a + e + 1;
    final r = run('aaaaaaaaaa', maxWidth: maxWidth);
    expect(r.length, 4);
    final ellipsis = glyphOf('…');
    expect(r.rects.sublist(12, 16), [
      ellipsis.left,
      ellipsis.top,
      ellipsis.right,
      ellipsis.bottom,
    ]);
  });

  test('a long value is laid out only up to the visible width', () {
    final r = run('a' * 100000, maxWidth: 100);
    expect(r.length, lessThan(20));
  });

  test('right alignment ends the text at the right edge', () {
    final a = atlas.advance(style, 'a'.codeUnitAt(0));
    final r = run('aa', startX: 8, maxWidth: 100, alignRight: true);
    expect(penOf(r, 0, 'a'), (8 + 100 - 2 * a).floorToDouble());
  });

  test('fractional pen positions use subpixel variants', () {
    final r = run('a', startX: 0.5);
    final half = glyphOf('a', 2);
    expect(r.rects.sublist(0, 4), [
      half.left,
      half.top,
      half.right,
      half.bottom,
    ]);
    expect(r.dx[0], -half.marginX);
  });

  test('glyph placement survives atlas rebuilds', () {
    final before = glyphOf('x');
    atlas.flush();
    final height = atlas.image!.height;
    for (final c in 'qwertyuiopasdfghjkl'.codeUnits) {
      atlas.glyph(style, c, 0);
    }
    atlas.flush();
    final after = glyphOf('x');
    expect(after.left, before.left);
    expect(after.top, before.top);
    expect(atlas.image!.height, greaterThanOrEqualTo(height));
    expect(atlas.image!.height % 256, 0);
    expect(atlas.rebuilds, 2);
  });

  test('a full atlas returns null instead of overwriting glyphs', () {
    final tiny = GlyphAtlas(devicePixelRatio: 1, width: 64, maxHeight: 64);
    addTearDown(tiny.dispose);
    final s = tiny.addStyle(fontSize: 13);
    var placed = 0;
    for (var c = 0x41; c < 0x5B; c++) {
      if (tiny.glyph(s, c, 0) != null) placed++;
    }
    expect(placed, greaterThan(0));
    expect(placed, lessThan(26));
    expect(tiny.glyph(s, 0x61, 0), isNull);
  });
}
