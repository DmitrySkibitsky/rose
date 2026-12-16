import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/drivers/access/access_forms.dart';
import 'package:rosebase/drivers/access/jet_forms.dart';

void main() {
  final shared = Uint8List.fromList([1, 2, 3]);
  final linked = Uint8List.fromList([4, 5, 6]);

  JetFormDesign design(Map<String, Object?> image) =>
      JetFormDesign('Form', const {}, const [], [
        JetDesignNode(.detail, 152, const {}, [
          JetDesignNode(.image, 103, {'Name': 'Logo', ...image}, const []),
        ]),
      ]);

  Uint8List? pictureOf(Map<String, Object?> image) {
    final form = formDesignOf(
      design(image),
      pictures: (type, name) => switch ((type, name)) {
        (2, 'Logo Picture') => shared,
        (1, r'C:\Images\logo.png') => linked,
        _ => null,
      },
    );
    return form.sections.single.controls.single.picture;
  }

  test('a shared picture comes from the file, a linked one from its path', () {
    expect(pictureOf({'PictureType': 2, 'Picture': 'Logo Picture'}), shared);
    expect(
      pictureOf({'PictureType': 1, 'Picture': r'C:\Images\logo.png'}),
      linked,
    );
    expect(pictureOf({'PictureType': 2, 'Picture': 'Missing'}), isNull);
    expect(pictureOf({'PictureType': 2, 'Picture': '(none)'}), isNull);
  });
}
