import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';
import '../widgets/crud_list.dart';

/// Comptes de connexion, réservés à l'administrateur.
class UsersView extends StatefulWidget {
  const UsersView({super.key, required this.api});

  final ApiService api;

  @override
  State<UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<UsersView> {
  List<Account> _accounts = [];
  Map<int, String> _students = {};
  Map<int, String> _teachers = {};

  /// Charge aussi les fiches, pour pouvoir les relier aux comptes.
  Future<List<Account>> _load() async {
    final accounts = await widget.api.accounts();
    final students = await widget.api.students();
    final teachers = await widget.api.teachers();
    _students = {for (final s in students) s.id: '${s.fullName} (${s.matricule})'};
    _teachers = {for (final t in teachers) t.id: t.fullName};
    return _accounts = accounts;
  }

  String? _profileName(Account account) =>
      _students[account.studentId] ?? _teachers[account.teacherId];

  /// Fiches que l'on peut relier : les libres et celle déjà liée au compte.
  Map<int, String> _available(UserRole role, Account? account) {
    int? profileOf(Account a) =>
        role == UserRole.student ? a.studentId : a.teacherId;
    final taken = {
      for (final other in _accounts)
        if (other.id != account?.id) profileOf(other),
    };
    return switch (role) {
      UserRole.admin => {},
      UserRole.student => {..._students}..removeWhere((id, _) => taken.contains(id)),
      UserRole.teacher => {..._teachers}..removeWhere((id, _) => taken.contains(id)),
    };
  }

  @override
  Widget build(BuildContext context) => CrudList<Account>(
        load: _load,
        searchHint: 'Nom ou email',
        searchText: (a) => '${a.name} ${a.email}',
        filterLabel: 'Rôle',
        filterAllLabel: 'Tous les rôles',
        filterValue: (a) => a.role.label,
        title: (a) => a.name,
        subtitle: (a) => '${a.role.label} · ${a.email}',
        details: (a) => {
          'Email': a.email,
          'Rôle': a.role.label,
          if (a.role != UserRole.admin)
            'Fiche liée': _profileName(a) ?? 'Aucune',
        },
        emptyMessage: 'Aucun utilisateur enregistré.',
        formBuilder: (account) => _UserForm(
          api: widget.api,
          account: account,
          profilesFor: (role) => _available(role, account),
        ),
        onDelete: (a) => widget.api.deleteAccount(a.id),
        deleteWarning:
            'Cette personne ne pourra plus se connecter. Sa fiche et ses notes sont conservées.',
      );
}

class _UserForm extends StatefulWidget {
  const _UserForm({required this.api, required this.profilesFor, this.account});

  final ApiService api;
  final Map<int, String> Function(UserRole role) profilesFor;
  final Account? account;

  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  late final _name = TextEditingController(text: widget.account?.name);
  late final _email = TextEditingController(text: widget.account?.email);
  final _password = TextEditingController();
  late UserRole _role = widget.account?.role ?? UserRole.student;
  late int? _profileId = widget.account?.studentId ?? widget.account?.teacherId;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() => widget.api.saveAccount(
        {
          'name': _name.text,
          'email': _email.text.trim(),
          'role': _role.name,
          if (_password.text.isNotEmpty) 'password': _password.text,
          if (_role == UserRole.student) 'student_id': _profileId,
          if (_role == UserRole.teacher) 'teacher_id': _profileId,
        },
        id: widget.account?.id,
      );

  @override
  Widget build(BuildContext context) {
    final isNew = widget.account == null;
    final profiles = widget.profilesFor(_role);
    return FormDialog(
      title: isNew ? 'Ajouter un utilisateur' : 'Modifier l\'utilisateur',
      onSubmit: _submit,
      fields: [
        AppTextField(controller: _name, label: 'Nom', maxLength: 120),
        AppTextField(
          controller: _email,
          label: 'Email',
          maxLength: 120,
          keyboardType: TextInputType.emailAddress,
        ),
        AppTextField(
          controller: _password,
          label: isNew ? 'Mot de passe' : 'Nouveau mot de passe',
          hint: isNew ? null : 'Vide : inchangé',
          required: isNew,
          obscure: true,
          maxLength: 72,
          validator: (_) =>
              _password.text.length < 8 ? '8 caractères minimum' : null,
        ),
        DropdownButtonFormField<UserRole>(
          initialValue: _role,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Rôle'),
          items: [
            for (final role in UserRole.values)
              DropdownMenuItem(value: role, child: Text(role.label)),
          ],
          onChanged: (role) => setState(() {
            _role = role!;
            _profileId = null;
          }),
        ),
        if (_role != UserRole.admin)
          DropdownButtonFormField<int?>(
            key: ValueKey(_role),
            initialValue: profiles.containsKey(_profileId) ? _profileId : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _role == UserRole.student
                  ? 'Fiche étudiant'
                  : 'Fiche enseignant',
              helperText: 'Sans fiche, la personne ne verra aucune donnée.',
              helperMaxLines: 2,
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text('Aucune')),
              for (final MapEntry(key: id, value: name) in profiles.entries)
                DropdownMenuItem(
                  value: id,
                  child: Text(name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => _profileId = id,
          ),
      ],
    );
  }
}
