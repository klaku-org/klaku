import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../emoji/emoji.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// The emoji, in Unicode's groups under a row of them, the emoji typed
/// last first; a group pressed in the row scrolls to it. An emoji with skin
/// tones, held, offers them in a row above it, and is shown from then on in
/// the tone chosen.
///
/// Nothing in it takes the focus from the field typed into.
class KEmojiPicker extends StatefulWidget {
  const KEmojiPicker({
    required this.groups,
    required this.recent,
    required this.shown,
    required this.onEmoji,
    super.key,
  });

  /// Unicode's groups of emoji, those the system draws.
  final List<KEmojiGroup> groups;

  /// The emoji typed last, the latest first, in a section of their own.
  final List<KEmoji> recent;

  /// An emoji as it is shown: in the skin tone last chosen for it.
  final KEmoji Function(KEmoji emoji) shown;

  /// An emoji pressed, or one of [of]'s tones chosen.
  final void Function(KEmoji emoji, KEmoji? of) onEmoji;

  /// The row of groups.
  static const barHeight = KSpace.s40;

  /// The room an emoji is given, at the least, across and down.
  static const cell = KSpace.s40 + KSpace.s4;

  /// A group's name over its emoji.
  static const headerHeight = KSpace.s24;

  @override
  State<KEmojiPicker> createState() => _KEmojiPickerState();
}

/// A run of emoji under a name: a group, or those typed last.
typedef _Section = ({String name, IconData icon, List<KEmoji> emoji, bool recent});

class _KEmojiPickerState extends State<KEmojiPicker> {
  final _scroll = ScrollController();
  final _stack = GlobalKey();

  /// The section scrolled to, by name: the recent ones, coming first once
  /// an emoji is typed, move the others along.
  String? _at;

  /// An emoji held, its tones offered over it, and where it is.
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

  /// Where each section starts in the scroll, laid out [columns] across.
  List<double> _starts(List<_Section> sections, int columns) {
    final starts = <double>[];
    var at = 0.0;
    for (final section in sections) {
      starts.add(at);
      at += KEmojiPicker.headerHeight + (section.emoji.length / columns).ceil() * KEmojiPicker.cell;
    }
    return starts;
  }

  /// The section scrolled to, and where it started, when last laid out.
  (String, double)? _atStart;

  /// Keeps what is in view where it was when the sections above it grow or
  /// shrink: the recent ones, added once an emoji is typed.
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

/// [emoji] and its five tones in a row that floats over where it was held,
/// above it where there is room, and within the picker.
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
