import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';

void main() {
  test('a memory platform keeps each app\'s settings under klaku/<id> in its config folder', () {
    final platform = KlakuPlatform.memory('files');
    expect(platform.folders.configRoot.path, '/config');
    expect(platform.folders.config.path, '/config/klaku/files');
    expect(platform.kind, PlatformKind.linux);
  });

  test('an app hosted by another has its own folders and shares the rest', () {
    final fs = MemoryFileSystem();
    final settings = MemorySettings();
    final desktop = KlakuPlatform.memory('desktop', kind: PlatformKind.web, fs: fs, settings: settings);
    final files = desktop.forApp('files');
    expect(files.id, 'files');
    expect(files.folders.config.path, '/config/klaku/files');
    expect(files.kind, PlatformKind.web);
    expect(files.fs, same(fs));
    expect(files.settings, same(settings));
    expect(files.appearance, same(desktop.appearance));
  });

  test('under flutter test the current platform is in memory, whatever the desktop has', () async {
    final platform = await KlakuPlatform.current('calculator');
    expect(platform.fs, isA<MemoryFileSystem>());
    expect(platform.folders.config.path, '/config/klaku/calculator');
  });
}
