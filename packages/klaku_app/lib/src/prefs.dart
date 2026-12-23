import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:klaku_agent/klaku_agent.dart';

import 'json_file.dart';

/// One setting in a [Prefs] file: its key there, its default, and what it
/// means, which is shown to agents and can label it on a settings screen.
///
/// An app lists its keys once, as constants:
///
/// ```dart
/// abstract final class KeyboardPrefs {
///   static const autocorrect = BoolPref('autocorrect', true, description: '…');
///   static const all = [autocorrect];
/// }
/// ```
///
/// {@category Settings}
@immutable
sealed class PrefKey<T> extends Pref {
  const PrefKey(super.key, {required this.initial, required super.description});

  /// The value until one is set, and whenever the file holds none, or one this
  /// version cannot read.
  final T initial;

  /// The value [json] holds for this key, or [initial] if it holds none this
  /// version can read.
  T decode(Object? json);

  /// [value] as the file holds it.
  Object? encode(T value);

  /// The JSON schema of [encode]'s value.
  Map<String, Object?> get schema;

  /// The argument an agent sets it with, or null where it cannot.
  CommandArg<Object?>? get argument;

  /// The value [argument] read, or a [CommandError] saying why it isn't one.
  T fromArgument(Object? value);

  /// A holder of this key's value, typed by [T].
  _PrefValue<T> _holder() => _PrefValue<T>(initial);
}

/// A setting of any type, so a list of an app's [PrefKey]s needs no type of
/// its own.
///
/// {@category Settings}
@immutable
sealed class Pref {
  const Pref(this.key, {required this.description});

  /// The setting's key in the file, which never changes once released.
  final String key;

  /// What the setting means, in a sentence.
  final String description;
}

/// A setting that is on or off.
///
/// {@category Settings}
class BoolPref extends PrefKey<bool> {
  const BoolPref(super.key, bool initial, {required super.description}) : super(initial: initial);

  @override
  bool decode(Object? json) => json is bool ? json : initial;

  @override
  Object? encode(bool value) => value;

  @override
  Map<String, Object?> get schema => const {'type': 'boolean'};

  @override
  CommandArg<Object?> get argument => const BoolArg('value', 'On or off.');

  @override
  bool fromArgument(Object? value) => value! as bool;
}

/// A setting that is a line of text.
///
/// {@category Settings}
class StringPref extends PrefKey<String> {
  const StringPref(super.key, String initial, {required super.description}) : super(initial: initial);

  @override
  String decode(Object? json) => json is String ? json : initial;

  @override
  Object? encode(String value) => value;

  @override
  Map<String, Object?> get schema => const {'type': 'string'};

  @override
  CommandArg<Object?> get argument => const StringArg('value', 'The text.');

  @override
  String fromArgument(Object? value) => value! as String;
}

/// A setting that is a list of lines of text, empty by default. Blank lines
/// are dropped as it is read.
///
/// {@category Settings}
class StringsPref extends PrefKey<List<String>> {
  const StringsPref(super.key, {required super.description}) : super(initial: const []);

  @override
  List<String> decode(Object? json) => json is List
      ? [
          for (final item in json)
            if (item is String && item.isNotEmpty) item,
        ]
      : initial;

  @override
  Object? encode(List<String> value) => value;

  @override
  Map<String, Object?> get schema => const {
    'type': 'array',
    'items': {'type': 'string'},
  };

  /// A list is changed by the app's own commands, not set whole.
  @override
  CommandArg<Object?>? get argument => null;

  @override
  List<String> fromArgument(Object? value) => throw CommandError('$key is not set whole');
}

/// A setting that is one of [values], stored by its name.
///
/// {@category Settings}
class ChoicePref<E extends Enum> extends PrefKey<E> {
  const ChoicePref(super.key, this.values, E initial, {required super.description}) : super(initial: initial);

  final List<E> values;

  @override
  E decode(Object? json) => values.asNameMap()[json] ?? initial;

  @override
  Object? encode(E value) => value.name;

  @override
  Map<String, Object?> get schema => {
    'type': 'string',
    'enum': [for (final value in values) value.name],
  };

  @override
  CommandArg<Object?> get argument =>
      StringArg('value', 'One of ${[for (final value in values) value.name].join(', ')}.');

  @override
  E fromArgument(Object? value) =>
      values.asNameMap()[value] ?? (throw CommandError('$key is one of ${values.map((v) => v.name).join(', ')}'));
}

/// A settings file: the values of [keys] in [file], read leniently, written a
/// key at a time, and followed as other processes change them.
///
/// Writing one key merges it into the file as it is then, so keys this version
/// does not know survive, and another process's change to another key is
/// never overwritten. Writes are made in order. A change made elsewhere, by
/// another process or by another [Prefs] over the same file in this one, is
/// read once this one's own writes are done, so a value just set never
/// flickers back.
///
/// {@category Settings}
class Prefs {
  Prefs(this.file, List<Pref> keys)
    : keys = [for (final key in keys) key as PrefKey<Object?>],
      _values = {for (final key in keys) key.key: (key as PrefKey<Object?>)._holder()};

  final JsonFile file;
  final List<PrefKey<Object?>> keys;
  final Map<String, _PrefValue<Object?>> _values;

  Future<void> _saving = Future.value();
  var _pending = 0;
  StreamSubscription<void>? _changes;
  var _closed = false;
  final _failures = StreamController<Object>.broadcast();

  /// Each write that failed, such as to a folder that cannot be written. The
  /// value set still holds for this run.
  Stream<Object> get failures => _failures.stream;

  _PrefValue<T> _holderOf<T>(PrefKey<T> key) {
    final holder = _values[key.key];
    if (holder == null) throw ArgumentError.value(key.key, 'key', 'not one of these settings');
    return holder as _PrefValue<T>;
  }

  T get<T>(PrefKey<T> key) => _holderOf(key).value;

  /// [key]'s value, as it changes.
  ValueListenable<T> watch<T>(PrefKey<T> key) => _holderOf(key);

  /// Sets [key] to [value] and writes it, unless it already has that value.
  void set<T>(PrefKey<T> key, T value) {
    final holder = _holderOf(key);
    if (!holder.change(value)) return;
    _pending++;
    _saving = _saving
        .then((_) => file.merge({key.key: key.encode(value)}))
        .catchError((Object error) {
          // The value holds for this run, and whoever listens is told.
          if (!_failures.isClosed) _failures.add(error);
        })
        .whenComplete(() => _pending--);
  }

  /// Reads the file, then follows it as it changes.
  Future<void> load() async {
    await _read();
    _changes ??= file.changes.listen((_) {
      if (_pending == 0) _read();
    });
  }

  Future<void> _read() async {
    final json = await file.readMap();
    // A write started while it read wins: what it read is older.
    if (_closed || _pending > 0) return;
    for (final key in keys) {
      _values[key.key]!.change(key.decode(json[key.key]));
    }
  }

  /// Completes once every change so far is on disk.
  Future<void> get saved => _saving;

  /// Each key as commands, for agents: `setting_<key>`, which answers its
  /// value, and where an agent can send one, `set_<key>`, which sets it.
  List<AppCommand> commands() => [
    for (final key in keys) ...[
      AppCommand(
        id: 'setting_${key.key}',
        description: '${key.description} Answers what it is now.',
        label: (_) => key.key,
        effect: CommandEffect.read,
        result: key.schema,
        run: (_) => key.encode(get(key)),
      ),
      if (key.argument case final argument?)
        AppCommand(
          id: 'set_${key.key}',
          description: 'Sets this setting: ${key.description}',
          label: (_) => key.key,
          effect: CommandEffect.change,
          arguments: [argument],
          run: (args) => set(key, key.fromArgument(args(argument))),
        ),
    ],
  ];

  /// Stops following the file, once every change so far is on disk.
  Future<void> close() async {
    _closed = true;
    await _changes?.cancel();
    await _saving;
    await _failures.close();
  }
}

/// One key's value, telling its listeners when it changes. Lists are equal
/// when their items are.
class _PrefValue<T> extends ChangeNotifier implements ValueListenable<T> {
  _PrefValue(this._value);

  T _value;

  @override
  T get value => _value;

  /// Takes [value], answering whether it differed.
  bool change(T value) {
    final same = value is List && _value is List ? listEquals(value as List, _value as List) : value == _value;
    if (same) return false;
    _value = value;
    notifyListeners();
    return true;
  }
}
