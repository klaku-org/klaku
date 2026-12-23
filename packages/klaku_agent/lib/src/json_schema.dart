/// Where [value] does not fit [schema], one problem a line, each at its path:
/// the parts of JSON Schema a command's result uses (`type`, `properties`,
/// `required`, `items`, `enum`).
List<String> schemaProblems(Object? value, Map<String, Object?> schema, [String at = r'$']) {
  final problems = <String>[];
  final type = schema['type'];
  final fits = switch (type) {
    'object' => value is Map,
    'array' => value is List,
    'string' => value is String,
    'integer' => value is int,
    'number' => value is num,
    'boolean' => value is bool,
    'null' => value == null,
    _ => true,
  };
  if (!fits) return ['$at is ${_typeOf(value)}, not $type'];
  if (schema['enum'] case final List<Object?> allowed when !allowed.contains(value)) {
    problems.add('$at is $value, not one of $allowed');
  }
  if (value is Map) {
    for (final name in (schema['required'] as List? ?? const []).cast<String>()) {
      if (!value.containsKey(name)) problems.add('$at has no "$name"');
    }
    final properties = (schema['properties'] as Map? ?? const {}).cast<String, Object?>();
    for (final MapEntry(key: name, value: property) in properties.entries) {
      if (value.containsKey(name)) {
        problems.addAll(schemaProblems(value[name], (property! as Map).cast<String, Object?>(), '$at.$name'));
      }
    }
  }
  if ((value, schema['items']) case (final List<Object?> list, final Map<Object?, Object?> items)) {
    for (final (i, item) in list.indexed) {
      problems.addAll(schemaProblems(item, items.cast<String, Object?>(), '$at[$i]'));
    }
  }
  return problems;
}

String _typeOf(Object? value) => switch (value) {
  null => 'null',
  Map() => 'an object',
  List() => 'an array',
  String() => 'text',
  int() => 'an integer',
  num() => 'a number',
  bool() => 'true or false',
  _ => '${value.runtimeType}',
};
