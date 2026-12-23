// The calls between the keyboard's Dart and Android: setting the keyboard up
// (`MainActivity`) and typing into a field (`KeyboardService`). Generates
// `lib/src/data/services/keyboard.g.dart` and `Keyboard.g.kt`; run
// `dart run pigeon --input pigeons/keyboard.dart` from this app after
// changing it (the pre-commit hook checks they are current).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/data/services/keyboard.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/org/klaku/keyboard/Keyboard.g.kt',
    kotlinOptions: KotlinOptions(package: 'org.klaku.keyboard'),
    dartPackageName: 'klaku_keyboard',
  ),
)
/// The field being typed into, as Android describes it, each by the name of
/// its value in Dart's `Field`.
class FieldInfo {
  FieldInfo({required this.kind, required this.caps, required this.enter, required this.suggests});

  String kind;
  String caps;
  String enter;
  bool suggests;
}

/// Turning the keyboard on and choosing it, which only Android's own screens
/// can do.
@HostApi()
abstract class SetupHostApi {
  /// The setup step reached: `off`, `on` or `chosen`.
  String step();

  void turnOn();

  void choose();
}

/// Told when the setup step may have changed.
@FlutterApi()
abstract class SetupFlutterApi {
  void changed();
}

/// The field, through `KeyboardService`'s input connection.
@HostApi()
abstract class InputHostApi {
  /// Dart is listening: a field shown before it was is told again.
  void ready();

  /// Writes [text], replacing the [replacing] characters before the cursor.
  void write(String text, int replacing);

  void backspace();

  void enter();

  /// Plays the feedback of a key pressed.
  void tap();

  /// Opens Android's picker of keyboards.
  void choose();

  /// The newest emoji the system font draws, by the Unicode version.
  double emojiVersion();

  /// The keyboard's drawn height, in logical pixels.
  void height(double height);
}

/// What happens in the field.
@FlutterApi()
abstract class InputFlutterApi {
  /// A field started, with the text [before] the cursor.
  void start(FieldInfo field, String before);

  /// The cursor moved, with the text [before] it now.
  void cursor(String before);
}
