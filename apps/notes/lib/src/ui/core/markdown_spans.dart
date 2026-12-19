import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/markdown/markdown.dart' as md;

/// [source] styled by its markdown, every character of it kept.
///
/// Markers are drawn at no size rather than taken out, so the spans can stand
/// in for the text of an editable field: where the caret is in the spans is
/// where it is in the source. Those of whatever [reveal] touches show, faded,
/// as in Obsidian's live preview, so the markdown being edited can be seen;
/// with no [reveal] the note reads as rendered.
///
/// A bullet's `-` is drawn as a dot and a task's `[ ]` as a checkbox, each a
/// widget standing in for exactly one character, so the caret still counts
/// true. [onToggleTask] is called with where a tapped checkbox's `[` is; with
/// none, checkboxes are only drawn. Numbers, quote bars and rules show as
/// typed: they read as what they are.
///
/// [style] is the body text, at the size the person chose; [colors] are the
/// roles of the ground the note is on, which everything is drawn in: markup
/// faint, quotes and done tasks muted, a task's box edged as a control is.
/// Headings and code are [KProse]'s, at the body's size.
/// [titleStyle], if given, is how a `# ` heading is drawn, the level that
/// titles a note; without it, a heading is set larger and bold as the others.
/// [composing] is underlined, as an input method expects.
TextSpan markdownSpans(
  String source, {
  required TextStyle style,
  required KColors colors,
  List<md.Block>? blocks,
  TextSelection? reveal,
  TextRange? composing,
  ValueChanged<int>? onToggleTask,
  TextStyle? titleStyle,
}) {
  final marks = _Marks(source, style, colors, reveal, onToggleTask, titleStyle);
  for (final block in blocks ?? md.parseMarkdown(source)) {
    marks.block(block);
  }
  if (composing != null && composing.isValid && !composing.isCollapsed) {
    marks.add(composing.start, composing.end, const TextStyle(decoration: TextDecoration.underline));
  }
  return TextSpan(style: style, children: marks.spans());
}

/// The styles of a source's ranges, in the order they apply: a later one
/// wins where they disagree, so a block's style goes in before its words'.
class _Marks {
  _Marks(this.source, TextStyle style, this.colors, this.reveal, this.onToggleTask, this.titleStyle)
    : fontSize = style.fontSize ?? 15,
      prose = KTypography.standard.prose(style.fontSize ?? 15);

  final String source;
  final TextSelection? reveal;
  final ValueChanged<int>? onToggleTask;
  final TextStyle? titleStyle;
  final KColors colors;
  final double fontSize;
  final KProse prose;
  final _marks = <(int, int, TextStyle)>[];

  /// Characters drawn as a widget instead, by offset.
  final _widgets = <int, MarkerSpan Function(TextStyle style)>{};

  late final faded = TextStyle(color: colors.inkFaint);
  late final inked = TextStyle(color: colors.ink);
  late final _mono = prose.code;
  late final code = _mono.copyWith(backgroundColor: colors.surfaceSunken);

  void add(int start, int end, TextStyle style) {
    if (end > start) _marks.add((start, end, style));
  }

  /// Drawn at no size: there for the caret, not for the eye.
  // Without its own spacing, which the theme may set and which would still
  // be added after every invisible character.
  static const _hidden = TextStyle(
    // klaku: no size at all, for a marker there for the caret, not the eye.
    fontSize: 0.001,
    letterSpacing: 0,
    wordSpacing: 0,
    color: Color(0x00000000),
    backgroundColor: Color(0x00000000),
  );

  /// Whether the caret or selection is in or against [start]..[end].
  bool touched(int start, int end) {
    final reveal = this.reveal;
    return reveal != null && reveal.isValid && reveal.start <= end && reveal.end >= start;
  }

  /// [from]..[to], a marker of the node [start]..[end]: faded while that
  /// node is touched, hidden otherwise.
  void marker(int from, int to, {required int start, required int end}) =>
      add(from, to, touched(start, end) ? faded : _hidden);

  void block(md.Block block) {
    switch (block) {
      case md.Heading(:final level, :final markerEnd, :final content):
        add(
          block.start,
          block.end,
          level == 1 && titleStyle != null
              ? titleStyle!
              : switch (level) {
                  1 => prose.heading1,
                  2 => prose.heading2,
                  _ => prose.heading3,
                },
        );
        marker(block.start, markerEnd, start: block.start, end: block.end);
        inlines(content);
      case md.Paragraph(:final content):
        inlines(content);
      case md.ListItem(:final ordered, :final markerStart, :final markerEnd, :final checkbox, :final children):
        add(markerStart, markerEnd, TextStyle(color: colors.inkMuted, fontWeight: FontWeight.w700));
        // The raw marker shows while the caret is against it, so it can be
        // deleted or changed; typing after it keeps the dot.
        // A task's box is its bullet; the `-` before it goes, space and all.
        if (!touched(markerStart, markerEnd)) {
          if (checkbox != null) {
            add(markerStart, checkbox.start, _hidden);
          } else if (!ordered) {
            _widgets[markerStart] = (style) => MarkerSpan.bullet(fontSize, colors.inkMuted);
          }
        }
        if (checkbox != null) {
          add(checkbox.start, checkbox.end, _mono.copyWith(color: colors.inkMuted));
          if (!touched(checkbox.start, checkbox.end)) {
            add(checkbox.start + 1, checkbox.end, _hidden);
            // Named for the task, so a screen reader, or an agent, can say
            // which box it is.
            final task = switch (children.firstOrNull) {
              md.Paragraph(:final start, :final end) =>
                source.substring(start, end).replaceAll(RegExp(r'[*_`~]'), '').trim(),
              _ => '',
            };
            _widgets[checkbox.start] = (style) => MarkerSpan.checkbox(
              fontSize,
              colors,
              label: task.isEmpty ? 'Task' : task,
              checked: checkbox.checked,
              onTap: onToggleTask == null ? null : () => onToggleTask!(checkbox.start),
            );
          }
          // Done is the task's own words, not the items nested under it.
          if (children.firstOrNull case md.Paragraph(:final start, :final end) when checkbox.checked) {
            add(start, end, TextStyle(color: colors.inkMuted, decoration: TextDecoration.lineThrough));
          }
        }
        children.forEach(this.block);
      case md.Quote(:final markers, :final children):
        add(block.start, block.end, TextStyle(color: colors.inkMuted, fontStyle: FontStyle.italic));
        for (final marker in markers) {
          add(marker.start, marker.end, faded);
        }
        children.forEach(this.block);
      case md.CodeBlock(:final codeEnd):
        add(block.start, block.end, _mono);
        // The fences, each a line of its own, which stays when they are hidden:
        // every line keeps the field's strut, or the caret would not sit
        // level along a line. An unclosed block has no fence after.
        final fenceEnd = source.indexOf('\n', block.start);
        marker(
          block.start,
          fenceEnd < 0 || fenceEnd > block.end ? block.end : fenceEnd,
          start: block.start,
          end: block.end,
        );
        if (codeEnd < block.end && codeEnd > block.start) {
          final closing = source.lastIndexOf('\n', block.end - 1) + 1;
          if (closing > block.start) marker(closing, block.end, start: block.start, end: block.end);
        }
      case md.Table(:final header, :final rows):
        // Monospace, so the columns line up as they are typed; the pipes and
        // the `---` row fade, the cells do not. Hiding the `---` row would
        // leave an empty line under the header.
        add(block.start, block.end, _mono.merge(faded));
        for (final (i, row) in [header, ...rows].indexed) {
          for (final cell in row.cells) {
            add(cell.start, cell.end, i == 0 ? inked.copyWith(fontWeight: FontWeight.w700) : inked);
            inlines(cell.content);
          }
        }
      case md.Rule():
        add(block.start, block.end, faded);
    }
  }

  void inlines(List<md.Inline> inlines) {
    for (final inline in inlines) {
      switch (inline) {
        case md.Plain():
          break;
        case md.Escape(:final start, :final end):
          marker(start, start + 1, start: start, end: end);
        case md.Code(:final codeStart, :final codeEnd):
          add(inline.start, inline.end, code);
          marker(inline.start, codeStart, start: inline.start, end: inline.end);
          marker(codeEnd, inline.end, start: inline.start, end: inline.end);
        case md.Image(:final altStart, :final altEnd):
          add(altStart, altEnd, inked.copyWith(fontStyle: FontStyle.italic));
          marker(inline.start, altStart, start: inline.start, end: inline.end);
          marker(altEnd, inline.end, start: inline.start, end: inline.end);
        case md.Span(:final contentStart, :final contentEnd, :final children):
          add(inline.start, inline.end, switch (inline) {
            md.Strong() => const TextStyle(fontWeight: FontWeight.w700),
            md.Emphasis() => const TextStyle(fontStyle: FontStyle.italic),
            md.Strikethrough() => TextStyle(decoration: TextDecoration.lineThrough, decorationColor: colors.ink),
            md.Link() => TextStyle(decoration: TextDecoration.underline, decorationColor: colors.ruleStrong),
          });
          marker(inline.start, contentStart, start: inline.start, end: inline.end);
          marker(contentEnd, inline.end, start: inline.start, end: inline.end);
          this.inlines(children);
      }
    }
  }

  /// The source cut wherever a style starts or stops, each piece styled by
  /// every mark over it.
  List<InlineSpan> spans() {
    final cuts = {
      0,
      source.length,
      for (final (start, end, _) in _marks) ...[start, end],
      for (final at in _widgets.keys) ...[at, at + 1],
    }.toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < cuts.length - 1; i++) {
      final (from, to) = (cuts[i], cuts[i + 1]);
      TextStyle? style;
      for (final (start, end, mark) in _marks) {
        if (start <= from && to <= end) style = style == null ? mark : _merge(style, mark);
      }
      final widget = _widgets[from];
      spans.add(
        widget != null ? widget(style ?? const TextStyle()) : TextSpan(text: source.substring(from, to), style: style),
      );
    }
    return spans;
  }

  /// [b] over [a], except that lines through and under add up.
  static TextStyle _merge(TextStyle a, TextStyle b) {
    final merged = a.merge(b);
    if (a.decoration == null || b.decoration == null) return merged;
    return merged.copyWith(decoration: TextDecoration.combine([a.decoration!, b.decoration!]));
  }
}

/// A marker drawn as a widget: one character of the source, at a size known
/// before layout, so a [TextPainter] measuring the spans can be told it.
class MarkerSpan extends WidgetSpan {
  const MarkerSpan._({required this.size, required super.child, super.style})
    : super(alignment: PlaceholderAlignment.middle);

  /// A bullet's dot in [color], a little narrower than the `-` it stands for.
  factory MarkerSpan.bullet(double fontSize, Color color, {TextStyle? style}) {
    final size = Size(fontSize * 0.6, fontSize);
    final dot = fontSize * 0.3;
    return MarkerSpan._(
      size: size,
      style: style,
      child: SizedBox.fromSize(
        size: size,
        child: Center(
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }

  /// A task's box, edged as a control is on [colors]' ground and ticked in
  /// its ink when [checked]; tapping it calls [onTap]. A screen reader calls
  /// it [label], the task's words.
  factory MarkerSpan.checkbox(
    double fontSize,
    KColors colors, {
    required String label,
    required bool checked,
    VoidCallback? onTap,
    TextStyle? style,
  }) {
    final size = Size(fontSize * 1.1, fontSize);
    final box = fontSize * 0.9;
    return MarkerSpan._(
      size: size,
      style: style,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          excludeFromSemantics: true,
          child: Semantics(
            container: true,
            label: label,
            checked: checked,
            onTap: onTap,
            child: SizedBox.fromSize(
              size: size,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: box,
                  height: box,
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.ruleStrong, width: KStroke.control),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: checked ? Icon(KIcons.check, size: box * 0.85, color: colors.ink) : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final Size size;

  PlaceholderDimensions get dimensions => PlaceholderDimensions(size: size, alignment: alignment);
}

/// The sizes of the markers drawn as widgets in [span], in order, which a
/// [TextPainter] needs before it can lay the spans out.
List<PlaceholderDimensions> markerDimensions(InlineSpan span) {
  final dimensions = <PlaceholderDimensions>[];
  span.visitChildren((child) {
    if (child is MarkerSpan) dimensions.add(child.dimensions);
    return true;
  });
  return dimensions;
}
