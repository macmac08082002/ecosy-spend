import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Anti-AI-Slop Gate: ZERO Unicode UI emojis in lib/**/*.dart', () {
    final emojiRegex = RegExp(
      r'[\u{1F300}-\u{1F5FF}]'
      r'|[\u{1F600}-\u{1F64F}]'
      r'|[\u{1F680}-\u{1F6FF}]'
      r'|[\u{1F700}-\u{1F77F}]'
      r'|[\u{1F780}-\u{1F7FF}]'
      r'|[\u{1F800}-\u{1F8FF}]'
      r'|[\u{1F900}-\u{1F9FF}]'
      r'|[\u{1FA00}-\u{1FAFF}]'
      r'|[\u{2600}-\u{26FF}]'
      r'|[\u{2700}-\u{27BF}]',
      unicode: true,
    );

    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final violations = <String>[];
    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        final content = entity.readAsStringSync();
        final matches = emojiRegex.allMatches(content);
        for (final m in matches) {
          violations.add('${entity.path}: forbidden emoji "${m.group(0)}"');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Found forbidden UI emojis in Flutter source:\n${violations.join('\n')}',
    );
  });
}
