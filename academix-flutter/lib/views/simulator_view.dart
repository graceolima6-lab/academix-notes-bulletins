import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Simule la moyenne d'un cours avec sa vraie pondération. Rien n'est enregistré.
class SimulatorView extends StatefulWidget {
  const SimulatorView({super.key, required this.api});

  final ApiService api;

  @override
  State<SimulatorView> createState() => _SimulatorViewState();
}

class _SimulatorViewState extends State<SimulatorView> {
  final _cc = TextEditingController(text: '10');
  final _exam = TextEditingController(text: '10');
  List<Course>? _courses;
  Course? _course;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cc.dispose();
    _exam.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final courses = await widget.api.courses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _course = courses.firstOrNull;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  static double? _score(TextEditingController controller) {
    final value = parseDecimal(controller.text);
    return value != null && value >= 0 && value <= 20 ? value : null;
  }

  Widget _scoreField(TextEditingController controller, String label) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          errorText: _score(controller) == null ? 'Note entre 0 et 20' : null,
        ),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final courses = _courses;
    if (courses == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator())
          : CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _load);
    }
    final course = _course;
    if (course == null) return const CenteredMessage('Aucun cours disponible.');

    final cc = _score(_cc);
    final exam = _score(_exam);
    final average = cc == null || exam == null
        ? null
        : cc * course.ccWeight + exam * course.examWeight;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<Course>(
          initialValue: course,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Cours'),
          items: [
            for (final item in courses)
              DropdownMenuItem(
                value: item,
                child: Text(
                  '${item.code} · ${item.title}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => _course = value),
        ),
        const SizedBox(height: 16),
        _scoreField(_cc, 'Note CC / 20'),
        const SizedBox(height: 16),
        _scoreField(_exam, 'Note Examen / 20'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  'Moyenne pondérée (${(course.ccWeight * 100).round()} % CC, '
                  '${(course.examWeight * 100).round()} % examen)',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  average == null ? '–' : '${average.toStringAsFixed(2)} / 20',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Simulation : aucune note n\'est enregistrée.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
