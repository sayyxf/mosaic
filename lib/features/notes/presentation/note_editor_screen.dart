import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/note_repository.dart';

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({super.key, required this.noteId});
  final int noteId;
  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _tags = TextEditingController();
  Timer? _autosave;
  bool _loaded = false;
  bool _pinned = false;
  bool _favourite = false;

  @override
  void initState() {
    super.initState();
    _load();
    _title.addListener(_scheduleSave);
    _body.addListener(_scheduleSave);
    _tags.addListener(_scheduleSave);
  }

  Future<void> _load() async {
    final note = await ref.read(noteRepositoryProvider).byId(widget.noteId);
    if (note == null || !mounted) return;
    _title.text = note.title;
    _body.text = note.body;
    _tags.text = note.tagsText;
    setState(() {
      _pinned = note.pinned;
      _favourite = note.favourite;
      _loaded = true;
    });
  }

  void _scheduleSave() {
    if (!_loaded) return;
    _autosave?.cancel();
    _autosave = Timer(const Duration(seconds: 2), _saveNow);
  }

  NotesCompanion _buildCompanion() => NotesCompanion(
        title: Value(_title.text),
        body: Value(_body.text),
        tagsText: Value(_tags.text),
        pinned: Value(_pinned),
        favourite: Value(_favourite),
      );

  Future<void> _saveNow() async {
    await ref.read(noteRepositoryProvider).updateNote(
          widget.noteId,
          _buildCompanion(),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.strings.saved),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  void dispose() {
    _autosave?.cancel();
    // Save on exit (fire-and-forget is unavoidable in dispose).
    unawaited(ref.read(noteRepositoryProvider).updateNote(widget.noteId, _buildCompanion()));
    _title.dispose();
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.newNote),
        actions: [
          IconButton(
            icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
            onPressed: () {
              setState(() => _pinned = !_pinned);
              _saveNow();
            },
          ),
          IconButton(
            icon: Icon(_favourite ? Icons.favorite : Icons.favorite_border),
            color: _favourite ? SpaceColors.coral : null,
            onPressed: () {
              setState(() => _favourite = !_favourite);
              _saveNow();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: _loaded
          ? ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                TextField(
                  controller: _title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  decoration: InputDecoration(
                    hintText: s.titleHint,
                    border: InputBorder.none,
                  ),
                ),
                TextField(
                  controller: _body,
                  minLines: 10,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    hintText: s.bodyHint,
                    border: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _tags,
                  decoration: InputDecoration(
                    hintText: s.tagsHint,
                    prefixIcon: const Icon(Icons.local_offer_outlined),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Future<void> _confirmDelete() async {
    final s = context.strings;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.delete),
        content: Text(s.deleteNoteConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SpaceColors.coral),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final repo = ref.read(noteRepositoryProvider);
    await repo.moveToTrash(widget.noteId);
    if (!mounted) return;
    context.pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.noteDeleted),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: s.undo,
          onPressed: () => repo.restore(widget.noteId),
        ),
      ),
    );
  }
}
