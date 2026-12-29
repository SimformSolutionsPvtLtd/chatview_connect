import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Users copy the rules from either place, so both must be the same.
  for (final name in ['firestore', 'storage']) {
    test('the documentation has the current $name rules', () {
      final rules = File('doc/firebase/rules/$name-security-rules');
      final documentation = File('doc/documentation.md').readAsStringSync();
      expect(
        documentation.contains(
          '```text\n${rules.readAsStringSync().trimRight()}\n```',
        ),
        isTrue,
        reason: 'Copy ${rules.path} to doc/documentation.md',
      );
    });
  }
}
