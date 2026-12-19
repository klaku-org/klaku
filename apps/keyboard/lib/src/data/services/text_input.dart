import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';

/// An event from the platform about the field being typed into.
sealed class InputEvent {
  const InputEvent();
}

/// A field gained focus and the keyboard was shown for it. [before] is the text
/// before the cursor.
class FieldStarted extends InputEvent {
  const FieldStarted(this.field, this.before);

  final Field field;
  final String before;
}

/// The cursor moved, or the text changed, whether by the keyboard or otherwise.
class CursorMoved extends InputEvent {
  const CursorMoved(this.before);

  final String before;
}

/// The field being typed into: what keys write to, and where field events come
/// from.
abstract interface class TextInput {
  Stream<InputEvent> get events;

  /// Writes [text] at the cursor, replacing the selection, after first deleting
  /// the [replacing] characters before the cursor (used to swap a word for a
  /// suggestion).
  Future<void> write(String text, {int replacing = 0});

  /// Deletes the selection, or the character before the cursor.
  Future<void> backspace();

  /// Sends Enter, as the field interprets it: a new line, a search, moving to
  /// the next field, etc.
  Future<void> enter();

  /// Plays haptic feedback for a key press.
  void tap();

  /// Asks the system to switch to another keyboard.
  void chooseKeyboard();

  /// The newest Unicode emoji version the system can draw. Emoji newer than its
  /// font would show as boxes.
  Future<double> emojiVersion();

  /// Reports the keyboard's drawn height in logical pixels, so the platform
  /// reserves room for it.
  void heightIs(double height);
}

/// The field on Android: `KeyboardService`'s input connection, over a channel.
class AndroidTextInput implements TextInput {
  AndroidTextInput({MethodChannel? channel}) : _channel = channel ?? const MethodChannel('org.klaku.keyboard/input') {
    _channel.setMethodCallHandler((call) async {
      final arguments = (call.arguments as Map?)?.cast<String, Object?>() ?? const {};
      final before = arguments['before'] as String? ?? '';
      switch (call.method) {
        case 'start':
          _events.add(FieldStarted(_field(arguments), before));
        case 'cursor':
          _events.add(CursorMoved(before));
      }
    });
    // The keyboard may have been shown before Dart was listening, the
    // engine started by the field that showed it.
    _channel.invokeMethod('ready');
  }

  final MethodChannel _channel;
  final _events = StreamController<InputEvent>.broadcast();

  static Field _field(Map<String, Object?> arguments) => Field(
    kind: FieldKind.values.byName(arguments['kind'] as String? ?? 'text'),
    caps: Caps.values.byName(arguments['caps'] as String? ?? 'none'),
    enter: Enter.values.byName(arguments['enter'] as String? ?? 'enter'),
    suggests: arguments['suggests'] as bool? ?? true,
  );

  @override
  Stream<InputEvent> get events => _events.stream;

  @override
  Future<void> write(String text, {int replacing = 0}) =>
      _channel.invokeMethod('write', {'text': text, 'replacing': replacing});

  @override
  Future<void> backspace() => _channel.invokeMethod('backspace');

  @override
  Future<void> enter() => _channel.invokeMethod('enter');

  @override
  void tap() => _channel.invokeMethod('tap');

  @override
  void chooseKeyboard() => _channel.invokeMethod('choose');

  @override
  void heightIs(double height) => _channel.invokeMethod('height', height);

  @override
  Future<double> emojiVersion() async => (await _channel.invokeMethod<num>('emoji'))?.toDouble() ?? 0;
}

/// A field in the page itself, backed by [controller]: for trying the keyboard
/// on the desktop and the web, and for tests.
class ControllerTextInput implements TextInput {
  ControllerTextInput(this.controller, {this.field = Field.prose}) {
    controller.addListener(_changed);
  }

  final TextEditingController controller;
  final Field field;
  final _events = StreamController<InputEvent>.broadcast();

  /// The height the keyboard last reported.
  double? height;

  /// How many key presses played haptic feedback.
  int taps = 0;

  /// How many times switching keyboards was requested.
  int chosen = 0;

  /// The actions Enter performed where it didn't insert a new line.
  final actions = <Enter>[];

  String get _before {
    final value = controller.value;
    final at = value.selection.isValid ? value.selection.start : value.text.length;
    return value.text.substring(0, at);
  }

  /// Tells the keyboard a field gained focus, as Android does.
  void start() => _events.add(FieldStarted(field, _before));

  void _changed() => _events.add(CursorMoved(_before));

  @override
  Stream<InputEvent> get events => _events.stream;

  @override
  Future<void> write(String text, {int replacing = 0}) async {
    final value = controller.value;
    final selection = value.selection.isValid ? value.selection : TextSelection.collapsed(offset: value.text.length);
    final start = selection.isCollapsed ? selection.start - replacing : selection.start;
    controller.value = TextEditingValue(
      text: value.text.replaceRange(start, selection.end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  @override
  Future<void> backspace() async {
    final value = controller.value;
    final selection = value.selection.isValid ? value.selection : TextSelection.collapsed(offset: value.text.length);
    if (selection.isCollapsed && selection.start == 0) return;
    final start = selection.isCollapsed
        ? selection.start - value.text.substring(0, selection.start).characters.last.length
        : selection.start;
    controller.value = TextEditingValue(
      text: value.text.replaceRange(start, selection.end, ''),
      selection: TextSelection.collapsed(offset: start),
    );
  }

  @override
  Future<void> enter() async {
    if (field.enter == Enter.newline) return write('\n');
    actions.add(field.enter);
  }

  @override
  void tap() => taps++;

  @override
  void chooseKeyboard() => chosen++;

  @override
  void heightIs(double height) => this.height = height;

  /// The emoji version of Noto Color Emoji, which Flutter's web build falls
  /// back to (15.1), and which desktop fonts also reach.
  @override
  Future<double> emojiVersion() async => KEmoji.drawnEverywhere;

  void dispose() {
    controller.removeListener(_changed);
    _events.close();
  }
}
