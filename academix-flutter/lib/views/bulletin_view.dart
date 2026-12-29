import 'package:flutter/material.dart';

import '../bulletin_pdf_service.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Bulletin : l'administrateur choisit un étudiant, l'étudiant voit le sien.
class BulletinView extends StatefulWidget {
  const BulletinView({super.key, required this.api, required this.user});

  final ApiService api;
  final AppUser user;

  @override
  State<BulletinView> createState() => _BulletinViewState();
}

class _BulletinViewState extends State<BulletinView> {
  List<Student> _students = [];
  int? _studentId;
  Bulletin? _bulletin;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.user.role == UserRole.student) {
        _studentId = widget.user.studentId;
      } else if (_students.isEmpty) {
        _students = await widget.api.students();
        _studentId ??= _students.firstOrNull?.id;
      }
      final id = _studentId;
      final bulletin = id == null ? null : await widget.api.bulletin(id);
      // Ignore la réponse si un autre étudiant a été choisi entre-temps.
      if (!mounted || id != _studentId) return;
      setState(() {
        _bulletin = bulletin;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _export(Bulletin bulletin) async {
    try {
      await BulletinPdfService.export(bulletin);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Le PDF n\'a pas pu être créé.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          if (_students.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: DropdownButtonFormField<int>(
                initialValue: _studentId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Étudiant'),
                items: [
                  for (final student in _students)
                    DropdownMenuItem(
                      value: student.id,
                      child: Text(
                        '${student.fullName} (${student.matricule})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) {
                  _studentId = id;
                  _load();
                },
              ),
            ),
          Expanded(child: _buildContent()),
        ],
      );

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _load);
    }
    final bulletin = _bulletin;
    if (bulletin == null) {
      return CenteredMessage(
        widget.user.role == UserRole.student
            ? 'Votre compte n\'est lié à aucun dossier étudiant. '
                'Contactez l\'administration.'
            : 'Aucun étudiant enregistré.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(bulletin: bulletin),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed:
                bulletin.courses.isEmpty ? null : () => _export(bulletin),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Exporter en PDF'),
          ),
          const SizedBox(height: 12),
          if (bulletin.courses.isEmpty)
            const Text(
              'Aucun cours pour cette promotion.',
              textAlign: TextAlign.center,
            ),
          for (final course in bulletin.courses) _CourseCard(course: course),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.bulletin});

  final Bulletin bulletin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final average = bulletin.average;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(bulletin.student.fullName, style: theme.textTheme.titleLarge),
            Text('${bulletin.student.matricule} • ${bulletin.student.promotion}'),
            const SizedBox(height: 12),
            Text(
              average == null ? '— / 20' : '${average.toStringAsFixed(2)} / 20',
              style: theme.textTheme.headlineMedium,
            ),
            Text(
              bulletin.complete
                  ? '${bulletin.decision} • ${bulletin.mention}'
                  : 'Bulletin incomplet : moyenne provisoire',
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});

  final BulletinCourse course;

  @override
  Widget build(BuildContext context) {
    final average = course.average;
    final color = average == null
        ? Colors.grey.shade700
        : average >= 10
            ? Colors.green.shade800
            : Colors.red.shade800;
    return Card(
      child: ListTile(
        title: Text(course.title),
        subtitle: Text(
          '${course.code} • ${course.credits} crédits\n'
          'CC ${course.cc?.toStringAsFixed(2) ?? '—'} • '
          'Examen ${course.exam?.toStringAsFixed(2) ?? '—'}',
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              average?.toStringAsFixed(2) ?? '—',
              style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(course.status, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
