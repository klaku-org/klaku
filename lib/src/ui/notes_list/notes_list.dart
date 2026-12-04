import 'package:flutter/material.dart';

import '../../domain/note.dart';
import '../core/confirm_delete.dart';
import 'notes_list_view_model.dart';

/// Every note, open or not, newest first.
///
/// This is the index, not a board: it answers which notes exist, since a note
/// whose window was closed has nowhere else to be found. Where a note sits is
/// its window's business.
class NotesList extends StatelessWidget {
  const NotesList({
    required this.viewModel,
    required this.onNew,
    required this.onOpen,
    required this.onDelete,
    super.key,
  });

  final NotesListViewModel viewModel;
  final VoidCallback onNew;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F2F1),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text('Klaku Notes', style: theme.textTheme.titleLarge)),
                IconButton(icon: const Icon(Icons.add), tooltip: 'New note', onPressed: onNew),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search…',
                prefixIcon: Icon(Icons.search),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderSide: BorderSide.none),
              ),
              onChanged: viewModel.search,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                final notes = viewModel.notes;
                if (notes.isEmpty) {
                  return Center(
                    child: Text(
                      !viewModel.isSearching ? 'No notes yet. Press + to start one.' : 'No notes match.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: notes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _NoteCard(
                    note: notes[i],
                    onOpen: () => onOpen(notes[i].id),
                    onDelete: () => onDelete(notes[i].id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.note, required this.onOpen, required this.onDelete});

  final Note note;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ink = note.color.ink;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(leadingIcon: const Icon(Icons.open_in_new), onPressed: onOpen, child: const Text('Open note')),
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirmDelete(context)) onDelete();
          },
          child: const Text('Delete note'),
        ),
      ],
      builder: (context, menu, _) => Material(
        color: note.color.paper,
        child: InkWell(
          onTap: onOpen,
          onSecondaryTapUp: (details) => menu.open(position: details.localPosition),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: note.color.band),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      formatModified(note.modified, DateTime.now()),
                      textAlign: TextAlign.end,
                      style: TextStyle(color: ink.withValues(alpha: 0.6), fontSize: 11),
                    ),
                    Text(
                      note.text.trim(),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink, fontSize: 14, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// A time today, a date this year, and a full date otherwise.
String formatModified(DateTime modified, DateTime now) {
  final local = modified.toLocal();
  if (local.year == now.year && local.month == now.month && local.day == now.day) {
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
  final date = '${local.day} ${_months[local.month - 1]}';
  return local.year == now.year ? date : '$date ${local.year}';
}
