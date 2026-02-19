import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../domain/entities/decision.dart';
import '../../domain/entities/option.dart';

/// A chart widget that visualizes decision scores using fl_chart.
/// 
/// Displays option scores as a bar chart with proper styling and responsive design.
/// Shows individual factor contributions and total scores.
class ScoreChart extends StatelessWidget {
  /// The decision to visualize
  final Decision decision;
  
  /// Chart height
  final double height;
  
  /// Whether to show factor breakdown
  final bool showFactorBreakdown;
  
  /// Whether to animate the chart
  final bool animate;

  const ScoreChart({
    super.key,
    required this.decision,
    this.height = 300,
    this.showFactorBreakdown = false,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (decision.options.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Görüntülenecek seçenek yok',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    return Container(
      height: height,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chart title
          Text(
            'Seçenek Puanları',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          // Chart
          Expanded(
            child: BarChart(
              _buildBarChartData(theme),
              swapAnimationDuration: animate 
                  ? const Duration(milliseconds: 600)
                  : Duration.zero,
              swapAnimationCurve: Curves.easeInOut,
            ),
          ),
          
          // Legend
          const SizedBox(height: 16),
          _buildLegend(theme),
        ],
      ),
    );
  }

  BarChartData _buildBarChartData(ThemeData theme) {
    final options = decision.options;
    final maxScore = options.map((o) => o.calculatedScore.abs()).reduce((a, b) => a > b ? a : b);
    final chartMaxY = (maxScore * 1.2).ceilToDouble();
    final chartMinY = options.any((o) => o.calculatedScore < 0) 
        ? -chartMaxY 
        : 0.0;

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: chartMaxY,
      minY: chartMinY,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (group) => theme.colorScheme.inverseSurface,
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final option = options[group.x.toInt()];
            return BarTooltipItem(
              '${option.title}\nPuan: ${option.calculatedScore}\n${option.factors.length} faktör',
              TextStyle(
                color: theme.colorScheme.onInverseSurface,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index >= 0 && index < options.length) {
                final option = options[index];
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _truncateTitle(option.title, 10),
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return const Text('');
            },
            reservedSize: 40,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              return Text(
                value.toInt().toString(),
                style: theme.textTheme.bodySmall,
              );
            },
            reservedSize: 40,
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.3),
          ),
          left: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      barGroups: _buildBarGroups(theme),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: chartMaxY > 0 ? chartMaxY / 5 : 1.0,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: theme.colorScheme.outline.withOpacity(0.1),
            strokeWidth: 1,
          );
        },
      ),
    );
  }

  List<BarChartGroupData> _buildBarGroups(ThemeData theme) {
    return decision.options.asMap().entries.map((entry) {
      final index = entry.key;
      final option = entry.value;
      final score = option.calculatedScore.toDouble();
      
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: score,
            color: _getBarColor(option, theme),
            width: 20,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 0,
              color: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      );
    }).toList();
  }

  Color _getBarColor(Option option, ThemeData theme) {
    final score = option.calculatedScore;
    final bestScore = decision.highestScore;
    
    if (score == bestScore && score > 0) {
      return Colors.green;
    } else if (score > 0) {
      return Colors.lightGreen;
    } else if (score < 0) {
      return Colors.red;
    } else {
      return theme.colorScheme.outline;
    }
  }

  Widget _buildLegend(ThemeData theme) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildLegendItem(
          color: Colors.green,
          label: 'En İyi Seçenek',
          theme: theme,
        ),
        _buildLegendItem(
          color: Colors.lightGreen,
          label: 'Pozitif Puan',
          theme: theme,
        ),
        _buildLegendItem(
          color: Colors.red,
          label: 'Negatif Puan',
          theme: theme,
        ),
        _buildLegendItem(
          color: theme.colorScheme.outline,
          label: 'Nötr Puan',
          theme: theme,
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  String _truncateTitle(String title, int maxLength) {
    if (title.length <= maxLength) return title;
    return '${title.substring(0, maxLength)}...';
  }
}

/// A detailed chart showing factor contributions for a specific option
class FactorContributionChart extends StatelessWidget {
  /// The option to analyze
  final Option option;
  
  /// Chart height
  final double height;

  const FactorContributionChart({
    super.key,
    required this.option,
    this.height = 250,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (option.factors.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Görüntülenecek faktör yok',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    return Container(
      height: height,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Faktör Katkıları - ${option.title}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          
          Expanded(
            child: BarChart(
              _buildFactorChartData(theme),
              swapAnimationDuration: const Duration(milliseconds: 600),
              swapAnimationCurve: Curves.easeInOut,
            ),
          ),
        ],
      ),
    );
  }

  BarChartData _buildFactorChartData(ThemeData theme) {
    final factors = option.factors;
    final maxContribution = factors
        .map((f) => f.scoreContribution.abs())
        .reduce((a, b) => a > b ? a : b);
    final chartMaxY = (maxContribution * 1.2).ceilToDouble();
    final chartMinY = factors.any((f) => f.scoreContribution < 0) 
        ? -chartMaxY 
        : 0.0;

    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: chartMaxY,
      minY: chartMinY,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (group) => theme.colorScheme.inverseSurface,
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final factor = factors[group.x.toInt()];
            return BarTooltipItem(
              '${factor.description}\nAğırlık: ${factor.weight}\nEtki: ${factor.impact == 1 ? 'Olumlu' : 'Olumsuz'}\nKatkı: ${factor.scoreContribution}',
              TextStyle(
                color: theme.colorScheme.onInverseSurface,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              final index = value.toInt();
              if (index >= 0 && index < factors.length) {
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'F${index + 1}',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return const Text('');
            },
            reservedSize: 30,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              return Text(
                value.toInt().toString(),
                style: theme.textTheme.bodySmall,
              );
            },
            reservedSize: 40,
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.3),
          ),
          left: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      barGroups: factors.asMap().entries.map((entry) {
        final index = entry.key;
        final factor = entry.value;
        final contribution = factor.scoreContribution.toDouble();
        
        return BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: contribution,
              color: factor.impact == 1 ? Colors.green : Colors.red,
              width: 16,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
          ],
        );
      }).toList(),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: chartMaxY > 0 ? chartMaxY / 5 : 1.0,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: theme.colorScheme.outline.withOpacity(0.1),
            strokeWidth: 1,
          );
        },
      ),
    );
  }
}