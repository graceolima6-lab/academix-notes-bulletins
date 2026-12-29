import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/crud_list.dart';

String _percent(double weight) => '${(weight * 100).round()} %';

class CoursesView extends StatelessWidget {
  const CoursesView({super.key, required this.api, required this.canEdit});

  final ApiService api;
  final bool canEdit;

  @override
  Widget build(BuildContext context) => CrudList<Course>(
        load: api.courses,
        searchHint: 'Code, intitulé ou enseignant',
        searchText: (c) => '${c.code} ${c.title} ${c.teacherName ?? ''}',
        filterLabel: 'Promotion',
        filterAllLabel: 'Toutes les promotions',
        filterValue: (c) => c.promotion,
        title: (c) => c.title,
        subtitle: (c) =>
            '${c.code} • ${c.promotion}\n${c.teacherName ?? 'Enseignant non assigné'}',
        details: (c) => {
          'Code': c.code,
          'Promotion': c.promotion,
          'Enseignant': c.teacherName ?? 'Non assigné',
          'Crédits': '${c.credits}',
          'Pondération':
              'CC ${_percent(c.ccWeight)} • Examen ${_percent(c.examWeight)}',
        },
        emptyMessage: 'Aucun cours enregistré.',
        formBuilder:
            canEdit ? (course) => _CourseForm(api: api, course: course) : null,
        onDelete: (c) => api.deleteCourse(c.id),
        deleteWarning: 'Toutes les notes de ce cours seront aussi supprimées.',
      );
}

class _CourseForm extends StatefulWidget {
  const _CourseForm({required this.api, this.course});

  final ApiService api;
  final Course? course;

  @override
  State<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<_CourseForm> {
  late final _code = TextEditingController(text: widget.course?.code);
  late final _title = TextEditingController(text: widget.course?.title);
  late final _promotion = TextEditingController(text: widget.course?.promotion);
  late final _credits =
      TextEditingController(text: '${widget.course?.credits ?? 4}');
  late final _ccPercent = TextEditingController(
    text: '${((widget.course?.ccWeight ?? 0.4) * 100).round()}',
  );
  late int? _teacherId = widget.course?.teacherId;
  List<Teacher>? _teachers;
  String? _teachersError;

  @override
  void initState() {
    super.initState();
    _loadTeachers();
  }

  Future<void> _loadTeachers() async {
    try {
      final teachers = await widget.api.teachers();
      if (mounted) setState(() => _teachers = teachers);
    } catch (e) {
      if (mounted) setState(() => _teachersError = '$e');
    }
  }

  @override
  void dispose() {
    for (final c in [_code, _title, _promotion, _credits, _ccPercent]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() {
    final cc = int.parse(_ccPercent.text.trim());
    return widget.api.saveCourse(
      {
        'code': _code.text,
        'title': _title.text,
        'promotion': _promotion.text,
        'credits': int.parse(_credits.text.trim()),
        'cc_weight': cc / 100,
        'exam_weight': (100 - cc) / 100,
        'teacher_id': _teacherId,
      },
      id: widget.course?.id,
    );
  }

  static String? Function(String) _intBetween(int min, int max) => (value) {
        final number = int.tryParse(value);
        return number == null || number < min || number > max
            ? 'Entier de $min à $max'
            : null;
      };

  @override
  Widget build(BuildContext context) => FormDialog(
        title: widget.course == null ? 'Ajouter un cours' : 'Modifier le cours',
        onSubmit: _save,
        fields: [
          AppTextField(
            controller: _code,
            label: 'Code',
            hint: 'INF-301',
            maxLength: 30,
          ),
          AppTextField(controller: _title, label: 'Intitulé', maxLength: 150),
          AppTextField(
            controller: _promotion,
            label: 'Promotion',
            hint: 'L3 Informatique',
            maxLength: 80,
          ),
          AppTextField(
            controller: _credits,
            label: 'Crédits',
            keyboardType: TextInputType.number,
            validator: _intBetween(1, 60),
          ),
          AppTextField(
            controller: _ccPercent,
            label: 'Part du CC en % (le reste pour l\'examen)',
            keyboardType: TextInputType.number,
            validator: _intBetween(0, 100),
          ),
          if (_teachersError != null)
            Text(_teachersError!)
          else if (_teachers == null)
            const LinearProgressIndicator()
          else
            DropdownButtonFormField<int?>(
              initialValue:
                  _teachers!.any((t) => t.id == _teacherId) ? _teacherId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Enseignant'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Non assigné')),
                for (final teacher in _teachers!)
                  DropdownMenuItem(
                    value: teacher.id,
                    child: Text(
                      teacher.fullName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => _teacherId = value,
            ),
        ],
      );
}
