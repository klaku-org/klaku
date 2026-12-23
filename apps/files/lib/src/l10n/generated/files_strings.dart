import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'files_strings_de.dart';
import 'files_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FilesStrings
/// returned by `FilesStrings.of(context)`.
///
/// Applications need to include `FilesStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/files_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FilesStrings.localizationsDelegates,
///   supportedLocales: FilesStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the FilesStrings.supportedLocales
/// property.
abstract class FilesStrings {
  FilesStrings(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FilesStrings? of(BuildContext context) {
    return Localizations.of<FilesStrings>(context, FilesStrings);
  }

  static const LocalizationsDelegate<FilesStrings> delegate = _FilesStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('de')];

  /// Sorting, and a column: by name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// Sorting, and a column: by kind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get sortKind;

  /// Sorting: by when it last changed.
  ///
  /// In en, this message translates to:
  /// **'Last changed'**
  String get sortModified;

  /// A column: when it last changed.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get columnModified;

  /// The view menu's heading for how a folder is shown.
  ///
  /// In en, this message translates to:
  /// **'Show as'**
  String get showAs;

  /// A folder shown as tiles.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get tiles;

  /// A folder shown as a list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// The view menu's heading for the order.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// Sorting, lowest first.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get ascending;

  /// Sorting, highest first.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get descending;

  /// Tooltip of the button that opens the view menu.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// Placeholder of the search field, by the open folder's name.
  ///
  /// In en, this message translates to:
  /// **'Search {name}'**
  String searchIn(String name);

  /// Tooltip of the button that adds something to the open folder.
  ///
  /// In en, this message translates to:
  /// **'Add here'**
  String get addHere;

  /// The sheet that adds something here. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'add here'**
  String get addHereTitle;

  /// A bar action that moves what is chosen. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'move'**
  String get moveAction;

  /// A bar action that moves what is chosen to the trash. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'trash'**
  String get trashAction;

  /// While a folder is read.
  ///
  /// In en, this message translates to:
  /// **'Reading {name}'**
  String reading(String name);

  /// A tile's size.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get sizeSmall;

  /// A tile's size.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get sizeMedium;

  /// A tile's size.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get sizeWide;

  /// Opens a file or folder.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// Starts choosing several things.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choose;

  /// The menu that sets a tile's colour.
  ///
  /// In en, this message translates to:
  /// **'Icon\'s colour'**
  String get iconColour;

  /// Starts arranging the tiles.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get arrange;

  /// Renames a file or folder.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// Moves a file or folder elsewhere.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get moveTo;

  /// Adds a folder to the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Keep in the sidebar'**
  String get keepInSidebar;

  /// Moves a file or folder to the trash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get moveToTrash;

  /// Title when a search finds nothing. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'nothing found'**
  String get nothingFound;

  /// When a search in a folder finds nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {name} is called “{query}”.'**
  String nothingCalled(String name, String query);

  /// Title of the screen that asks for all-files access.
  ///
  /// In en, this message translates to:
  /// **'Your files, all of them'**
  String get accessTitle;

  /// Why Files asks for all-files access.
  ///
  /// In en, this message translates to:
  /// **'Klaku Files shows the files on your phone, and moves, renames and throws them away as you ask, so it needs your leave to use your storage.'**
  String get accessMessage;

  /// Button that asks Android for all-files access.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get allowAccess;

  /// Makes a folder; also its name until one is given.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// Button that makes the folder named.
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get make;

  /// The settings sheet's title. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'settings'**
  String get settings;

  /// Tooltip of the button that opens the settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// Above settings shared by every Klaku app.
  ///
  /// In en, this message translates to:
  /// **'For every Klaku app'**
  String get forEveryApp;

  /// The setting that lets surfaces be frosted.
  ///
  /// In en, this message translates to:
  /// **'Transparency effects'**
  String get transparency;

  /// Under the transparency setting.
  ///
  /// In en, this message translates to:
  /// **'The wallpaper shows through, frosted'**
  String get transparencyHint;

  /// The installed apps, as a page and a command. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'apps'**
  String get apps;

  /// Tooltip of the button that shows every app.
  ///
  /// In en, this message translates to:
  /// **'All apps'**
  String get allApps;

  /// Placeholder and label of the field that searches the apps.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get searchApps;

  /// Puts an app on the home screen.
  ///
  /// In en, this message translates to:
  /// **'Pin to home'**
  String get pinToHome;

  /// When a search of the apps finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No app is called “{query}”.'**
  String noAppCalled(String query);

  /// The command that starts an app. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'start'**
  String get launch;

  /// A number of files and folders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String items(int count);

  /// Tooltip of the button that ejects a device.
  ///
  /// In en, this message translates to:
  /// **'Eject {name}'**
  String ejectPlace(String name);

  /// Removes a kept folder from the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Remove from the sidebar'**
  String get removeFromSidebar;

  /// Screen reader label of the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get places;

  /// The sidebar's section of folders kept there. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'kept'**
  String get kept;

  /// The sidebar's section of removable devices. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'devices'**
  String get devices;

  /// Title of the dialog that moves something.
  ///
  /// In en, this message translates to:
  /// **'Move {what} to'**
  String moveWhatTo(String what);

  /// When nothing can be moved anywhere from here.
  ///
  /// In en, this message translates to:
  /// **'There is nowhere else to move it from here.'**
  String get nowhere;

  /// Screen reader label of the field for a name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// Under the sheet that adds something here.
  ///
  /// In en, this message translates to:
  /// **'Each one is a file in {folder}'**
  String eachIsFile(String folder);

  /// What a new folder does.
  ///
  /// In en, this message translates to:
  /// **'Opens in place'**
  String get opensInPlace;

  /// Adds an app here.
  ///
  /// In en, this message translates to:
  /// **'An app'**
  String get anApp;

  /// What adding an app makes.
  ///
  /// In en, this message translates to:
  /// **'A file that starts it'**
  String get fileThatStarts;

  /// Adds a file from another folder.
  ///
  /// In en, this message translates to:
  /// **'A file from elsewhere'**
  String get fileFromElsewhere;

  /// What adding a file from elsewhere does.
  ///
  /// In en, this message translates to:
  /// **'Moved here'**
  String get movedHere;

  /// What kind of thing a file is, by its kind's name.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, folder{Folder} text{Text} picture{Picture} app{App} other{File}}'**
  String kind(String kind);

  /// A toast's action that undoes what was done. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'undo'**
  String get undo;

  /// Opening failed; detail is the reason, as the system gives it.
  ///
  /// In en, this message translates to:
  /// **'Could not open {name}: {detail}'**
  String couldNotOpen(String name, String detail);

  /// Starting an app failed.
  ///
  /// In en, this message translates to:
  /// **'Could not start {app}: {detail}'**
  String couldNotStart(String app, String detail);

  /// An app was put on the home screen.
  ///
  /// In en, this message translates to:
  /// **'{app} is on home'**
  String pinned(String app);

  /// Putting an app on the home screen failed.
  ///
  /// In en, this message translates to:
  /// **'Could not put {app} on home: {detail}'**
  String couldNotPin(String app, String detail);

  /// Saving the settings failed.
  ///
  /// In en, this message translates to:
  /// **'Could not keep the settings: {detail}'**
  String couldNotKeepSettings(String detail);

  /// A device was ejected.
  ///
  /// In en, this message translates to:
  /// **'{device} can be taken out'**
  String canBeTakenOut(String device);

  /// Ejecting a device failed.
  ///
  /// In en, this message translates to:
  /// **'Could not eject {device}: {detail}'**
  String couldNotEject(String device, String detail);

  /// Trashing failed.
  ///
  /// In en, this message translates to:
  /// **'Could not move {name} to the trash: {detail}'**
  String couldNotTrash(String name, String detail);

  /// Something was moved to the trash; what is a name, or a number of items.
  ///
  /// In en, this message translates to:
  /// **'{what} moved to the trash'**
  String movedToTrash(String what);

  /// Something was moved; what is a name, or a number of items.
  ///
  /// In en, this message translates to:
  /// **'{what} moved to {where}'**
  String moved(String what, String where);

  /// The home folder, as a place something is moved to.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Moving failed.
  ///
  /// In en, this message translates to:
  /// **'Could not move that: {detail}'**
  String couldNotMove(String detail);

  /// Something failed for a reason the system gives.
  ///
  /// In en, this message translates to:
  /// **'That could not be done: {detail}'**
  String failed(String detail);

  /// Undoing failed.
  ///
  /// In en, this message translates to:
  /// **'Could not put {name} back: {detail}'**
  String couldNotPutBack(String name, String detail);

  /// Why a change to a folder cannot be made, by its problem's name.
  ///
  /// In en, this message translates to:
  /// **'{problem, select, badName{“{name}” is not a name a file can have.} taken{Something called “{name}” is already here.} intoItself{“{name}” cannot go inside itself.} other{Something else is where “{name}” was.}}'**
  String cannot(String problem, String name);

  /// The command that reads the open folder. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'folder'**
  String get folder;

  /// The command that opens a folder by its path. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'go to'**
  String get go;

  /// The command that goes back. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'back'**
  String get back;

  /// The command that goes forward again. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'forward'**
  String get forward;

  /// The command that opens the folder above. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'up'**
  String get up;

  /// The command that reads the folder again. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'reload'**
  String get reload;

  /// The command that searches the folder. Lowercase in English.
  ///
  /// In en, this message translates to:
  /// **'search'**
  String get search;
}

class _FilesStringsDelegate extends LocalizationsDelegate<FilesStrings> {
  const _FilesStringsDelegate();

  @override
  Future<FilesStrings> load(Locale locale) {
    return SynchronousFuture<FilesStrings>(lookupFilesStrings(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_FilesStringsDelegate old) => false;
}

FilesStrings lookupFilesStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return FilesStringsDe();
    case 'en':
      return FilesStringsEn();
  }

  throw FlutterError(
    'FilesStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
