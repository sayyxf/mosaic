import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/app_database.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../data/task_repository.dart';
import '../domain/recurrence.dart';

Future<void> showTaskEditor(BuildContext context, WidgetRef ref,
    {TaskRow? task}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => TaskEditorSheet(task: task),
  );
}

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({super.key, this.task});
  final TaskRow? task;
  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _duration = TextEditingController();
  String _priority = 'medium';
  DateTime? _dueDate;
  TimeOfDay _dueTime = const TimeOfDay(hour: 9, minute: 0);
  int _reminder = 0;
  RecurrenceRule _rule = const RecurrenceRule(Recurrence.none);
  Set<int> _weekdays = {};

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    if (t != null) {
      _title.text = t.title;
      _notes.text = t.notes ?? '';
      _duration.text = t.durationMinutes?.toString() ?? '';
      _priority = t.priority;
      _reminder = t.reminderMinutes;
      _rule = RecurrenceRule.decode(t.recurrence);
      _weekdays = {..._rule.weekdays};
      if (t.dueAt != null) {
        _dueDate = DateTime(t.dueAt!.year, t.dueAt!.month, t.dueAt!.day);
        _dueTime = TimeOfDay.fromDateTime(t.dueAt!);
      }
    } else {
      _dueDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _duration.dispose();
    super.dispose();
  }

  DateTime? get _dueAt => _dueDate == null
      ? null
      : DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day,
          _dueTime.hour, _dueTime.minute);

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    final repo = ref.read(taskRepositoryProvider);
    final rule = _rule.kind == Recurrence.weekly
        ? RecurrenceRule(Recurrence.weekly, weekdays: _weekdays)
        : _rule;
    final companion = TasksCompanion(
      title: Value(_title.text.trim()),
      notes: Value(_notes.text.trim().isEmpty ? null : _notes.text.trim()),
      priority: Value(_priority),
      dueAt: Value(_dueAt),
      durationMinutes: Value(int.tryParse(_duration.text)),
      reminderMinutes: Value(_reminder),
      recurrence: Value(rule.encode()),
    );
    if (widget.task == null) {
      final id = await repo.insert(companion);
      await repo.scheduleReminderForId(id);
    } else {
      await repo.updateTask(widget.task!.id, companion);
      await repo.scheduleReminderForId(widget.task!.id);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.task == null ? s.addTask : s.taskTitle,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              autofocus: widget.task == null,
              decoration: InputDecoration(
                labelText: s.taskTitle,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Priority
            Text(s.priority, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'low', label: Text(s.low)),
                ButtonSegment(value: 'medium', label: Text(s.medium)),
                ButtonSegment(value: 'high', label: Text(s.high)),
              ],
              selected: {_priority},
              onSelectionChanged: (v) => setState(() => _priority = v.first),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(_dueDate == null
                      ? s.dueDate
                      : DateFormat.yMMMd().format(_dueDate!)),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _dueDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _dueDate = picked);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text(_dueTime.format(context)),
                  onPressed: () async {
                    final picked = await showTimePicker(
                        context: context, initialTime: _dueTime);
                    if (picked != null) setState(() => _dueTime = picked);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.notesField,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _duration,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: '${s.duration} (${s.minutes})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            // Reminder
            Row(children: [
              Expanded(child: Text(s.reminderBefore)),
              DropdownButton<int>(
                value: _reminder,
                items: [0, 5, 15, 30, 60]
                    .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(m == 0 ? s.never : '$m ${s.minutes}')))
                    .toList(),
                onChanged: (v) => setState(() => _reminder = v ?? 0),
              ),
            ]),
            // Recurrence
            Text(s.recurrence, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            SegmentedButton<Recurrence>(
              segments: [
                ButtonSegment(value: Recurrence.none, label: Text(s.never)),
                ButtonSegment(value: Recurrence.daily, label: Text(s.daily)),
                ButtonSegment(value: Recurrence.weekly, label: Text(s.weekly)),
              ],
              selected: {_rule.kind},
              onSelectionChanged: (v) => setState(
                  () => _rule = RecurrenceRule(v.first, weekdays: _weekdays)),
            ),
            if (_rule.kind == Recurrence.weekly) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(DateFormat.E().format(
                          DateTime(2024, 1, d))), // Mon..Sun labels
                      selected: _weekdays.contains(d),
                      onSelected: (sel) => setState(() {
                        sel ? _weekdays.add(d) : _weekdays.remove(d);
                      }),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Row(children: [
              if (widget.task != null)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  onPressed: () async {
                    await ref
                        .read(taskRepositoryProvider)
                        .deleteTask(widget.task!.id);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(s.delete),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(s.cancel),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _save, child: Text(s.save)),
            ]),
          ],
        ),
      ),
    );
  }
}
