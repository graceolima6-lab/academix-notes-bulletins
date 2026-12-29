import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/crud_list.dart';

class TeachersView extends StatelessWidget {
  const TeachersView({super.key, required this.api});

  final ApiService api;

  @override
  Widget build(BuildContext context) => CrudList<Teacher>(
        load: api.teachers,
        searchHint: 'Nom, spécialité ou téléphone',
        searchText: (t) => '${t.fullName} ${t.specialty} ${t.phone ?? ''}',
        filterLabel: 'Spécialité',
        filterAllLabel: 'Toutes les spécialités',
        filterValue: (t) => t.specialty,
        title: (t) => t.fullName,
        subtitle: (t) => t.specialty,
        details: (t) => {
          'Spécialité': t.specialty,
          'Téléphone': t.phone ?? 'Non renseigné',
        },
        emptyMessage: 'Aucun enseignant enregistré.',
        formBuilder: (teacher) => _TeacherForm(api: api, teacher: teacher),
        onDelete: (t) => api.deleteTeacher(t.id),
        deleteWarning: 'Ses cours seront conservés, mais sans enseignant.',
      );
}

class _TeacherForm extends StatefulWidget {
  const _TeacherForm({required this.api, this.teacher});

  final ApiService api;
  final Teacher? teacher;

  @override
  State<_TeacherForm> createState() => _TeacherFormState();
}

class _TeacherFormState extends State<_TeacherForm> {
  late final _name = TextEditingController(text: widget.teacher?.fullName);
  late final _specialty = TextEditingController(text: widget.teacher?.specialty);
  late final _phone = TextEditingController(text: widget.teacher?.phone);

  @override
  void dispose() {
    for (final controller in [_name, _specialty, _phone]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormDialog(
        title: widget.teacher == null
            ? 'Ajouter un enseignant'
            : 'Modifier l\'enseignant',
        onSubmit: () => widget.api.saveTeacher(
          {
            'full_name': _name.text,
            'specialty': _specialty.text,
            'phone': _phone.text,
          },
          id: widget.teacher?.id,
        ),
        fields: [
          AppTextField(controller: _name, label: 'Nom complet', maxLength: 120),
          AppTextField(
            controller: _specialty,
            label: 'Spécialité',
            maxLength: 120,
          ),
          AppTextField(
            controller: _phone,
            label: 'Téléphone',
            required: false,
            maxLength: 40,
            keyboardType: TextInputType.phone,
          ),
        ],
      );
}
