import 'package:flutter_test/flutter_test.dart';
import 'package:wingbase/core/fuzzy_match.dart';

String marked(String query, String text) {
  final at = fuzzyMatch(query, text);
  if (at == null) return '-';
  return [
    for (var i = 0; i < text.length; i++)
      at.contains(i) ? text[i].toUpperCase() : text[i],
  ].join();
}

void main() {
  test('parts of the query match word starts', () {
    expect(
      marked('zmem', 'z_change_log_members_criteria'),
      'Z_change_log_MEMbers_criteria',
    );
    expect(marked('mf', 'z_member_files'), 'z_Member_Files');
    expect(marked('cuId', 'customerId'), 'CUstomerID');
  });

  test('a whole word in the middle matches', () {
    expect(marked('files', 'z_member_files'), 'z_member_FILES');
  });

  test('without word starts the letters only need to come in order', () {
    expect(marked('mbr', 'member'), 'MemBeR');
  });

  test('letters out of order do not match', () {
    expect(marked('rm', 'member'), '-');
    expect(fuzzyMatch('xyz', 'member'), isNull);
  });

  test('case is ignored and an empty query matches everything', () {
    expect(marked('ORD', 'orders'), 'ORDers');
    expect(fuzzyMatch('', 'orders'), isEmpty);
  });
}
