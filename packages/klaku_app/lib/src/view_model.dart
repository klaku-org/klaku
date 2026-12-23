import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'agent_confirm.dart';

/// A screen's logic and state, which its page draws as it changes: what every
/// Klaku view model shares.
///
/// It tells the person things as notices of its own type [N], such as
/// something done that can be undone, which its [ViewModelScope] shows as
/// toasts. It tracks work in progress by key with [run], so a view can show a
/// button busy. Once disposed it notifies and tells nothing, so async work
/// that finishes late needs no flag of its own.
///
/// {@category View models}
abstract class KViewModel<N> extends ChangeNotifier {
  final _notices = StreamController<N>.broadcast();
  final _running = <Object>{};
  var _disposed = false;

  /// Reads what the view model needs. Called by a `create` [ViewModelScope]
  /// when it makes the view model, and again by anything that retries, so it
  /// must be safe to call twice.
  Future<void> start() async {}

  /// Messages for the person, as they occur.
  Stream<N> get notices => _notices.stream;

  /// What the screen can do, by name, for its person's keys and for agents,
  /// while its [ViewModelScope] is mounted.
  List<AppCommand> get commands => const [];

  /// Whether [dispose] has been called.
  @protected
  bool get disposed => _disposed;

  /// Tells the person [notice], unless the view model is disposed.
  @protected
  void tell(N notice) {
    if (!_disposed) _notices.add(notice);
  }

  /// Runs [work] under [key], so [running] answers true for it meanwhile, and
  /// listeners hear when it starts and when it stops. An [Exception] it throws
  /// becomes [onError]'s notice, and the answer null; without [onError], it is
  /// thrown on.
  @protected
  Future<R?> run<R>(Object key, Future<R> Function() work, {N Function(Exception error)? onError}) async {
    _running.add(key);
    notifyListeners();
    try {
      return await work();
    } on Exception catch (error) {
      if (onError == null) rethrow;
      tell(onError(error));
      return null;
    } finally {
      _running.remove(key);
      notifyListeners();
    }
  }

  /// Whether work started by [run] under [key] is still going.
  bool running(Object key) => _running.contains(key);

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  @mustCallSuper
  void dispose() {
    _disposed = true;
    _notices.close();
    super.dispose();
  }
}

/// Builds a screen from its view model, drawn again as it changes, and shows
/// its notices as toasts. While mounted, its view model's commands can be
/// done: by their keys, and by agents (an agent's call to one that destroys
/// asks the person first).
///
/// With [ViewModelScope.new], the scope makes the view model, starts it, and
/// disposes it when the scope goes. With [ViewModelScope.value], the view
/// model was made elsewhere (by `main`, a host, or the page that pushed this
/// one) and is neither started nor disposed here.
///
/// {@category View models}
class ViewModelScope<VM extends KViewModel<N>, N> extends StatefulWidget {
  /// Makes the view model with [create], starts it, and disposes it with the
  /// scope.
  const ViewModelScope({required VM Function() this.create, required this.builder, this.toast, super.key})
    : value = null;

  /// A view model made and owned elsewhere.
  const ViewModelScope.value({required VM this.value, required this.builder, this.toast, super.key}) : create = null;

  final VM Function()? create;
  final VM? value;

  /// Builds the screen from the view model, each time it changes.
  final Widget Function(BuildContext context, VM viewModel) builder;

  /// How a notice is shown. Null shows none. Write the notice's type on its
  /// parameter (`(context, FilesNotice notice) => …`): Dart takes the scope's
  /// [N] from it, not from the view model's.
  final KToast Function(BuildContext context, N notice)? toast;

  @override
  State<ViewModelScope<VM, N>> createState() => _ViewModelScopeState<VM, N>();
}

class _ViewModelScopeState<VM extends KViewModel<N>, N> extends State<ViewModelScope<VM, N>> {
  late VM _viewModel;
  StreamSubscription<N>? _notices;

  bool get _owns => widget.create != null;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.create?.call() ?? widget.value!;
    if (_owns) unawaited(_viewModel.start());
    _listen();
    _register();
  }

  void _register() => CommandRegistry.instance.add(
    this,
    _viewModel.commands,
    confirm: (command) async => mounted && await confirmForAgent(context, command),
  );

  @override
  void didUpdateWidget(ViewModelScope<VM, N> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_owns && widget.value != oldWidget.value) {
      _viewModel = widget.value!;
      _notices?.cancel();
      _listen();
      CommandRegistry.instance.remove(this);
      _register();
    }
  }

  void _listen() {
    _notices = _viewModel.notices.listen((notice) {
      if (!mounted) return;
      if (widget.toast?.call(context, notice) case final toast?) showKToast(context, toast);
    });
  }

  @override
  void dispose() {
    _notices?.cancel();
    CommandRegistry.instance.remove(this);
    if (_owns) _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => widget.builder(context, _viewModel),
    );
    final keys = {
      for (final command in _viewModel.commands)
        for (final key in command.keys)
          key: () {
            // A key does nothing where the command cannot be done now.
            if (command.isEnabled) command(const {}).ignore();
          },
    };
    if (keys.isEmpty) return screen;
    return CallbackShortcuts(
      bindings: keys,
      child: Focus(autofocus: true, child: screen),
    );
  }
}
