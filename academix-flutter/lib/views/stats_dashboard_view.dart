import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/common.dart';

/// Tableau de bord : indicateurs, graphique et classement, filtrables par promotion.
class StatsDashboardView extends StatefulWidget {
  const StatsDashboardView({super.key, required this.api});

  final ApiService api;

  @override
  State<StatsDashboardView> createState() => _StatsDashboardViewState();
}

class _StatsDashboardViewState extends State<StatsDashboardView> {
  String? _promotion;
  Stats? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final promotion = _promotion;
    try {
      final stats = await widget.api.stats(promotion: promotion);
      // Ignore la réponse si le filtre a changé entre-temps.
      if (!mounted || promotion != _promotion) return;
      setState(() {
        _stats = stats;
        _error = null;
      });
    } catch (e) {
      if (mounted && promotion == _promotion) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return CenteredMessage(_error!, icon: Icons.cloud_off, onRetry: _load);
    }
    final stats = _stats;
    if (stats == null) return const Center(child: CircularProgressIndicator());

    const blue = Color(0xFF2962FF);
    const orange = Color(0xFFB45309);
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          FilterDropdown(
            label: 'Promotion',
            allLabel: 'Toutes les promotions',
            value: _promotion,
            options: stats.promotions,
            onChanged: (value) {
              setState(() => _promotion = value);
              _load();
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  title: 'Étudiants',
                  value: '${stats.studentCount}',
                  valueColor: blue,
                  icon: Icons.people_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  title: 'Cours',
                  value: '${stats.courseCount}',
                  valueColor: blue,
                  icon: Icons.menu_book_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  title: 'Moyenne',
                  value: '${stats.classAverage.toStringAsFixed(2)} / 20',
                  valueColor: orange,
                  icon: Icons.show_chart,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KpiCard(
                  title: 'Réussite',
                  value: '${stats.successRate.toStringAsFixed(1)} %',
                  valueColor: orange,
                  icon: Icons.check_circle_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Moyenne par étudiant', style: titleStyle),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _AverageBarChart(items: stats.averages),
            ),
          ),
          const SizedBox(height: 20),
          Text('Top 5 des étudiants', style: titleStyle),
          const SizedBox(height: 8),
          if (stats.top5.isEmpty)
            const Text('Aucune note enregistrée pour le moment.'),
          for (final (index, student) in stats.top5.indexed)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(student.name),
                subtitle: Text(student.matricule),
                trailing: Text(
                  '${student.average.toStringAsFixed(2)} / 20',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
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
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: valueColor),
                  const SizedBox(width: 6),
                  Expanded(child: Text(title, overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _AverageBarChart extends StatelessWidget {
  final List<StudentAverage> items;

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
                final barWidth =
                    (constraints.maxWidth / items.length).clamp(18.0, 44.0);

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: items.map((item) {
                      final moyenne =
                          item.average.clamp(0.0, maxScore);
                      final matricule = item.matricule;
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
                                  '${item.name} : ${moyenne.toStringAsFixed(2)} / 20',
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