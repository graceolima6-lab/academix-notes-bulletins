import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/crud_list.dart';

class StudentsView extends StatelessWidget {
  const StudentsView({super.key, required this.api, required this.canEdit});

  final ApiService api;
  final bool canEdit;

  @override
  Widget build(BuildContext context) => CrudList<Student>(
        load: api.students,
        searchHint: 'Nom, matricule ou email',
        searchText: (s) => '${s.fullName} ${s.matricule} ${s.email ?? ''}',
        filterLabel: 'Promotion',
        filterAllLabel: 'Toutes les promotions',
        filterValue: (s) => s.promotion,
        title: (s) => s.fullName,
        subtitle: (s) => '${s.matricule} • ${s.promotion}',
        details: (s) => {
          'Matricule': s.matricule,
          'Promotion': s.promotion,
          'Email': s.email ?? 'Non renseigné',
        },
        emptyMessage: 'Aucun étudiant enregistré.',
        formBuilder:
            canEdit ? (student) => _StudentForm(api: api, student: student) : null,
        onDelete: (s) => api.deleteStudent(s.id),
        deleteWarning: 'Toutes ses notes seront aussi supprimées.',
      );
}

class _StudentForm extends StatefulWidget {
  const _StudentForm({required this.api, this.student});

  final ApiService api;
  final Student? student;

  @override
  State<_StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends State<_StudentForm> {
  late final _matricule = TextEditingController(text: widget.student?.matricule);
  late final _name = TextEditingController(text: widget.student?.fullName);
  late final _promotion = TextEditingController(text: widget.student?.promotion);
  late final _email = TextEditingController(text: widget.student?.email);

  @override
  void dispose() {
    for (final controller in [_matricule, _name, _promotion, _email]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormDialog(
        title: widget.student == null ? 'Ajouter un étudiant' : 'Modifier l\'étudiant',
        onSubmit: () => widget.api.saveStudent(
          {
            'matricule': _matricule.text,
            'full_name': _name.text,
            'promotion': _promotion.text,
            'email': _email.text,
          },
          id: widget.student?.id,
        ),
        fields: [
          AppTextField(
            controller: _matricule,
            label: 'Matricule',
            hint: 'ETU-2026-010',
            maxLength: 50,
          ),
          AppTextField(controller: _name, label: 'Nom complet', maxLength: 120),
          AppTextField(
            controller: _promotion,
            label: 'Promotion',
            hint: 'L3 Informatique',
            maxLength: 80,
          ),
          AppTextField(
            controller: _email,
            label: 'Email',
            required: false,
            maxLength: 120,
            keyboardType: TextInputType.emailAddress,
            validator: (value) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
                    ? null
                    : 'Adresse email invalide',
          ),
        ],
      );
}
