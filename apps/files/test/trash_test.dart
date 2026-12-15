import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/services/trash.dart';

void main() {
  test('what is thrown away is kept with where it was and when, and can be put back', () async {
    final fs = MemoryFileSystem();
    await fs.file('/home/you/Desktop/Old note.md').create(recursive: true);
    await fs.file('/home/you/Documents/Old note.md').create(recursive: true);
    final trash = Trash(fs: fs, root: '/home/you/.local/share/Trash', now: () => DateTime(2026, 12, 15, 22, 14, 3));

    final first = await trash.throwAway('/home/you/Desktop/Old note.md');
    final second = await trash.throwAway('/home/you/Documents/Old note.md');
    expect(first.at, '/home/you/.local/share/Trash/files/Old note.md');
    expect(second.at, '/home/you/.local/share/Trash/files/Old note.2.md');
    expect(
      await fs.file('/home/you/.local/share/Trash/info/Old note.md.trashinfo').readAsString(),
      '[Trash Info]\nPath=/home/you/Desktop/Old%20note.md\nDeletionDate=2026-12-15T22:14:03\n',
    );
    expect(await fs.file('/home/you/Desktop/Old note.md').exists(), isFalse);

    await trash.putBack(first);
    expect(await fs.file('/home/you/Desktop/Old note.md').exists(), isTrue);
    expect(await fs.file(first.info).exists(), isFalse);
  });
}
