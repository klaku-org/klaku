import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../../domain/exact.dart';
import '../../domain/number_format.dart';
import '../../domain/sum.dart';
import '../strings.dart';
import 'calculator_state.dart';

/// The calculator's state: the sum being typed, its live result, and the tape
/// of completed sums.
///
/// [input] holds the sum, whether typed into the field or entered with the
/// keypad. Both go through [formatter], which restricts it to sum characters
/// and converts operators to their typographic symbols (`×` for `*`). After a
/// sum completes, its result stays shown, and an operator typed next continues
/// from that result.
class CalculatorViewModel extends KViewModel<Never> {
  CalculatorViewModel() {
    input.addListener(_inputChanged);
  }

  final input = TextEditingController();
  late final TextInputFormatter formatter = TextInputFormatter.withFunction(_format);

  final List<TapeEntry> _tape = [];
  String _text = '';
  Evaluation _live = const Incomplete();
  Exact? _done;
  Invalid? _error;

  /// Completed sums, oldest first.
  List<TapeEntry> get tape => List.unmodifiable(_tape);

  /// The result to show: the current sum's, or the last completed sum's while
  /// nothing new has been typed.
  Exact? get answer => switch (_live) {
    Value(:final value, worked: true) => value,
    _ when _text.trim().isEmpty => _done,
    _ => null,
  };

  /// Whether [answer] is from a completed sum rather than the one being typed.
  bool get settled => _done != null && _text.trim().isEmpty;

  /// Why the last sum submitted has no result. Cleared when the sum changes.
  Invalid? get error => _error;

  /// The current state, for the view to draw.
  CalculatorState get state => CalculatorState(sum: _text, tape: tape, answer: answer, settled: settled, error: error);

  /// [answer] formatted for other apps: no thousands separators, and a hyphen
  /// for minus.
  String? get copyText => switch (answer) {
    final answer? => formatNumber(answer, grouped: false, sign: '-'),
    null => null,
  };

  static const unfinished = Invalid.unfinished;

  /// Inserts a keypad [key], replacing the selection. An operator typed right
  /// after another replaces it, unless it's a minus making the next number
  /// negative: `2 ×` then `+` gives `2 +`, but `2 ×` then `−` gives `2 × −`.
  void insert(String key) {
    var value = _current;
    final selection = value.selection;
    if (selection.isCollapsed && _binary.contains(key)) {
      final before = value.text.substring(0, selection.start).trimRight();
      final last = before.isEmpty ? null : before[before.length - 1];
      final replaces = _binary.contains(last) && !(key == minus && (last == '×' || last == '÷'));
      if (replaces) {
        value = value.copyWith(
          selection: TextSelection(baseOffset: before.length - 1, extentOffset: selection.start),
        );
      }
    }
    _replaceSelection(value, key);
  }

  /// Inserts an opening bracket where a number could start, or a closing
  /// bracket where one is open and there's something to close.
  void bracket() {
    final value = _current;
    final before = value.text.substring(0, value.selection.start).trimRight();
    final open = '('.allMatches(before).length - ')'.allMatches(before).length;
    final last = before.isEmpty ? null : before[before.length - 1];
    final closes = open > 0 && last != null && !_binary.contains(last) && last != '(';
    _replaceSelection(value, closes ? ')' : '(');
  }

  /// Toggles the sign of the number before the cursor: removes a leading minus,
  /// flips a `+` or `−` between it and the previous operand, or otherwise
  /// inserts a minus.
  void toggleSign() {
    final value = _current;
    final text = value.text;
    var start = value.selection.start;
    while (start > 0 && _numberChars.contains(text[start - 1])) {
      start -= 1;
    }
    var at = start;
    while (at > 0 && text[at - 1] == ' ') {
      at -= 1;
    }
    final sign = at > 0 ? text[at - 1] : null;
    final rest = at > 0 ? text.substring(0, at - 1).trimRight() : '';
    final binary = sign != null && rest.isNotEmpty && !_binary.contains(rest[rest.length - 1]) && !rest.endsWith('(');
    final (String edited, int shift) = switch (sign) {
      minus when !binary => ('${text.substring(0, at - 1)}${text.substring(at)}', -1),
      minus => ('${text.substring(0, at - 1)}+${text.substring(at)}', 0),
      '+' when binary => ('${text.substring(0, at - 1)}$minus${text.substring(at)}', 0),
      _ => ('${text.substring(0, start)}$minus${text.substring(start)}', 1),
    };
    final end = value.selection.end + shift;
    _set(
      TextEditingValue(
        text: edited,
        selection: TextSelection.collapsed(offset: end),
      ),
    );
  }

  /// Deletes the character before the cursor, or the selection.
  void backspace() {
    final value = _current;
    final selection = value.selection;
    if (selection.isCollapsed && selection.start == 0) return;
    final from = selection.isCollapsed ? selection.start - 1 : selection.start;
    _set(
      TextEditingValue(
        text: value.text.replaceRange(from, selection.end, ''),
        selection: TextSelection.collapsed(offset: from),
      ),
    );
  }

  /// Clears the sum. If the sum is already empty, also clears the result left
  /// on screen.
  void clear() {
    if (_text.isEmpty) {
      _done = null;
      _error = null;
      notifyListeners();
    } else {
      input.clear();
    }
  }

  /// Evaluates the sum: adds it to the tape, leaves its result on screen, and
  /// clears the field for the next sum. A bare number is taken as the result
  /// but not added to the tape.
  void equals() {
    if (_text.trim().isEmpty) return;
    switch (evaluate(_text)) {
      case Value(:final value, :final worked):
        if (worked) _tape.add(TapeEntry(tidy(_text), value));
        input.clear();
        _done = value;
      case final Invalid invalid:
        _error = invalid;
      case Incomplete():
        _error = unfinished;
    }
    notifyListeners();
  }

  /// Inserts [entry]'s result into the sum at the cursor.
  void reuse(TapeEntry entry) => _replaceSelection(_current, formatNumber(entry.value, grouped: false));

  void clearTape() {
    _tape.clear();
    notifyListeners();
  }

  static const _sum = StringArg(
    'sum',
    'The sum, as a person would type it: 12 × (3 + 4), or with * and / for × and ÷.',
  );

  /// A result as commands answer it: a plain number, as [copyText] gives it.
  static String _plain(Exact value) => formatNumber(value, grouped: false, sign: '-');

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'evaluate',
      description:
          'Works out a sum exactly, as pressing = does, keeping it on the tape. Answers its result, '
          'or why it has none.',
      label: (context) => stringsOf(context).keyEquals,
      effect: CommandEffect.change,
      arguments: const [_sum],
      result: const {
        'type': 'object',
        'properties': {
          'result': {'type': 'string', 'description': 'The result, a plain number.'},
          'error': {'type': 'string', 'description': 'Why the sum has no result.'},
        },
      },
      run: (args) {
        final sum = args(_sum);
        _set(
          TextEditingValue(
            text: sum,
            selection: TextSelection.collapsed(offset: sum.length),
          ),
        );
        equals();
        return switch ((_error, answer)) {
          (final Invalid error, _) => {'error': error.message},
          (_, final Exact value) => {'result': _plain(value)},
          _ => {'error': unfinished.message},
        };
      },
    ),
    AppCommand(
      id: 'tape',
      description: 'The sums worked out so far, oldest first, each with its result.',
      label: (context) => stringsOf(context).tape,
      effect: CommandEffect.read,
      result: const {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'sum': {'type': 'string'},
            'result': {'type': 'string'},
          },
          'required': ['sum', 'result'],
        },
      },
      run: (_) => [
        for (final entry in _tape) {'sum': entry.sum, 'result': _plain(entry.value)},
      ],
    ),
    AppCommand(
      id: 'clear',
      description: 'Clears the sum being typed, or the result shown once there is none.',
      label: (context) => stringsOf(context).keyClear,
      effect: CommandEffect.change,
      run: (_) => clear(),
    ),
    AppCommand(
      id: 'clear_tape',
      description: 'Clears the tape of every sum worked out so far.',
      label: (context) => stringsOf(context).clearTape,
      effect: CommandEffect.destroy,
      run: (_) => clearTape(),
    ),
  ];

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  static const _binary = {'+', minus, '×', '÷'};
  static const _numberChars = '0123456789.,eE';

  /// The input value with a valid selection to edit at: at the end of the text
  /// if the field has none, as before it's first focused.
  TextEditingValue get _current {
    final value = input.value;
    if (value.selection.isValid) return value;
    return value.copyWith(selection: TextSelection.collapsed(offset: value.text.length));
  }

  void _replaceSelection(TextEditingValue value, String text) {
    final selection = value.selection;
    _set(
      TextEditingValue(
        text: value.text.replaceRange(selection.start, selection.end, text),
        selection: TextSelection.collapsed(offset: selection.start + text.length),
      ),
    );
  }

  void _set(TextEditingValue proposed) => input.value = _format(input.value, proposed);

  void _inputChanged() {
    if (input.text == _text) return;
    _text = input.text;
    _live = evaluate(_text);
    _error = null;
    notifyListeners();
  }

  /// Restricts [proposed] to sum characters with typographic operators, and
  /// treats an operator typed first after a completed sum as continuing from
  /// its result.
  TextEditingValue _format(TextEditingValue old, TextEditingValue proposed) {
    final buffer = StringBuffer();
    var base = proposed.selection.baseOffset;
    var extent = proposed.selection.extentOffset;
    for (var i = 0; i < proposed.text.length; i++) {
      final char = _signs[proposed.text[i]] ?? proposed.text[i];
      if (_allowed.contains(char)) {
        buffer.write(char);
      } else {
        if (i < proposed.selection.baseOffset) base -= 1;
        if (i < proposed.selection.extentOffset) extent -= 1;
      }
    }
    var text = buffer.toString();
    final done = _done;
    if (done != null && old.text.isEmpty && text.isNotEmpty) {
      if (_binary.contains(text[0]) || text[0] == '%') {
        final prefix = formatNumber(done, grouped: false);
        text = '$prefix$text';
        base += prefix.length;
        extent += prefix.length;
      } else {
        // A new sum: the last answer has had its turn.
        _done = null;
      }
    }
    return TextEditingValue(
      text: text,
      selection: proposed.selection.isValid
          ? TextSelection(baseOffset: base, extentOffset: extent)
          : const TextSelection.collapsed(offset: -1),
    );
  }

  static const _signs = {'*': '×', 'x': '×', 'X': '×', '/': '÷', '-': minus};
  static const _allowed = '0123456789.,eE+$minus×÷%() ';
}
