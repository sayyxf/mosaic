import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/note_repository.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});
  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final notesAsync = ref.watch(activeNotesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.notes),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: s.trash,
            onPressed: () => context.push('/notes/trash'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: SpaceColors.notesSeed,
        foregroundColor: Colors.white,
        onPressed: () async {
          final id = await ref.read(noteRepositoryProvider).create();
          if (context.mounted) context.push('/notes/$id');
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: s.searchNotes,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                      Radius.circular(SpaceColors.radius)),
                ),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  EmptyState(icon: Icons.error_outline, message: '$e'),
              data: (notes) {
                final filtered = _query.isEmpty
                    ? notes
                    : notes
                        .where((n) =>
                            n.title.toLowerCase().contains(_query) ||
                            n.body.toLowerCase().contains(_query))
                        .toList();
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.sticky_note_2_outlined,
                    message: s.noNotes,
                    actionLabel: s.newNote,
                    onAction: () async {
                      final id =
                          await ref.read(noteRepositoryProvider).create();
                      if (context.mounted) context.push('/notes/$id');
                    },
                  );
                }
                final dateFmt = DateFormat.MMMd();
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) =>
                      _NoteTile(note: filtered[i], dateLabel: dateFmt.format(filtered[i].updatedAt)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteTile extends ConsumerWidget {
  const _NoteTile({required this.note, required this.dateLabel});
  final NoteRow note;
  final String dateLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings;
    final repo = ref.read(noteRepositoryProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MosaicCard(
        onTap: () => context.push('/notes/${note.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (note.pinned) const Icon(Icons.push_pin, size: 16),
                if (note.pinned) const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    note.title.isEmpty ? s.titleHint : note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    note.favourite ? Icons.favorite : Icons.favorite_border,
                    color: note.favourite ? SpaceColors.coral : null,
                  ),
                  onPressed: () => repo.updateNote(
                    note.id,
                    NotesCompanion(favourite: Value(!note.favourite)),
                  ),
                ),
                Text(dateLabel, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            if (note.body.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                note.body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (note.tagsText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final tag in note.tagsText.split(','))
                    if (tag.trim().isNotEmpty)
                      Chip(
                        label: Text(tag.trim(),
                            style: Theme.of(context).textTheme.bodySmall),
                        visualDensity: VisualDensity.compact,
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
