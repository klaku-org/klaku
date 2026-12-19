import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// The app as a screen reader sees it, for agents: each window's semantics tree
/// as JSON, and a way to perform actions on nodes by name.
///
/// A node is anything a screen reader stops on: its `role`, its spoken `label`,
/// a `value` and `hint`, its `state` (enabled, focused, checked, …), the
/// `actions` it supports, and its `rect` in the window in logical pixels. `id`
/// is Flutter's node id, which can change when the app rebuilds; `identifier`
/// is the app's own stable name for the node. Nodes with no content and no
/// actions are omitted, and their children take their place.
abstract final class SemanticsTree {
  /// Every window's tree, as JSON.
  static List<Map<String, Object?>> windows() => [
    for (final view in RendererBinding.instance.renderViews)
      if (view.owner?.semanticsOwner?.rootSemanticsNode case final root?)
        {
          'window': view.flutterView.viewId,
          'nodes': _children(root, view.flutterView.devicePixelRatio, Matrix4.identity()),
        },
  ];

  /// Performs [action] on the node named by [target], which is matched as a
  /// Flutter node id, then as an [SemanticsData.identifier], then as a label.
  /// [action] is a [SemanticsAction] name (`tap`, `longPress`, `setText`,
  /// `increase`, …) or the label of a custom action, such as a tile's `Move
  /// up`. [argument] is the text for `setText`. Returns once the resulting
  /// frame has been drawn.
  ///
  /// Throws an [AgentError] if no node or more than one matches [target], or
  /// the node doesn't support [action].
  static Future<void> act(String target, String action, {Object? argument}) async {
    final (owner, node) = _find(target);
    var data = node.getSemanticsData();
    // A field takes text only once focused: focused first, as a screen
    // reader's user would.
    if (action == SemanticsAction.setText.name && !data.hasAction(SemanticsAction.setText)) {
      if (data.hasAction(SemanticsAction.focus)) {
        owner.performAction(node.id, SemanticsAction.focus);
        await settled();
        data = node.getSemanticsData();
      }
    }
    if (SemanticsAction.values.where((a) => a.name == action).firstOrNull case final standard?) {
      if (!data.hasAction(standard)) throw AgentError('${_describe(node)} does not take $action; ${_takes(data)}');
      owner.performAction(node.id, standard, argument);
    } else {
      final custom = [
        for (final id in data.customSemanticsActionIds ?? const <int>[])
          if (CustomSemanticsAction.getAction(id) case final a? when a.label == action) id,
      ];
      if (custom.isEmpty) throw AgentError('${_describe(node)} does not take $action; ${_takes(data)}');
      owner.performAction(node.id, SemanticsAction.customAction, custom.first);
    }
    await settled();
  }

  /// Completes once any pending frame, and the semantics trees with it, has
  /// been drawn.
  static Future<void> settled() async {
    SchedulerBinding.instance.scheduleFrame();
    await SchedulerBinding.instance.endOfFrame;
  }

  static (SemanticsOwner, SemanticsNode) _find(String target) {
    final all = <(SemanticsOwner, SemanticsNode)>[];
    for (final view in RendererBinding.instance.renderViews) {
      final owner = view.owner?.semanticsOwner;
      final root = owner?.rootSemanticsNode;
      if (owner == null || root == null) continue;
      void visit(SemanticsNode node) {
        all.add((owner, node));
        // What merges its descendants already has their words and names;
        // the platform's tree, and a screen reader, have no nodes below it.
        if (!node.mergeAllDescendantsIntoThisNode) {
          node.visitChildren((child) {
            visit(child);
            return true;
          });
        }
      }

      visit(root);
    }
    final id = int.tryParse(target);
    for (final match in <bool Function(SemanticsNode)>[
      (n) => n.id == id,
      (n) => n.getSemanticsData().identifier == target,
      (n) => n.getSemanticsData().label == target,
    ]) {
      final found = all.where((e) => match(e.$2)).toList();
      if (found.length == 1) return found.single;
      if (found.length > 1) {
        throw AgentError('${found.length} nodes answer to "$target": ${found.map((e) => _describe(e.$2)).join(', ')}');
      }
    }
    throw AgentError('No node answers to "$target"');
  }

  static List<Map<String, Object?>> _children(SemanticsNode node, double pixelRatio, Matrix4 transform) {
    if (node.mergeAllDescendantsIntoThisNode) return const [];
    final nodes = <Map<String, Object?>>[];
    node.visitChildren((child) {
      nodes.addAll(_nodes(child, pixelRatio, transform));
      return true;
    });
    return nodes;
  }

  /// [node] as JSON. A node with no content and no actions is replaced by its
  /// children; a hidden node yields nothing.
  static List<Map<String, Object?>> _nodes(SemanticsNode node, double pixelRatio, Matrix4 parent) {
    final data = node.getSemanticsData();
    if (data.flagsCollection.isHidden || node.isInvisible) return const [];
    final transform = node.transform == null ? parent : parent.multiplied(node.transform!);
    final children = _children(node, pixelRatio, transform);
    final role = _role(data);
    final state = _state(data);
    final actions = _actions(data);
    if (data.label.isEmpty && data.value.isEmpty && data.identifier.isEmpty && actions.isEmpty && role == null) {
      return children;
    }
    final rect = MatrixUtils.transformRect(transform, data.rect);
    double logical(double v) => (v / pixelRatio).roundToDouble();
    return [
      {
        'id': node.id,
        if (data.identifier.isNotEmpty) 'identifier': data.identifier,
        'role': ?role,
        if (data.label.isNotEmpty) 'label': data.label,
        if (data.value.isNotEmpty) 'value': data.value,
        if (data.hint.isNotEmpty) 'hint': data.hint,
        if (data.tooltip.isNotEmpty) 'tooltip': data.tooltip,
        if (state.isNotEmpty) 'state': state,
        if (actions.isNotEmpty) 'actions': actions,
        'rect': [logical(rect.left), logical(rect.top), logical(rect.width), logical(rect.height)],
        if (children.isNotEmpty) 'children': children,
      },
    ];
  }

  static String? _role(SemanticsData data) {
    final flags = data.flagsCollection;
    if (data.role != SemanticsRole.none) return data.role.name;
    if (flags.isTextField) return 'textField';
    if (flags.isSlider) return 'slider';
    if (flags.isLink) return 'link';
    if (flags.isChecked != CheckedState.none) return flags.isInMutuallyExclusiveGroup ? 'radio' : 'checkbox';
    if (flags.isToggled != Tristate.none) return 'switch';
    if (flags.isButton) return 'button';
    if (flags.isHeader) return 'header';
    if (flags.isImage) return 'image';
    if (flags.scopesRoute) return 'route';
    return null;
  }

  static List<String> _state(SemanticsData data) {
    final flags = data.flagsCollection;
    return [
      if (flags.isEnabled == Tristate.isFalse) 'disabled',
      if (flags.isFocused == Tristate.isTrue) 'focused',
      if (flags.isSelected == Tristate.isTrue) 'selected',
      if (flags.isChecked == CheckedState.isTrue) 'checked',
      if (flags.isChecked == CheckedState.mixed) 'mixed',
      if (flags.isToggled == Tristate.isTrue) 'on',
      if (flags.isExpanded == Tristate.isTrue) 'expanded',
      if (flags.isExpanded == Tristate.isFalse) 'collapsed',
      if (flags.isReadOnly) 'readOnly',
      if (flags.isObscured) 'obscured',
      if (flags.isLiveRegion) 'live',
    ];
  }

  /// The actions an agent can perform on a node: those a screen reader would
  /// offer, excluding actions that only move the screen reader's own focus.
  static List<String> _actions(SemanticsData data) => [
    for (final action in SemanticsAction.values)
      if (data.hasAction(action) && !_screenReaderOnly.contains(action) && action != SemanticsAction.customAction)
        action.name,
    for (final id in data.customSemanticsActionIds ?? const <int>[]) ?CustomSemanticsAction.getAction(id)?.label,
  ];

  static const _screenReaderOnly = {
    SemanticsAction.didGainAccessibilityFocus,
    SemanticsAction.didLoseAccessibilityFocus,
    SemanticsAction.showOnScreen,
    SemanticsAction.moveCursorForwardByCharacter,
    SemanticsAction.moveCursorBackwardByCharacter,
    SemanticsAction.moveCursorForwardByWord,
    SemanticsAction.moveCursorBackwardByWord,
    SemanticsAction.setSelection,
  };

  static String _takes(SemanticsData data) => switch (_actions(data)) {
    [] => 'it takes no actions',
    final actions => 'it takes ${actions.join(', ')}',
  };

  static String _describe(SemanticsNode node) {
    final data = node.getSemanticsData();
    final name = [if (data.identifier.isNotEmpty) '#${data.identifier}', if (data.label.isNotEmpty) '"${data.label}"'];
    return '${_role(data) ?? 'node'} ${node.id}${name.isEmpty ? '' : ' ${name.join(' ')}'}';
  }
}

/// A request an agent made that can't be carried out, with a message that helps
/// it ask correctly.
class AgentError implements Exception {
  AgentError(this.message);

  final String message;

  @override
  String toString() => message;
}
