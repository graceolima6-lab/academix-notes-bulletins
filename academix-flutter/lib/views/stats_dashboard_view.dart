import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

typedef _Row = Map<String, dynamic>;

class StatsDashboardView extends StatefulWidget {
  final String apiBaseUrl;

  const StatsDashboardView({
    super.key,
    this.apiBaseUrl = 'http://localhost:3000',
  });

  @override
  State<StatsDashboardView> createState() => _StatsDashboardViewState();
}

class _StatsDashboardViewState extends State<StatsDashboardView> {
  bool _isLoading = false;
  String? _errorMessage;

  String _selectedPromotion = 'Toutes les promotions';
  List<String> _promotions = ['Toutes les promotions'];

  double _moyenneClasse = 0.0;
  double _tauxReussite = 0.0;
  List<_Row> _top5 = [];
  List<_Row> _chartItems = [];

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse('${widget.apiBaseUrl}/api/stats').replace(
        queryParameters: _selectedPromotion == 'Toutes les promotions'
            ? null
            : {'promotion': _selectedPromotion},
      );

      final response = await http.get(uri);
      if (response.statusCode != 200) {
        throw Exception('Erreur serveur (${response.statusCode})');
      }

      final dynamic decoded = jsonDecode(response.body);
      final Map<String, dynamic> data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};

      final List<String> fetchedPromotions = ['Toutes les promotions'];
      if (data['promotions'] is List) {
        for (final item in data['promotions'] as List) {
          final p = item.toString().trim();
          if (p.isNotEmpty && !fetchedPromotions.contains(p)) {
            fetchedPromotions.add(p);
          }
        }
      }

      final List<_Row> top5List = [];
      if (data['top5'] is List) {
        for (final item in data['top5'] as List) {
          if (item is _Row) {
            top5List.add(item);
          }
        }
      }

      final List<_Row> chartList = [];
      if (data['chartItems'] is List) {
        for (final item in data['chartItems'] as List) {
          if (item is _Row) {
            chartList.add(item);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _promotions = fetchedPromotions;
        if (!_promotions.contains(_selectedPromotion)) {
          _selectedPromotion = 'Toutes les promotions';
        }
        _moyenneClasse = (data['moyenneClasse'] as num?)?.toDouble() ?? 0.0;
        _tauxReussite = (data['tauxReussite'] as num?)?.toDouble() ?? 0.0;
        _top5 = top5List;
        _chartItems = chartList;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de charger les statistiques : $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tableau de bord Statistique',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<String>(
                  key: ValueKey<String>(
                    '$_selectedPromotion-${_promotions.join('|')}',
                  ),
                  initialValue: _selectedPromotion,
                  decoration: InputDecoration(
                    labelText: 'Toutes les promotions',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  items: _promotions
                      .map(
                        (promo) => DropdownMenuItem<String>(
                          value: promo,
                          child: Text(promo),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedPromotion = value);
                    _fetchStats();
                  },
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: _isLoading ? null : _fetchStats,
                tooltip: 'Actualiser',
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ],
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  title: 'Moyenne de la classe',
                  value: '${_moyenneClasse.toStringAsFixed(2)} / 20',
                  valueColor: const Color(0xFF2962FF),
                  icon: Icons.show_chart,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _KpiCard(
                  title: 'Taux de réussite',
                  value: '${_tauxReussite.toStringAsFixed(1)} %',
                  valueColor: const Color(0xFFEF8C18),
                  icon: Icons.bar_chart,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: _AverageBarChart(items: _chartItems),
          ),
          const SizedBox(height: 24),
          const Text(
            'Top 5 des étudiants',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          if (_top5.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('Aucune note enregistrée pour le moment.'),
            )
          else
            ...List.generate(_top5.length, (index) {
              final student = _top5[index];
              final matricule = (student['matricule'] ?? '').toString();
              final nom = (student['nom'] ?? '').toString();
              final moyenne = (student['moyenne'] as num?)?.toDouble() ?? 0.0;
              final initial = nom.isNotEmpty ? nom[0].toUpperCase() : '?';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFECEEF2)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xFF9AA2B1),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        '$matricule, $nom, ${moyenne.toStringAsFixed(2)}/20',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${moyenne.toStringAsFixed(2)} / 20',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;
  final IconData icon;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, color: const Color(0xFF68B684), size: 22),
        ],
      ),
    );
  }
}

class _AverageBarChart extends StatelessWidget {
  final List<_Row> items;

  const _AverageBarChart({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Text(
            'Aucune donnée à afficher sur le graphique.',
            style: TextStyle(color: Color(0xFF6B7280)),
          ),
        ),
      );
    }

    const double maxScore = 20.0;
    const double chartHeight = 160.0;

    return SizedBox(
      height: chartHeight + 34,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 78,
            child: Row(
              children: [
                const RotatedBox(
                  quarterTurns: 3,
                  child: Text(
                    'Moyenne / 20',
                    style: TextStyle(fontSize: 11, color: Color(0xFF374151)),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  height: chartHeight,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('20', style: TextStyle(fontSize: 11)),
                      Text('16', style: TextStyle(fontSize: 11)),
                      Text('12', style: TextStyle(fontSize: 11)),
                      Text('8', style: TextStyle(fontSize: 11)),
                      Text('4', style: TextStyle(fontSize: 11)),
                      Text('0', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = (constraints.maxWidth / items.length).clamp(
                  18.0,
                  44.0,
                );

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: items.map((item) {
                      final moyenne =
                          ((item['moyenne'] as num?)?.toDouble() ?? 0.0).clamp(
                            0.0,
                            maxScore,
                          );
                      final matricule = (item['matricule'] ?? '').toString();
                      final barHeight = (moyenne / maxScore) * chartHeight;
                      final barColor = moyenne >= 10
                          ? const Color(0xFF3B82F6)
                          : const Color(0xFFEF4444);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Tooltip(
                              message:
                                  '${item['nom'] ?? matricule} : ${moyenne.toStringAsFixed(2)} / 20',
                              child: Container(
                                width: barWidth,
                                height: barHeight,
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: barWidth + 8,
                              child: Text(
                                matricule,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardStudentRow {
  final String id;
  final String matricule;
  final String nomComplet;
  final String promotion;
  final double moyenne;
  final String mention;

  const DashboardStudentRow({
    required this.id,
    required this.matricule,
    required this.nomComplet,
    required this.promotion,
    required this.moyenne,
    required this.mention,
  });
}

class DashboardStatsTab extends StatelessWidget {
  final int nbEtudiants;
  final int nbEnseignants;
  final int nbCours;
  final double moyenneGenerale;
  final double tauxReussite;
  final List<DashboardStudentRow> lignes;
  final void Function(DashboardStudentRow row) onOuvrirBulletin;

  const DashboardStatsTab({
    super.key,
    required this.nbEtudiants,
    required this.nbEnseignants,
    required this.nbCours,
    required this.moyenneGenerale,
    required this.tauxReussite,
    required this.lignes,
    required this.onOuvrirBulletin,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatCard(
                titre: 'Étudiants',
                valeur: '$nbEtudiants',
                icone: Icons.school,
                couleur: cs.primary,
              ),
              _StatCard(
                titre: 'Enseignants',
                valeur: '$nbEnseignants',
                icone: Icons.person,
                couleur: cs.secondary,
              ),
              _StatCard(
                titre: 'Cours',
                valeur: '$nbCours',
                icone: Icons.menu_book,
                couleur: cs.tertiary,
              ),
              _StatCard(
                titre: 'Moyenne générale',
                valeur: '${moyenneGenerale.toStringAsFixed(2)} / 20',
                icone: Icons.analytics,
                couleur: Colors.indigo,
              ),
              _StatCard(
                titre: 'Taux de réussite',
                valeur: '${tauxReussite.toStringAsFixed(1)} %',
                icone: Icons.verified,
                couleur: Colors.teal,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Tableau des statistiques & moyennes par étudiant',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade300),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Matricule')),
                  DataColumn(label: Text('Étudiant')),
                  DataColumn(label: Text('Promotion')),
                  DataColumn(label: Text('Moyenne / 20')),
                  DataColumn(label: Text('Progression')),
                  DataColumn(label: Text('Mention')),
                  DataColumn(label: Text('Bulletin')),
                ],
                rows: lignes.map((row) {
                  final ratio = (row.moyenne / 20).clamp(0.0, 1.0);
                  final admis = row.moyenne >= 10;
                  return DataRow(
                    cells: [
                      DataCell(Text(row.matricule)),
                      DataCell(Text(row.nomComplet)),
                      DataCell(Text(row.promotion)),
                      DataCell(
                        Text(
                          row.moyenne.toStringAsFixed(2),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: admis
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 110,
                          child: LinearProgressIndicator(
                            value: ratio,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      DataCell(Chip(label: Text(row.mention))),
                      DataCell(
                        IconButton(
                          tooltip: 'Éditer le bulletin',
                          icon: const Icon(Icons.picture_as_pdf),
                          onPressed: () => onOuvrirBulletin(row),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    ); // Column // SingleChildScrollView
  }
}

class _StatCard extends StatelessWidget {
  final String titre;
  final String valeur;
  final IconData icone;
  final Color couleur;

  const _StatCard({
    required this.titre,
    required this.valeur,
    required this.icone,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 195,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: couleur.withValues(alpha: 0.12),
                foregroundColor: couleur,
                child: Icon(icone),
              ),
              const SizedBox(height: 12),
              Text(
                valeur,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(titre, style: TextStyle(color: Colors.grey.shade700)),
            ],
          ),
        ),
      ),
    );
  }
}
