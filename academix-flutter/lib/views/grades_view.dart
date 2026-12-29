import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Saisie des notes : on choisit un cours, puis on note chaque étudiant.
class GradesView extends StatefulWidget {
  const GradesView({super.key, required this.api});

  final ApiService api;

  @override
  State<GradesView> createState() => _GradesViewState();
}

class _GradesViewState extends State<GradesView> {
  List<Course>? _courses;
  Course? _course;
  List<GradeEntry>? _entries;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() => _error = null);
    try {
      final courses = await widget.api.courses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _course = courses.firstOrNull;
      });
      if (_course != null) await _loadEntries();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _loadEntries() async {
    final course = _course!;
    try {
      final entries = await widget.api.courseGrades(course.id);
      // Ignore la réponse si l'utilisateur a changé de cours entre-temps.
      if (!mounted || _course != course) return;
      setState(() {
        _entries = entries;
        _error = null;
      });
    } catch (e) {
      if (mounted && _course == course) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = _courses;
    if (courses == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator())
          : CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _loadCourses);
    }
    final course = _course;
    if (course == null) {
      return const CenteredMessage('Aucun cours ne vous est affecté.');
    }

    final entries = _entries;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: DropdownButtonFormField<Course>(
            initialValue: course,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Cours',
              helperText: '${course.promotion} • ${course.credits} crédits',
            ),
            items: [
              for (final item in courses)
                DropdownMenuItem(
                  value: item,
                  child: Text(
                    '${item.code} – ${item.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _course = value;
                _entries = null;
                _error = null;
              });
              _loadEntries();
            },
          ),
        ),
        Expanded(
          child: _error != null
              ? CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _loadEntries)
              : entries == null
                  ? const Center(child: CircularProgressIndicator())
                  : entries.isEmpty
                      ? const CenteredMessage('Aucun étudiant dans cette promotion.')
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                          children: [
                            for (final entry in entries)
                              _GradeCard(
                                key: ValueKey('${course.id}-${entry.studentId}'),
                                api: widget.api,
                                course: course,
                                entry: entry,
                                onChanged: _loadEntries,
                              ),
                          ],
                        ),
        ),
      ],
    );
  }
}

class _GradeCard extends StatefulWidget {
  const _GradeCard({
    super.key,
    required this.api,
    required this.course,
    required this.entry,
    required this.onChanged,
  });

  final ApiService api;
  final Course course;
  final GradeEntry entry;
  final Future<void> Function() onChanged;

  @override
  State<_GradeCard> createState() => _GradeCardState();
}

class _GradeCardState extends State<_GradeCard> {
  late final _cc = TextEditingController(text: _format(widget.entry.cc));
  late final _exam = TextEditingController(text: _format(widget.entry.exam));
  bool _saving = false;

  static String _format(double? value) =>
      value?.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '') ?? '';

  static double? _grade(TextEditingController controller) {
    final value = parseDecimal(controller.text);
    return value != null && value >= 0 && value <= 20 ? value : null;
  }

  @override
  void dispose() {
    _cc.dispose();
    _exam.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cc = _grade(_cc);
    final exam = _grade(_exam);
    if (cc == null || exam == null) {
      showMessage(context, 'Entrez deux notes entre 0 et 20.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.api.saveGrade(
        studentId: widget.entry.studentId,
        courseId: widget.course.id,
        cc: cc,
        exam: exam,
      );
      await widget.onChanged();
      if (mounted) showMessage(context, 'Note de ${widget.entry.fullName} enregistrée');
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final deleted = await confirmDelete(
      context,
      name: 'Note de ${widget.entry.fullName}',
      onDelete: () => widget.api.deleteGrade(widget.entry.gradeId!),
    );
    if (!deleted || !mounted) return;
    _cc.clear();
    _exam.clear();
    await widget.onChanged();
  }

  Widget _field(TextEditingController controller, String label) => Expanded(
        child: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, isDense: true),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cc = _grade(_cc);
    final exam = _grade(_exam);
    // Simple aperçu pendant la saisie : la moyenne officielle vient de l'API.
    final preview = cc == null || exam == null
        ? null
        : cc * widget.course.ccWeight + exam * widget.course.examWeight;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.entry.fullName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              '${widget.entry.matricule} • '
              '${preview == null ? 'Non noté' : 'Moyenne ${preview.toStringAsFixed(2)} / 20'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _field(_cc, 'CC / 20'),
                const SizedBox(width: 8),
                _field(_exam, 'Examen / 20'),
                IconButton(
                  tooltip: 'Enregistrer la note',
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                ),
                IconButton(
                  tooltip: 'Supprimer la note',
                  onPressed:
                      _saving || widget.entry.gradeId == null ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
