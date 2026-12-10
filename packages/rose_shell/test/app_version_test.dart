import 'package:flutter_test/flutter_test.dart';
import 'package:rose_shell/rose_shell.dart';

void main() {
  test('the pre-release suffix names the channel', () {
    expect(ReleaseChannel.of('0.1.0-alpha.1'), ReleaseChannel.alpha);
    expect(ReleaseChannel.of('0.4.0-beta.12'), ReleaseChannel.beta);
    expect(ReleaseChannel.of('1.0.0'), ReleaseChannel.stable);
    expect(ReleaseChannel.of('2.3.1'), ReleaseChannel.stable);
  });

  test('an unknown suffix counts as the least stable channel', () {
    expect(ReleaseChannel.of('1.0.0-rc.1'), ReleaseChannel.alpha);
    expect(ReleaseChannel.of('1.0.0-'), ReleaseChannel.alpha);
  });

  test('without a readable bundle the version is unknown and alpha', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final version = await AppVersion.load();
    expect(version.channel, ReleaseChannel.alpha);
  });

  test('a problem report gets the version with its build and the system', () {
    const version = AppVersion('0.3.0-alpha.1', buildNumber: '5');
    expect(version.full, '0.3.0-alpha.1+5');
    expect(const AppVersion('1.0.0').full, '1.0.0');
    expect(
      version.describe('Rosebase'),
      allOf(startsWith('Rosebase 0.3.0-alpha.1+5, '), contains('Dart ')),
    );
  });
}
