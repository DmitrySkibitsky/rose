import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/state/app_spec.dart';

void main() {
  test('the app checks releases with the key the release job signs with', () {
    // Tests run in apps/rosebase.
    final pem = File('../../tool/release-signing.pub.pem').readAsLinesSync();
    expect(pem.first, '-----BEGIN PUBLIC KEY-----');
    expect(pem.last, '-----END PUBLIC KEY-----');
    expect(
      rosebaseSpec.releases!.signingKey,
      pem.sublist(1, pem.length - 1).join(),
      reason: 'config/build.json, passed by make test',
    );
  });
}
