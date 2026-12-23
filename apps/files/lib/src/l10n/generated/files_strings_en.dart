// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'files_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FilesStringsEn extends FilesStrings {
  FilesStringsEn([String locale = 'en']) : super(locale);

  @override
  String get sortName => 'Name';

  @override
  String get sortKind => 'Kind';

  @override
  String get sortModified => 'Last changed';

  @override
  String get columnModified => 'Modified';

  @override
  String get showAs => 'Show as';

  @override
  String get tiles => 'Tiles';

  @override
  String get list => 'List';

  @override
  String get sortBy => 'Sort by';

  @override
  String get ascending => 'Ascending';

  @override
  String get descending => 'Descending';

  @override
  String get view => 'View';

  @override
  String searchIn(String name) {
    return 'Search $name';
  }

  @override
  String get addHere => 'Add here';

  @override
  String get addHereTitle => 'add here';

  @override
  String get moveAction => 'move';

  @override
  String get trashAction => 'trash';

  @override
  String reading(String name) {
    return 'Reading $name';
  }

  @override
  String get sizeSmall => 'Small';

  @override
  String get sizeMedium => 'Medium';

  @override
  String get sizeWide => 'Wide';

  @override
  String get open => 'Open';

  @override
  String get choose => 'Choose';

  @override
  String get iconColour => 'Icon\'s colour';

  @override
  String get arrange => 'Arrange';

  @override
  String get rename => 'Rename';

  @override
  String get moveTo => 'Move to…';

  @override
  String get keepInSidebar => 'Keep in the sidebar';

  @override
  String get moveToTrash => 'Move to trash';

  @override
  String get nothingFound => 'nothing found';

  @override
  String nothingCalled(String name, String query) {
    return 'Nothing in $name is called “$query”.';
  }

  @override
  String get accessTitle => 'Your files, all of them';

  @override
  String get accessMessage =>
      'Klaku Files shows the files on your phone, and moves, renames and throws them away as you ask, so it needs your leave to use your storage.';

  @override
  String get allowAccess => 'Allow access';

  @override
  String get newFolder => 'New folder';

  @override
  String get make => 'Make';

  @override
  String get settings => 'settings';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get forEveryApp => 'For every Klaku app';

  @override
  String get transparency => 'Transparency effects';

  @override
  String get transparencyHint => 'The wallpaper shows through, frosted';

  @override
  String get apps => 'apps';

  @override
  String get allApps => 'All apps';

  @override
  String get searchApps => 'Search apps';

  @override
  String get pinToHome => 'Pin to home';

  @override
  String noAppCalled(String query) {
    return 'No app is called “$query”.';
  }

  @override
  String get launch => 'start';

  @override
  String items(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count items', one: '1 item');
    return '$_temp0';
  }

  @override
  String ejectPlace(String name) {
    return 'Eject $name';
  }

  @override
  String get removeFromSidebar => 'Remove from the sidebar';

  @override
  String get places => 'Places';

  @override
  String get kept => 'kept';

  @override
  String get devices => 'devices';

  @override
  String moveWhatTo(String what) {
    return 'Move $what to';
  }

  @override
  String get nowhere => 'There is nowhere else to move it from here.';

  @override
  String get name => 'Name';

  @override
  String eachIsFile(String folder) {
    return 'Each one is a file in $folder';
  }

  @override
  String get opensInPlace => 'Opens in place';

  @override
  String get anApp => 'An app';

  @override
  String get fileThatStarts => 'A file that starts it';

  @override
  String get fileFromElsewhere => 'A file from elsewhere';

  @override
  String get movedHere => 'Moved here';

  @override
  String kind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'folder': 'Folder',
      'text': 'Text',
      'picture': 'Picture',
      'app': 'App',
      'other': 'File',
    });
    return '$_temp0';
  }

  @override
  String get undo => 'undo';

  @override
  String couldNotOpen(String name, String detail) {
    return 'Could not open $name: $detail';
  }

  @override
  String couldNotStart(String app, String detail) {
    return 'Could not start $app: $detail';
  }

  @override
  String pinned(String app) {
    return '$app is on home';
  }

  @override
  String couldNotPin(String app, String detail) {
    return 'Could not put $app on home: $detail';
  }

  @override
  String couldNotKeepSettings(String detail) {
    return 'Could not keep the settings: $detail';
  }

  @override
  String canBeTakenOut(String device) {
    return '$device can be taken out';
  }

  @override
  String couldNotEject(String device, String detail) {
    return 'Could not eject $device: $detail';
  }

  @override
  String couldNotTrash(String name, String detail) {
    return 'Could not move $name to the trash: $detail';
  }

  @override
  String movedToTrash(String what) {
    return '$what moved to the trash';
  }

  @override
  String moved(String what, String where) {
    return '$what moved to $where';
  }

  @override
  String get home => 'Home';

  @override
  String couldNotMove(String detail) {
    return 'Could not move that: $detail';
  }

  @override
  String failed(String detail) {
    return 'That could not be done: $detail';
  }

  @override
  String couldNotPutBack(String name, String detail) {
    return 'Could not put $name back: $detail';
  }

  @override
  String cannot(String problem, String name) {
    String _temp0 = intl.Intl.selectLogic(problem, {
      'badName': '“$name” is not a name a file can have.',
      'taken': 'Something called “$name” is already here.',
      'intoItself': '“$name” cannot go inside itself.',
      'other': 'Something else is where “$name” was.',
    });
    return '$_temp0';
  }

  @override
  String get folder => 'folder';

  @override
  String get go => 'go to';

  @override
  String get back => 'back';

  @override
  String get forward => 'forward';

  @override
  String get up => 'up';

  @override
  String get reload => 'reload';

  @override
  String get search => 'search';
}
