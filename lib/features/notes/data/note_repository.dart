import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';

class NoteRepository {
  NoteRepository(this.db);
  final AppDatabase db;

  /// Non-trashed notes, pinned first then most recently edited.
  Stream<List<NoteRow>> watchActive() {
    final q = db.select(db.notes)..where((t) => t.deletedAt.isNull());
    return q.watch().map((rows) {
      final sorted = [...rows]
        ..sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          return b.updatedAt.compareTo(a.updatedAt);
        });
      return sorted;
    });
  }

  Stream<List<NoteRow>> watchTrash() =>
      (db.select(db.notes)..where((t) => t.deletedAt.isNotNull())).watch();

  Future<NoteRow?> byId(int id) =>
      (db.select(db.notes)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> create({String title = '', String body = ''}) =>
      db.into(db.notes).insert(NotesCompanion(
            title: Value(title),
            body: Value(body),
            createdAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
          ));

  Future<void> updateNote(int id, NotesCompanion patch) async {
    await (db.update(db.notes)..where((t) => t.id.equals(id)))
        .write(patch.copyWith(updatedAt: Value(DateTime.now())));
    // Keep the tags table in sync for suggestions.
    final row = await byId(id);
    if (row != null) await _syncTags(row.tagsText);
  }

  Future<void> _syncTags(String tagsText) async {
    for (final raw in tagsText.split(',')) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      await db.into(db.tags).insert(
            TagsCompanion(
              name: Value(name),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }

  Stream<List<String>> watchTagNames() =>
      (db.select(db.tags)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => rows.map((r) => r.name).toList());

  /// Soft delete -> trash (30 days), restorable via Undo.
  Future<void> moveToTrash(int id) => updateNote(
        id,
        NotesCompanion(deletedAt: Value(DateTime.now())),
      );

  Future<void> restore(int id) =>
      updateNote(id, const NotesCompanion(deletedAt: Value(null)));

  Future<void> deleteForever(int id) async {
    await (db.delete(db.notes)..where((t) => t.id.equals(id))).go();
  }

  /// Permanently removes trash older than 30 days. Called on app start.
  Future<void> purgeOldTrash() async {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    await (db.delete(db.notes)
          ..where((t) => t.deletedAt.isNotNull() & t.deletedAt.isSmallerThanValue(cutoff)))
        .go();
  }
}

final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) => NoteRepository(ref.watch(appDatabaseProvider)),
);

final activeNotesProvider = StreamProvider<List<NoteRow>>(
  (ref) => ref.watch(noteRepositoryProvider).watchActive(),
);

final trashedNotesProvider = StreamProvider<List<NoteRow>>(
  (ref) => ref.watch(noteRepositoryProvider).watchTrash(),
);
