import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/app/file_dialogs.dart';

void main() {
  test('a document of the sandbox portal is told from a file', () {
    expect(isPortalDocument('/run/user/1000/doc/ba967daa/shop.db'), isTrue);
    expect(isPortalDocument('/run/flatpak/doc/ba967daa/shop.db'), isTrue);
    expect(isPortalDocument('/home/user/doc/shop.db'), isFalse);
    expect(isPortalDocument('/run/media/user/doc/shop.db'), isFalse);
    expect(isPortalDocument('shop.db'), isFalse);
  });
}
