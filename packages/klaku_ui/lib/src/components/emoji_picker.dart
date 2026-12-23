import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../emoji/emoji.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// An emoji picker: emoji in Unicode's groups, under a bar of group icons, with
/// recently used emoji first. Pressing a group in the bar scrolls to it.
/// Long-pressing an emoji that has skin tones shows them in a row above it, and
/// the chosen tone is used from then on.
///
/// Nothing in it takes focus from the field being typed into.
///
/// {@category Content}
class KEmojiPicker extends StatefulWidget {
  const KEmojiPicker({
    required this.groups,
    required this.recent,
    required this.shown,
    required this.onEmoji,
    super.key,
  });

  /// Unicode's emoji groups, limited to emoji the system can draw.
  final List<KEmojiGroup> groups;

  /// Recently used emoji, most recent first, shown in their own section.
  final List<KEmoji> recent;

  /// How an emoji is displayed: in its last chosen skin tone.
  final KEmoji Function(KEmoji emoji) shown;

  /// Called when an emoji is pressed, or a skin tone of [of] is chosen.
  final void Function(KEmoji emoji, KEmoji? of) onEmoji;

  /// Height of the group bar.
  static const barHeight = KSpace.s40;

  /// Minimum width and height of an emoji cell.
  static const cell = KSpace.s40 + KSpace.s4;

  /// Height of a group's name header.
  static const headerHeight = KSpace.s24;

  @override
  State<KEmojiPicker> createState() => _KEmojiPickerState();
}

/// A run of emoji under a heading: a Unicode group, or the recent emoji.
typedef _Section = ({String name, IconData icon, List<KEmoji> emoji, bool recent});

class _KEmojiPickerState extends State<KEmojiPicker> {
  final _scroll = ScrollController();
  final _stack = GlobalKey();

  /// The section currently scrolled to, by name. The recent section, which
  /// appears first once an emoji is used, shifts the others down.
  String? _at;

  /// The emoji being held with its tones shown, and its position.
  (KEmoji, Rect)? _held;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_Section> get _sections => [
    if (widget.recent.isNotEmpty) (name: 'recent', icon: KIcons.clock, emoji: widget.recent, recent: true),
    for (final group in widget.groups)
      if (group.emoji.isNotEmpty)
        (name: group.name.toLowerCase(), icon: _icons[group.name] ?? KIcons.smile, emoji: group.emoji, recent: false),
  ];

  static const _icons = {
    'Smileys & Emotion': KIcons.smile,
    'People & Body': KIcons.hand,
    'Animals & Nature': KIcons.pawPrint,
    'Food & Drink': KIcons.apple,
    'Travel & Places': KIcons.plane,
    'Activities': KIcons.volleyball,
    'Objects': KIcons.lightbulb,
    'Symbols': KIcons.heart,
    'Flags': KIcons.flag,
  };

  /// Where each section starts in the scroll view, with [columns] emoji per
  /// row.
  List<double> _starts(List<_Section> sections, int columns) {
    final starts = <double>[];
    var at = 0.0;
    for (final section in sections) {
      starts.add(at);
      at += KEmojiPicker.headerHeight + (section.emoji.length / columns).ceil() * KEmojiPicker.cell;
    }
    return starts;
  }

  /// The section scrolled to, and its start offset, at the last layout.
  (String, double)? _atStart;

  /// Keeps the visible content in place when sections above it grow or shrink,
  /// e.g. when the recent section appears after the first emoji is used.
  void _keepPlace(List<_Section> sections, List<double> starts) {
    final at = sections.indexWhere((s) => s.name == _at);
    if (at < 0) return;
    final was = _atStart;
    _atStart = (sections[at].name, starts[at]);
    final moved = was != null && was.$1 == sections[at].name ? starts[at] - was.$2 : 0.0;
    if (moved == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo((_scroll.offset + moved).clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  void _hold(KEmoji emoji, BuildContext cell) {
    final box = cell.findRenderObject()! as RenderBox;
    final stack = _stack.currentContext!.findRenderObject()! as RenderBox;
    setState(() => _held = (emoji, box.localToGlobal(Offset.zero, ancestor: stack) & box.size));
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final emojiStyle = theme.typography.title.copyWith(color: colors.ink);
    return ExcludeFocus(
      child: Builder(
        builder: (context) {
          final sections = _sections;
          return LayoutBuilder(
            builder: (context, constraints) {
              final columns = math.max(6, (constraints.maxWidth / KEmojiPicker.cell).floor());
              final width = constraints.maxWidth / columns;
              final starts = _starts(sections, columns);
              _keepPlace(sections, starts);
              final at = math.max(0, sections.indexWhere((s) => s.name == _at));

              Widget cell(KEmoji emoji, {required bool recent}) {
                final shown = recent ? emoji : widget.shown(emoji);
                return Builder(
                  builder: (cell) => KSurface(
                    onPressed: () => widget.onEmoji(shown, null),
                    onLongPress: recent || emoji.tones.isEmpty ? null : () => _hold(emoji, cell),
                    semanticLabel: recent ? 'recent: ${shown.name}' : shown.name,
                    alignment: Alignment.center,
                    child: Text(shown.text, style: emojiStyle),
                  ),
                );
              }

              final grid = NotificationListener<ScrollUpdateNotification>(
                onNotification: (n) {
                  final now = starts.lastIndexWhere((start) => start <= n.metrics.pixels + 1);
                  if (now >= 0 && sections[now].name != _at) setState(() => _at = sections[now].name);
                  return false;
                },
                child: CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    for (final section in sections) ...[
                      SliverToBoxAdapter(
                        child: Container(
                          height: KEmojiPicker.headerHeight,
                          padding: const EdgeInsets.symmetric(horizontal: KSpace.s8),
                          alignment: AlignmentDirectional.bottomStart,
                          child: Text(section.name, style: theme.typography.label.copyWith(color: colors.inkMuted)),
                        ),
                      ),
                      SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisExtent: KEmojiPicker.cell,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => cell(section.emoji[i], recent: section.recent),
                          childCount: section.emoji.length,
                        ),
                      ),
                    ],
                  ],
                ),
              );

              return Column(
                children: [
                  SizedBox(
                    height: KEmojiPicker.barHeight,
                    child: Row(
                      children: [
                        for (final (i, section) in sections.indexed)
                          Expanded(
                            child: KSurface(
                              onPressed: () {
                                setState(() {
                                  _at = section.name;
                                  _held = null;
                                });
                                _scroll.jumpTo(math.min(starts[i], _scroll.position.maxScrollExtent));
                              },
                              selected: i == at,
                              ink: i == at ? colors.accentInk : colors.inkMuted,
                              semanticLabel: section.name,
                              alignment: Alignment.center,
                              child: Icon(section.icon),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      key: _stack,
                      children: [
                        // Held, the tones are all a screen reader hears.
                        ExcludeSemantics(excluding: _held != null, child: grid),
                        if (_held case (final emoji, final rect)) ...[
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              excludeFromSemantics: true,
                              onTap: () => setState(() => _held = null),
                            ),
                          ),
                          _Tones(
                            emoji: emoji,
                            over: rect,
                            width: width,
                            room: Size(constraints.maxWidth, constraints.maxHeight - KEmojiPicker.barHeight),
                            style: emojiStyle,
                            onChosen: (tone) {
                              setState(() => _held = null);
                              widget.onEmoji(tone, emoji);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// [emoji] and its five skin tones in a row floating over where it was held:
/// above it if there's room, and kept within the picker.
class _Tones extends StatelessWidget {
  const _Tones({
    required this.emoji,
    required this.over,
    required this.width,
    required this.room,
    required this.style,
    required this.onChosen,
  });

  final KEmoji emoji;
  final Rect over;
  final double width;
  final Size room;
  final TextStyle style;
  final ValueChanged<KEmoji> onChosen;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final options = [emoji, ...emoji.tones];
    final across = options.length * width;
    final left = (over.center.dx - across / 2).clamp(0.0, math.max(0.0, room.width - across)).toDouble();
    final top = over.top >= KEmojiPicker.cell ? over.top - KEmojiPicker.cell : over.bottom;
    return Positioned(
      left: left,
      top: math.min(top, room.height - KEmojiPicker.cell),
      child: Container(
        decoration: BoxDecoration(color: theme.colors.surfaceRaised, boxShadow: theme.shadows.overlay),
        child: Row(
          children: [
            for (final tone in options)
              KSurface(
                onPressed: () => onChosen(tone),
                width: width,
                height: KEmojiPicker.cell,
                semanticLabel: tone.name,
                alignment: Alignment.center,
                child: Text(tone.text, style: style),
              ),
          ],
        ),
      ),
    );
  }
}
