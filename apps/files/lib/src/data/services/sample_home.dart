import 'package:file/file.dart';

/// Writes a home folder with some sample files to [fs] at [home], for the web
/// demo and tests.
Future<void> writeSampleHome(FileSystem fs, String home) async {
  Future<void> write(String path, String text) async {
    final file = fs.file(fs.path.join(home, path));
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }

  await write('Desktop/Groceries.md', '# Groceries\n\n- oat milk\n- lemons\n- rice\n- something for Friday\n');
  await write('Desktop/Trips/Packing.md', '# Packing\n\nPassports, adapter, the good walking shoes, sun cream\n');
  await write('Desktop/Trips/Itinerary.md', '# Itinerary\n\nFri: train 08:14 · Sat: Belém · Sun: Sintra if dry\n');
  await write('Desktop/Trips/Tickets.pdf', '%PDF-1.7\n');
  await write('Desktop/Trips/Lisbon/Places to eat.md', 'Taberna da Rua das Flores; O Velho Eurico, book ahead\n');
  await write('Desktop/Lease 2026.pdf', '%PDF-1.7\n');
  await write(
    'Desktop/Calculator.desktop',
    '[Desktop Entry]\nType=Application\nName=Calculator\nExec=klaku-calculator\nIcon=org.klaku.Calculator\n',
  );
  await write('Documents/Letters/To the council.md', '# To the council\n\nAbout the bins on Leith Walk.\n');
  await write('Documents/Taxes 2025.ods', 'PK');
  await write('Downloads/manual.pdf', '%PDF-1.7\n');
  await fs.directory(fs.path.join(home, 'Pictures')).create(recursive: true);
  await fs.directory(fs.path.join(home, 'Music')).create(recursive: true);
  await write(
    '.config/user-dirs.dirs',
    'XDG_DESKTOP_DIR="\$HOME/Desktop"\nXDG_DOCUMENTS_DIR="\$HOME/Documents"\nXDG_DOWNLOAD_DIR="\$HOME/Downloads"\nXDG_MUSIC_DIR="\$HOME/Music"\nXDG_PICTURES_DIR="\$HOME/Pictures"\nXDG_VIDEOS_DIR="\$HOME/Videos"\n',
  );
}
