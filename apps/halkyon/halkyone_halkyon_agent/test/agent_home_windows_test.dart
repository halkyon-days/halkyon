import 'dart:io';

import 'package:halkyone_halkyon_agent/src/agent_home.dart';
import 'package:test/test.dart';

/// On Windows the agent refuses to start (the developer's, 30 Nov 2026): it
/// keeps its token and keys as ssh keeps keys, by POSIX modes, which Windows
/// doesn't keep, so it runs on Linux or macOS, on Windows in WSL.
void main() {
  test('on Windows the home is refused, saying where the agent runs, and '
      'nothing is made', () async {
    final root = await Directory.systemTemp.createTemp('agent_home_windows');
    addTearDown(() => root.delete(recursive: true));

    await expectLater(
      AgentHome.open(root, Uri.parse('https://halkyon.li/'), windows: true),
      throwsA(
        isA<AgentHomeRefused>().having(
          (refused) => refused.message,
          'message',
          allOf(contains('Linux or macOS'), contains('WSL')),
        ),
      ),
    );
    expect(root.listSync(), isEmpty);
  });
}
