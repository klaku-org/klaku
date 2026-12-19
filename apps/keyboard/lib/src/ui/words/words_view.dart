import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

/// The words the keyboard has learned, drawn from values alone: a field to
/// add one, and each, A to Z, to delete; or, with none, how one is learned.
/// The keyboard reads them again at the next field.
class WordsView extends StatefulWidget {
  const WordsView({required this.words, required this.onAdd, required this.onForget, this.onBack, super.key});

  /// The words learned, A to Z.
  final List<String> words;

  /// A word typed to add: whether it was one, and was added.
  final bool Function(String word) onAdd;
  final ValueChanged<String> onForget;

  /// Back to the keyboard's settings, from the trail; none leaves it out.
  final VoidCallback? onBack;

  @override
  State<WordsView> createState() => _WordsViewState();
}

class _WordsViewState extends State<WordsView> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _add() {
    if (widget.onAdd(_field.text)) _field.clear();
  }

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    final words = widget.words;
    return KPage(
      child: AppScreen(
        title: 'your words',
        onBack: widget.onBack,
        body: (context, heading) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?heading,
            Padding(
              padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, KSpace.s16),
              child: Row(
                children: [
                  Expanded(
                    child: KTextField(
                      controller: _field,
                      placeholder: 'Add a word',
                      semanticLabel: 'Add a word',
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _add(),
                    ),
                  ),
                  const SizedBox(width: KSpace.s8),
                  KButton(label: 'Add', onPressed: _add),
                ],
              ),
            ),
            Expanded(
              child: words.isEmpty
                  ? const Align(
                      alignment: Alignment.topLeft,
                      child: KEmpty(
                        title: 'no words yet',
                        message: 'When you type a word the keyboard doesn’t know, it shows it in quotes above the keys. Tap it to keep it, and it lands here.',
                      ),
                    )
                  : KList(
                      itemCount: words.length,
                      itemBuilder: (context, i) => KListRow(
                        title: Text(words[i]),
                        trailing: KIconButton(
                          icon: KIcons.trash,
                          tooltip: 'Delete ${words[i]}',
                          onPressed: () => widget.onForget(words[i]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
