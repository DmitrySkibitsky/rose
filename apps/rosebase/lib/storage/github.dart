// GitHub's device flow and the gist that keeps the settings
// (docs/architecture/003-state.md#settings-backup-to-a-gist).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What the user types at [verificationUri] to let the app in.
final class const DeviceCode({
  required final String deviceCode,
  required final String userCode,
  required final Uri verificationUri,

  /// How often the app may ask whether the user has let it in.
  required final Duration interval,
  required final Duration expiresIn,
});

/// Why signing in to GitHub ended without a token.
enum SignInFailure() {
  /// The user refused the app.
  denied,

  /// The code was not entered in time.
  expired,
}

final class const GitHubSignInFailed(final SignInFailure reason)
    implements Exception {
  @override
  String toString() => 'GitHubSignInFailed: ${reason.name}';
}

/// GitHub refuses the token: revoked, or the app's access removed.
final class const GitHubUnauthorized() implements Exception;

/// A gist as GitHub lists it.
final class const Gist(final String id, final Uri page);

/// The GitHub of the settings backup: signing in with the device flow, and
/// the user's secret gists. Nothing but what a call names is sent.
abstract interface class GitHubClient() {
  /// Starts signing in; the user enters the code on GitHub.
  Future<DeviceCode> requestDeviceCode();

  /// Waits until the user has entered [code], and returns the token.
  /// [cancelled] stops the wait, with a null token.
  ///
  /// Throws [GitHubSignInFailed].
  Future<String?> waitForToken(DeviceCode code, {bool Function()? cancelled});

  /// The name of the account [token] belongs to.
  Future<String> login(String token);

  /// The user's gist that holds [fileName], or null.
  Future<Gist?> findGist(String token, String fileName);

  /// The text of [fileName] in gist [id], or null when it has no such file
  /// or the gist is gone.
  Future<String?> readGist(String token, String id, String fileName);

  /// Writes [content] as [fileName] of gist [id]; null when the gist is gone.
  Future<Gist?> updateGist(
    String token,
    String id,
    String fileName,
    String content,
  );

  /// Creates a secret gist holding [content] as [fileName].
  Future<Gist> createGist(
    String token,
    String fileName,
    String content, {
    required String description,
  });
}

/// [GitHubClient] over HTTPS.
final class HttpGitHubClient({
  /// The OAuth app the user lets in, which GitHub names to the user.
  required final String clientId,
  required final String userAgent,
  final Uri? web,
  final Uri? api,

  /// Waits between the questions of [waitForToken]; tests do not wait.
  final Future<void> Function(Duration) sleep = Future<void>.delayed,
}) implements GitHubClient {
  Uri get _web => web ?? Uri.https('github.com');
  Uri get _api => api ?? Uri.https('api.github.com');

  /// The only permission asked: to read and write the user's gists.
  static const _scope = 'gist';

  @override
  Future<DeviceCode> requestDeviceCode() async {
    final json = await _post(_web.resolve('/login/device/code'), {
      'client_id': clientId,
      'scope': _scope,
    });
    if (json case {
      'device_code': final String deviceCode,
      'user_code': final String userCode,
      'verification_uri': final String verificationUri,
      'interval': final int interval,
      'expires_in': final int expiresIn,
    }) {
      return DeviceCode(
        deviceCode: deviceCode,
        userCode: userCode,
        verificationUri: Uri.parse(verificationUri),
        interval: Duration(seconds: interval),
        expiresIn: Duration(seconds: expiresIn),
      );
    }
    throw const FormatException('not a device code');
  }

  @override
  Future<String?> waitForToken(
    DeviceCode code, {
    bool Function()? cancelled,
  }) async {
    var interval = code.interval;
    while (true) {
      await sleep(interval);
      if (cancelled?.call() ?? false) return null;
      final json = await _post(_web.resolve('/login/oauth/access_token'), {
        'client_id': clientId,
        'device_code': code.deviceCode,
        'grant_type': 'urn:ietf:params:oauth:grant-type:device_code',
      });
      switch (json) {
        case {'access_token': final String token}:
          return token;
        case {'error': 'authorization_pending'}:
          continue;
        // GitHub asks the app to wait longer between its questions.
        case {'error': 'slow_down'}:
          interval += const Duration(seconds: 5);
        case {'error': 'expired_token'}:
          throw const GitHubSignInFailed(.expired);
        case {'error': 'access_denied'}:
          throw const GitHubSignInFailed(.denied);
        default:
          throw const FormatException('not a token');
      }
    }
  }

  @override
  Future<String> login(String token) async {
    final (_, json) = await _call(token, 'GET', '/user');
    if (json case {'login': final String login}) return login;
    throw const FormatException('not a user');
  }

  @override
  Future<Gist?> findGist(String token, String fileName) async {
    // A hundred to a page; a user with more gists is searched page by page.
    for (var page = 1; ; page++) {
      final (_, json) = await _call(
        token,
        'GET',
        '/gists',
        query: {'per_page': '100', 'page': '$page'},
      );
      if (json is! List<Object?>) throw const FormatException('not gists');
      for (final gist in json) {
        if (gist
            case {
              'id': final String id,
              'html_url': final String page,
              'files': final Map<String, Object?> files,
            }
            when files.containsKey(fileName)) {
          return Gist(id, Uri.parse(page));
        }
      }
      if (json.length < 100) return null;
    }
  }

  @override
  Future<String?> readGist(String token, String id, String fileName) async {
    final (status, json) = await _call(
      token,
      'GET',
      '/gists/$id',
      missing: true,
    );
    if (status == HttpStatus.notFound) return null;
    // A file over a megabyte comes truncated; a settings file is a few
    // kilobytes.
    if (json case {'files': final Map<String, Object?> files}) {
      if (files[fileName] case {'content': final String content}) {
        return content;
      }
    }
    return null;
  }

  @override
  Future<Gist?> updateGist(
    String token,
    String id,
    String fileName,
    String content,
  ) async {
    final (status, json) = await _call(
      token,
      'PATCH',
      '/gists/$id',
      body: {
        'files': {
          fileName: {'content': content},
        },
      },
      missing: true,
    );
    if (status == HttpStatus.notFound) return null;
    return _gist(json);
  }

  @override
  Future<Gist> createGist(
    String token,
    String fileName,
    String content, {
    required String description,
  }) async {
    final (_, json) = await _call(
      token,
      'POST',
      '/gists',
      body: {
        'description': description,
        'public': false,
        'files': {
          fileName: {'content': content},
        },
      },
    );
    return _gist(json);
  }

  static Gist _gist(Object? json) => switch (json) {
    {'id': final String id, 'html_url': final String page} => Gist(
      id,
      Uri.parse(page),
    ),
    _ => throw const FormatException('not a gist'),
  };

  /// A form posted to GitHub's sign-in, answered in JSON.
  Future<Object?> _post(Uri uri, Map<String, String> form) async {
    final (status, json) = await _send(
      'POST',
      uri,
      headers: {HttpHeaders.acceptHeader: 'application/json'},
      contentType: ContentType('application', 'x-www-form-urlencoded'),
      body: Uri(queryParameters: form).query,
    );
    if (status != HttpStatus.ok) {
      throw HttpException('status $status', uri: uri);
    }
    return json;
  }

  /// A call of GitHub's REST API. [missing] lets a 404 through.
  Future<(int, Object?)> _call(
    String token,
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool missing = false,
  }) async {
    final uri = _api.replace(path: path, queryParameters: query);
    final (status, json) = await _send(
      method,
      uri,
      headers: {
        HttpHeaders.acceptHeader: 'application/vnd.github+json',
        HttpHeaders.authorizationHeader: 'Bearer $token',
        'X-GitHub-Api-Version': '2022-11-28',
      },
      contentType: body == null ? null : ContentType.json,
      body: body == null ? null : jsonEncode(body),
    );
    if (status == HttpStatus.unauthorized) throw const GitHubUnauthorized();
    if (status >= 300 && !(missing && status == HttpStatus.notFound)) {
      throw HttpException('status $status', uri: uri);
    }
    return (status, json);
  }

  Future<(int, Object?)> _send(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    ContentType? contentType,
    String? body,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20)
      ..userAgent = userAgent;
    try {
      final request = await client.openUrl(method, uri);
      headers.forEach(request.headers.set);
      if (contentType != null) request.headers.contentType = contentType;
      if (body != null) request.write(body);
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30));
      final Object? json;
      try {
        json = text.isEmpty ? null : jsonDecode(text);
      } on FormatException {
        throw HttpException('status ${response.statusCode}', uri: uri);
      }
      return (response.statusCode, json);
    } finally {
      client.close(force: true);
    }
  }
}
