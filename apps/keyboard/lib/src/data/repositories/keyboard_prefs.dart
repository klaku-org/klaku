import 'package:klaku_app/klaku_app.dart';

/// The keyboard's settings, in `settings.json` in its folder. The app changes
/// them; the keyboard reads them again for each new field.
abstract final class KeyboardPrefs {
  static const autocorrect = BoolPref(
    'autocorrect',
    true,
    description: "Whether an unknown word is corrected to the word clearly intended when it's finished.",
  );

  static const all = [autocorrect];
}
