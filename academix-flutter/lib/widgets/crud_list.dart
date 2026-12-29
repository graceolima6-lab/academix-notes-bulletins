import 'package:flutter/material.dart';

import 'common.dart';

/// Écran de liste commun aux étudiants, cours et enseignants :
/// chargement, recherche, filtre, ajout, modification et suppression.
class CrudList<T> extends StatefulWidget {
  const CrudList({
    super.key,
    required this.load,
    required this.searchHint,
    required this.searchText,
    required this.filterLabel,
    required this.filterAllLabel,
    required this.filterValue,
    required this.title,
    required this.subtitle,
    required this.details,
    required this.emptyMessage,
    this.formBuilder,
    this.onDelete,
    this.deleteWarning,
  });

  final Future<List<T>> Function() load;
  final String searchHint;

  /// Texte dans lequel la recherche s'effectue.
  final String Function(T item) searchText;

  final String filterLabel;
  final String filterAllLabel;
  final String Function(T item) filterValue;

  final String Function(T item) title;
  final String Function(T item) subtitle;

  /// Informations de la fiche détaillée : libellé → valeur.
  final Map<String, String> Function(T item) details;
  final String emptyMessage;

  /// Formulaire d'ajout (item null) ou de modification. Null : lecture seule.
  final Widget Function(T? item)? formBuilder;
  final Future<void> Function(T item)? onDelete;
  final String? deleteWarning;

  @override
  State<CrudList<T>> createState() => _CrudListState<T>();
}

class _CrudListState<T> extends State<CrudList<T>> {
  final _search = TextEditingController();
  List<T>? _items;
  String? _error;
  String? _filter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await widget.load();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
        // Le filtre disparaît si plus aucun élément ne lui correspond.
        if (!items.any((item) => widget.filterValue(item) == _filter)) {
          _filter = null;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _openForm([T? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => widget.formBuilder!(item),
    );
    if (saved != true || !mounted) return;
    showMessage(context, 'Enregistrement effectué');
    await _load();
  }

  Future<void> _delete(T item) async {
    final deleted = await confirmDelete(
      context,
      name: widget.title(item),
      warning: widget.deleteWarning,
      onDelete: () => widget.onDelete!(item),
    );
    if (deleted) await _load();
  }

  void _showDetails(T item) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            children: [
              ListTile(
                title: Text(
                  widget.title(item),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final entry in widget.details(item).entries)
                ListTile(
                  dense: true,
                  title: Text(entry.key),
                  subtitle: Text(entry.value),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator())
          : CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _load);
    }

    final query = _search.text.trim().toLowerCase();
    final visible = items
        .where((item) =>
            (_filter == null || widget.filterValue(item) == _filter) &&
            widget.searchText(item).toLowerCase().contains(query))
        .toList();
    final options = items.map(widget.filterValue).toSet().toList()..sort();

    return Scaffold(
      floatingActionButton: widget.formBuilder == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    isDense: true,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                FilterDropdown(
                  label: widget.filterLabel,
                  allLabel: widget.filterAllLabel,
                  value: _filter,
                  options: options,
                  onChanged: (value) => setState(() => _filter = value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${visible.length} résultat(s)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? CenteredMessage(
                    items.isEmpty ? widget.emptyMessage : 'Aucun résultat.',
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                      itemCount: visible.length,
                      itemBuilder: (_, index) => _buildTile(visible[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(T item) {
    final title = widget.title(item);
    return Card(
      child: ListTile(
        onTap: () => _showDetails(item),
        leading: CircleAvatar(
          child: Text(title.isEmpty ? '?' : title.characters.first.toUpperCase()),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(widget.subtitle(item)),
        trailing: widget.formBuilder == null
            ? null
            : PopupMenuButton<VoidCallback>(
                tooltip: 'Actions',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => _openForm(item),
                    child: const Text('Modifier'),
                  ),
                  PopupMenuItem(
                    value: () => _delete(item),
                    child: const Text('Supprimer'),
                  ),
                ],
              ),
      ),
    );
  }
}
