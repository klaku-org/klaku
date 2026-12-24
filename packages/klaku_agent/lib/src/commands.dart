import 'dart:async';

import 'package:flutter/widgets.dart';

/// What a command does to the world, which tells an agent's client what it
/// may let through without asking: reads, yes; a change, maybe; what destroys,
/// never, and the app asks its person first.
///
/// {@category Commands}
enum CommandEffect { read, change, destroy }

/// An argument of a command, of any type, so a list of a command's arguments
/// needs no type of its own.
///
/// {@category Commands}
@immutable
sealed class Argument {
  const Argument(this.name, this.description, {this.optional = false});

  /// Its name in the arguments an agent sends.
  final String name;

  /// What it is, for the agent.
  final String description;

  /// Whether it may be left out. A left-out argument is told apart from one
  /// sent as null ([CommandArgs.has]).
  final bool optional;

  /// Its JSON schema.
  Map<String, Object?> get schema;
}

/// An argument of type [T], which reads its value from what an agent sent.
///
/// {@category Commands}
sealed class CommandArg<T> extends Argument {
  const CommandArg(super.name, super.description, {super.optional});

  /// [json] as this argument's value, or a [CommandError] saying why it isn't
  /// one.
  T read(Object? json);
}

/// A line of text.
///
/// {@category Commands}
class StringArg extends CommandArg<String> {
  const StringArg(super.name, super.description, {super.optional});

  @override
  Map<String, Object?> get schema => {'type': 'string', 'description': description};

  @override
  String read(Object? json) => json is String ? json : throw CommandError('"$name" is text');
}

/// A whole number.
///
/// {@category Commands}
class IntArg extends CommandArg<int> {
  const IntArg(super.name, super.description, {super.optional});

  @override
  Map<String, Object?> get schema => {'type': 'integer', 'description': description};

  @override
  int read(Object? json) => json is int ? json : throw CommandError('"$name" is a whole number');
}

/// True or false.
///
/// {@category Commands}
class BoolArg extends CommandArg<bool> {
  const BoolArg(super.name, super.description, {super.optional});

  @override
  Map<String, Object?> get schema => {'type': 'boolean', 'description': description};

  @override
  bool read(Object? json) => json is bool ? json : throw CommandError('"$name" is true or false');
}

/// One of an app's things ([AppEntity]) of [kind], by its id.
///
/// {@category Commands}
class EntityArg extends CommandArg<String> {
  const EntityArg(super.name, this.kind, super.description, {super.optional});

  final String kind;

  @override
  Map<String, Object?> get schema => {
    'type': 'string',
    'description':
        '$description The id of a $kind, as a command answers it, or as the semantics tree shows it in '
        '#$kind:<id>.',
  };

  @override
  String read(Object? json) => switch (json) {
    final String id when id.startsWith('$kind:') => id.substring(kind.length + 1),
    final String id => id,
    _ => throw CommandError('"$name" is the id of a $kind'),
  };
}

/// A thing an app's commands act on and answer: a file, a device, a tape
/// entry. A view tags the row that shows it with the semantics identifier
/// [tag], so what an agent sees in the tree is what it passes to a command.
///
/// {@category Commands}
@immutable
class AppEntity {
  const AppEntity({required this.kind, required this.id, required this.name});

  /// What sort of thing it is, such as `file` or `device`.
  final String kind;

  /// Its id among its kind, stable while it exists.
  final String id;

  /// What a person calls it.
  final String name;

  /// Its semantics identifier: `<kind>:<id>`.
  String get tag => '$kind:$id';

  Map<String, Object?> toJson() => {'kind': kind, 'id': id, 'name': name};

  /// The JSON schema of one [AppEntity] of [kind], for a command's result.
  static Map<String, Object?> schema(String kind) => {
    'type': 'object',
    'description': 'A $kind.',
    'properties': {
      'kind': {'type': 'string'},
      'id': {'type': 'string'},
      'name': {'type': 'string'},
    },
    'required': ['kind', 'id', 'name'],
  };
}

/// The arguments a command was called with, read through its [Argument]s.
///
/// {@category Commands}
class CommandArgs {
  const CommandArgs(this._json);

  final Map<String, Object?> _json;

  /// Whether [arg] was sent at all, even as null.
  bool has(Argument arg) => _json.containsKey(arg.name);

  /// [arg]'s value, which must have been sent; [optional] reads one that may
  /// not have been.
  T call<T>(CommandArg<T> arg) => arg.read(_json[arg.name]);

  /// [arg]'s value, or null where it was left out or sent as null.
  T? optional<T>(CommandArg<T> arg) => _json[arg.name] == null ? null : arg.read(_json[arg.name]);
}

/// Something wrong with how a command was called, said for the agent to put
/// right.
///
/// {@category Commands}
class CommandError implements Exception {
  const CommandError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One thing an app can do, by name, for its person (a key, a menu) and for
/// agents (its socket, `klaku agent do`, a tool in `klaku agent mcp`) alike.
///
/// {@category Commands}
@immutable
class AppCommand {
  const AppCommand({
    required this.id,
    required this.description,
    required this.label,
    required this.effect,
    required this.run,
    this.arguments = const [],
    this.result,
    this.keys = const [],
    this.enabled,
  });

  /// Its name, which never changes once released: letters, digits and `_`,
  /// such as `evaluate` or `new_folder`.
  final String id;

  /// What it does and what it answers, for an agent, in English.
  final String description;

  /// Its name for a person, in their language, as a menu or a tooltip shows
  /// it.
  final String Function(BuildContext context) label;

  final CommandEffect effect;

  final List<Argument> arguments;

  /// The JSON schema of what [run] answers, or null where it answers nothing.
  final Map<String, Object?>? result;

  /// The keys that run it, where it takes no argument.
  final List<ShortcutActivator> keys;

  /// Does it, with the arguments sent, answering what [result] describes as
  /// JSON. Throws a [CommandError] for what the agent should put right.
  final FutureOr<Object?> Function(CommandArgs args) run;

  /// Whether it can be done now; always, when null.
  final bool Function()? enabled;

  bool get isEnabled => enabled?.call() ?? true;

  /// The JSON schema of its arguments, an object of them by name.
  Map<String, Object?> get inputSchema => {
    'type': 'object',
    'properties': {for (final arg in arguments) arg.name: arg.schema},
    'required': [
      for (final arg in arguments)
        if (!arg.optional) arg.name,
    ],
    'additionalProperties': false,
  };

  /// Checks [json] against its arguments, then runs it.
  Future<Object?> call(Map<String, Object?> json) async {
    for (final name in json.keys) {
      if (!arguments.any((arg) => arg.name == name)) throw CommandError('$id takes no "$name"');
    }
    for (final arg in arguments) {
      if (!arg.optional && !json.containsKey(arg.name)) throw CommandError('$id needs "${arg.name}"');
      // Each sent is read once here, so one of the wrong type is told before
      // anything is done.
      if (json[arg.name] case final value? when arg is CommandArg<Object?>) arg.read(value);
    }
    if (!isEnabled) throw CommandError('$id cannot be done now');
    return run(CommandArgs(json));
  }

  /// How the socket describes it.
  Map<String, Object?> describe() => {
    'id': id,
    'description': description,
    'effect': effect.name,
    'inputSchema': inputSchema,
    'outputSchema': ?result,
    'enabled': isEnabled,
  };
}

/// The commands an app can do now, gathered from what is mounted: the app's
/// own and each screen's. One per engine.
///
/// {@category Commands}
class CommandRegistry {
  CommandRegistry._();

  static final instance = CommandRegistry._();

  final _scopes = <_Scope>[];
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Each time the commands change.
  Stream<void> get changes => _changes.stream;

  /// Adds [commands] for [owner] (a scope, removed with [remove]), asking
  /// [confirm] before an agent's call to one that destroys. Later owners come
  /// first: an inner screen's commands over the app's.
  void add(Object owner, List<AppCommand> commands, {required Future<bool> Function(AppCommand command) confirm}) {
    _scopes.add(_Scope(owner, commands, confirm));
    _changes.add(null);
  }

  void remove(Object owner) {
    _scopes.removeWhere((scope) => scope.owner == owner);
    _changes.add(null);
  }

  /// Every command, the innermost first, each id once.
  List<AppCommand> get commands {
    final seen = <String>{};
    return [
      for (final scope in _scopes.reversed)
        for (final command in scope.commands)
          if (seen.add(command.id)) command,
    ];
  }

  /// Does the command [id] for an agent with [arguments]: a [CommandError] if
  /// there is none, or it is called wrong, or its person says no.
  Future<Object?> run(String id, Map<String, Object?> arguments) async {
    for (final scope in _scopes.reversed) {
      for (final command in scope.commands) {
        if (command.id != id) continue;
        if (command.effect == CommandEffect.destroy && !await scope.confirm(command)) {
          throw const CommandError('The person said no');
        }
        return command(arguments);
      }
    }
    throw CommandError('No command $id here now; ask for the commands to see which there are');
  }
}

class _Scope {
  _Scope(this.owner, this.commands, this.confirm);

  final Object owner;
  final List<AppCommand> commands;
  final Future<bool> Function(AppCommand command) confirm;
}
