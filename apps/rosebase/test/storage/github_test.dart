import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rosebase/storage/github.dart';

/// What the fake GitHub received.
typedef _Request = ({String method, String path, String? auth, String body});

/// A fake GitHub on the loopback: [answer] gives the status and JSON of
/// each request.
Future<(HttpGitHubClient, List<_Request>, List<Duration>)> _gitHub(
  (int, Object?) Function(_Request request) answer,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final requests = <_Request>[];
  server.listen((request) async {
    final received = (
      method: request.method,
      path: request.uri.toString(),
      auth: request.headers.value(HttpHeaders.authorizationHeader),
      body: await utf8.decodeStream(request),
    );
    requests.add(received);
    final (status, json) = answer(received);
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(json));
    unawaited(request.response.close());
  });
  final base = Uri.parse('http://127.0.0.1:${server.port}');
  final waits = <Duration>[];
  return (
    HttpGitHubClient(
      clientId: 'client',
      userAgent: 'Test',
      web: base,
      api: base,
      sleep: (d) async => waits.add(d),
    ),
    requests,
    waits,
  );
}

final _code = DeviceCode(
  deviceCode: 'device',
  userCode: 'ABCD-1234',
  verificationUri: Uri.parse('https://github.com/login/device'),
  interval: Duration(seconds: 5),
  expiresIn: Duration(minutes: 15),
);

void main() {
  test('the device flow asks for the gist scope only', () async {
    final (client, requests, _) = await _gitHub(
      (_) => (
        200,
        {
          'device_code': 'device',
          'user_code': 'ABCD-1234',
          'verification_uri': 'https://github.com/login/device',
          'interval': 5,
          'expires_in': 900,
        },
      ),
    );
    final code = await client.requestDeviceCode();
    expect(code.userCode, 'ABCD-1234');
    expect(code.verificationUri, Uri.parse('https://github.com/login/device'));
    expect(code.interval, const Duration(seconds: 5));
    expect(requests.single.path, '/login/device/code');
    expect(Uri.splitQueryString(requests.single.body), {
      'client_id': 'client',
      'scope': 'gist',
    });
  });

  test('the token comes once the user has entered the code, slower when '
      'GitHub asks', () async {
    final answers = [
      {'error': 'authorization_pending'},
      {'error': 'slow_down'},
      {'access_token': 'token', 'token_type': 'bearer', 'scope': 'gist'},
    ];
    final (client, requests, waits) = await _gitHub(
      (_) => (200, answers.removeAt(0)),
    );
    expect(await client.waitForToken(_code), 'token');
    expect(waits, const [
      Duration(seconds: 5),
      Duration(seconds: 5),
      Duration(seconds: 10),
    ]);
    expect(Uri.splitQueryString(requests.last.body), {
      'client_id': 'client',
      'device_code': 'device',
      'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
    });
  });

  test('a refused or expired code ends the wait; closing it too', () async {
    for (final (error, reason) in [
      ('access_denied', SignInFailure.denied),
      ('expired_token', SignInFailure.expired),
    ]) {
      final (client, _, _) = await _gitHub((_) => (200, {'error': error}));
      await expectLater(
        client.waitForToken(_code),
        throwsA(
          isA<GitHubSignInFailed>().having((e) => e.reason, 'reason', reason),
        ),
      );
    }
    final (client, requests, _) = await _gitHub(
      (_) => (200, <String, Object?>{}),
    );
    expect(await client.waitForToken(_code, cancelled: () => true), isNull);
    expect(requests, isEmpty);
  });

  test('the gist is found by its file, page after page', () async {
    Map<String, Object?> gist(int n, String file) => {
      'id': 'g$n',
      'html_url': 'https://gist.github.com/g$n',
      'files': {file: <String, Object?>{}},
    };
    final (client, requests, _) = await _gitHub(
      (r) => (
        200,
        r.path.endsWith('&page=1')
            ? [for (var i = 0; i < 100; i++) gist(i, 'notes.md')]
            : [gist(100, 'other.json'), gist(101, 'rosebase-settings.json')],
      ),
    );
    final found = await client.findGist('token', 'rosebase-settings.json');
    expect(found?.id, 'g101');
    expect(requests.map((r) => r.path), [
      '/gists?per_page=100&page=1',
      '/gists?per_page=100&page=2',
    ]);
    expect(requests.first.auth, 'Bearer token');
    expect(await client.findGist('token', 'missing.json'), isNull);
  });

  test('a gist is created secret, updated and read', () async {
    final (client, requests, _) = await _gitHub(
      (r) => switch (r.method) {
        'GET' when r.path == '/gists/gone' => (404, {'message': 'Not Found'}),
        'GET' => (
          200,
          {
            'files': {
              'rosebase-settings.json': {'content': '{"format": 1}'},
            },
          },
        ),
        'PATCH' when r.path == '/gists/gone' => (404, {'message': 'Not Found'}),
        _ => (201, {'id': 'g1', 'html_url': 'https://gist.github.com/g1'}),
      },
    );
    final created = await client.createGist(
      'token',
      'rosebase-settings.json',
      '{}',
      description: 'Rosebase settings',
    );
    expect(created.id, 'g1');
    expect(jsonDecode(requests.last.body), {
      'description': 'Rosebase settings',
      'public': false,
      'files': {
        'rosebase-settings.json': {'content': '{}'},
      },
    });
    expect(
      (await client.updateGist(
        'token',
        'g1',
        'rosebase-settings.json',
        '{}',
      ))?.id,
      'g1',
    );
    expect(requests.last.method, 'PATCH');
    expect(
      await client.readGist('token', 'g1', 'rosebase-settings.json'),
      '{"format": 1}',
    );
    expect(await client.readGist('token', 'g1', 'other.json'), isNull);
    expect(
      await client.readGist('token', 'gone', 'rosebase-settings.json'),
      isNull,
    );
    expect(
      await client.updateGist('token', 'gone', 'rosebase-settings.json', '{}'),
      isNull,
    );
  });

  test('a refused token and a failing server are told apart', () async {
    final (refused, _, _) = await _gitHub((_) => (401, {'message': 'Bad'}));
    await expectLater(
      refused.login('token'),
      throwsA(isA<GitHubUnauthorized>()),
    );
    final (failing, _, _) = await _gitHub((_) => (502, {'message': 'Bad'}));
    await expectLater(failing.login('token'), throwsA(isA<HttpException>()));
  });
}
