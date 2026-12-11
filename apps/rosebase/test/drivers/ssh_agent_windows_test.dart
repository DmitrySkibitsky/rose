@TestOn('windows')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rosebase/drivers/ssh/ssh_agent.dart';

/// OpenSSH's own agent, a Windows service: it must run, and the key this
/// adds to it is removed again.
void main() {
  test(
    'signs with a key of the Windows agent over its named pipe',
    () async {
      final dir = await Directory.systemTemp.createTemp('rosebase_agent');
      addTearDown(() => dir.delete(recursive: true));
      final key = p.join(dir.path, 'id_ed25519');
      // Git for Windows brings an OpenSSH that knows nothing of the service.
      final openSsh = p.join(
        Platform.environment['SystemRoot']!,
        'System32',
        'OpenSSH',
      );
      Future<void> run(String command, List<String> arguments) async {
        final result = await Process.run(
          p.join(openSsh, '$command.exe'),
          arguments,
        );
        expect(result.exitCode, 0, reason: '$command: ${result.stderr}');
      }

      await run('ssh-keygen', ['-q', '-t', 'ed25519', '-N', '', '-f', key]);
      await run('ssh-add', ['-q', key]);
      addTearDown(() => run('ssh-add', ['-q', '-d', '$key.pub']));

      // Names the call that never returns: the pipe's calls cannot be
      // interrupted, so the test process would hang without a word.
      Future<T> answered<T>(String call, Future<T> result) => result.timeout(
        const Duration(seconds: 5),
        onTimeout: () => fail('the agent does not answer: $call'),
      );
      final agent = await answered(
        'connect',
        SshAgent.connect(SshAgent.defaultPath()),
      );
      addTearDown(agent.close);
      final identities = await answered('identities', agent.identities());
      final identity = identities.singleWhere((i) => i.type == 'ssh-ed25519');
      final signature = await answered(
        'sign',
        Future.value(identity.sign(Uint8List.fromList([1, 2, 3]))),
      );
      expect(signature.encode(), isNotEmpty);
    },
    skip: Platform.environment['ROSEBASE_WINDOWS_AGENT'] == '1'
        ? null
        : 'set ROSEBASE_WINDOWS_AGENT=1 to use the OpenSSH agent service',
  );
}
