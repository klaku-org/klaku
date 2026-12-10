import 'dart:async';

import 'package:file/memory.dart';
import 'package:klaku_launcher/src/data/repositories/app_catalog.dart';
import 'package:klaku_launcher/src/data/repositories/start_store.dart';
import 'package:klaku_launcher/src/data/services/home_button.dart';
import 'package:klaku_launcher/src/data/services/sample_app_source.dart';
import 'package:klaku_launcher/src/data/services/start_file.dart';
import 'package:klaku_launcher/src/ui/home/home_view_model.dart';

/// A Home button a test presses.
class FakeHomeButton implements HomeButton {
  final _presses = StreamController<void>.broadcast();

  void press() => _presses.add(null);

  @override
  Stream<void> get presses => _presses.stream;
}

/// A home screen over sample apps, its start kept in memory.
class Fixture {
  Fixture() {
    viewModel = HomeViewModel(catalog: AppCatalog(source), start: StartStore(startFile), home: home);
  }

  final source = SampleAppSource();
  final fs = MemoryFileSystem();
  late final startFile = StartFile(fs.file('/launcher/start.json'));
  final home = FakeHomeButton();
  late final HomeViewModel viewModel;
}
