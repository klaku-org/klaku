import 'package:klaku_ui/testing.dart';

void main() => testAppRules(
  platformFree: [
    'lib/src/domain',
    'lib/src/data/repositories',
    'lib/src/ui',
    'lib/src/sample_notes.dart',
    'lib/notes.dart',
  ],
);
