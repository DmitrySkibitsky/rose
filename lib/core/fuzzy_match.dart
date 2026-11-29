/// Loose matching of what the user types against names, for finding a node
/// by typing.
library;

/// The positions in [text] that [query] matches, or null when it does not
/// match. Case is ignored.
///
/// Parts of the query match the starts of words first (`zmem` finds the z
/// and the "mem" of `z_change_log_members`); when that fails and [inOrder]
/// is set, the letters need only come in order.
List<int>? fuzzyMatch(String query, String text, {bool inOrder = true}) {
  if (query.isEmpty) return const [];
  final q = query.toLowerCase();
  final t = text.toLowerCase();
  return _byWordStarts(q, t, text) ?? (inOrder ? _inOrder(q, t) : null);
}

/// How many separate runs of [text] a match's [positions] cover: fewer
/// read closer to what was typed.
int matchRuns(List<int> positions) {
  var runs = positions.isEmpty ? 0 : 1;
  for (var i = 1; i < positions.length; i++) {
    if (positions[i] != positions[i - 1] + 1) runs++;
  }
  return runs;
}

List<int>? _byWordStarts(String q, String t, String text) {
  final failed = <int>{};

  // Matches q from [qi] in t from [ti], each run starting a word.
  List<int>? from(int qi, int ti) {
    if (qi == q.length) return const [];
    final key = qi * (t.length + 1) + ti;
    if (failed.contains(key)) return null;
    for (var j = ti; j < t.length; j++) {
      if (t.codeUnitAt(j) != q.codeUnitAt(qi) || !_startsWord(text, j)) {
        continue;
      }
      var run = 1;
      while (qi + run < q.length &&
          j + run < t.length &&
          t.codeUnitAt(j + run) == q.codeUnitAt(qi + run)) {
        run++;
      }
      // The longest run first: it reads as the user meant it.
      for (var n = run; n >= 1; n--) {
        final rest = from(qi + n, j + n);
        if (rest != null) return [for (var k = 0; k < n; k++) j + k, ...rest];
      }
    }
    failed.add(key);
    return null;
  }

  return from(0, 0);
}

List<int>? _inOrder(String q, String t) {
  final positions = <int>[];
  var ti = 0;
  for (var qi = 0; qi < q.length; qi++) {
    ti = t.indexOf(q[qi], ti);
    if (ti < 0) return null;
    positions.add(ti++);
  }
  return positions;
}

/// A word starts the text, follows a separator, is a capital after a small
/// letter, or a digit after a letter.
bool _startsWord(String text, int i) {
  if (i == 0) return true;
  final previous = text[i - 1];
  final current = text[i];
  if (!_isLetterOrDigit(previous)) return true;
  if (_isUpper(current) && !_isUpper(previous)) return true;
  return _isDigit(current) && !_isDigit(previous);
}

bool _isDigit(String c) => c.compareTo('0') >= 0 && c.compareTo('9') <= 0;

bool _isUpper(String c) => c != c.toLowerCase();

bool _isLetterOrDigit(String c) =>
    _isDigit(c) || c.toLowerCase() != c.toUpperCase();
