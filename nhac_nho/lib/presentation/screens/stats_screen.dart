// Màn hình Báo cáo phong cách Notebook Editorial: Dual Donut, Bar Chart, Ma trận chấm/sao tuần & Capsule 7 ngày.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/entities/completion_log.dart';
import '../../domain/entities/user_settings.dart';
import '../theme/app_theme.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  static String _weekdayLabelFromKey(String yyyyMmDd) {
    final dt = DateTime.tryParse(yyyyMmDd);
    if (dt == null) return yyyyMmDd;
    switch (dt.weekday) {
      case DateTime.monday:
        return 'T2';
      case DateTime.tuesday:
        return 'T3';
      case DateTime.wednesday:
        return 'T4';
      case DateTime.thursday:
        return 'T5';
      case DateTime.friday:
        return 'T6';
      case DateTime.saturday:
        return 'T7';
      case DateTime.sunday:
        return 'CN';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(reminderControllerProvider);
    final settings =
        ref.watch(userSettingsProvider).value ?? const UserSettings();
    final persona = settings.personaMode;
    final isKids = persona == ExperiencePersona.kidsFun;
    final theme = Theme.of(context);
    final palette = BentoPalette.of(context, persona: persona);

    return Scaffold(
      appBar: AppBar(
        title: Text(isKids ? 'Bảng Sao Tuần ⭐' : 'Báo cáo tháng & tuần'),
      ),
      body: asyncState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Lỗi tải báo cáo: $err')),
        data: (state) {
          final routineRates = state.routineRates7Days;
          final taskRates = state.taskRates7Days;

          final routineAvg = routineRates.isEmpty
              ? 0
              : ((routineRates.values.reduce((a, b) => a + b) /
                          routineRates.length) *
                      100)
                  .round();
          final taskAvg = taskRates.isEmpty
              ? 0
              : ((taskRates.values.reduce((a, b) => a + b) / taskRates.length) *
                      100)
                  .round();

          final todayTasks = state.todayTasks.where((r) => r.enabled).toList();
          final todayTasksDone = todayTasks
              .where(
                (r) =>
                    r.id != null &&
                    state.todayLogs[r.id] == CompletionStatus.done,
              )
              .length;

          final todayRoutines =
              state.todayRoutines.where((r) => r.enabled).toList();
          final todayRoutinesDone = todayRoutines
              .where(
                (r) =>
                    r.id != null &&
                    state.todayLogs[r.id] == CompletionStatus.done,
              )
              .length;

          final combinedAvg = ((routineAvg + taskAvg) / 2).round();
          final avgItemsPerDay = state.todayTotalEnabled;
          final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

          final taskDonut = _NotebookDonutCard(
            title: isKids ? 'Nhiệm vụ học & chơi' : 'Công việc',
            done: todayTasksDone,
            total: todayTasks.length,
            percent: taskAvg,
            accentColor: palette.accentSage,
            surfaceColor: palette.bentoTodo,
            palette: palette,
          );

          final routineDonut = _NotebookDonutCard(
            title: isKids ? 'Thói quen ngoan & Thuốc' : 'Thói quen & Thuốc',
            done: todayRoutinesDone,
            total: todayRoutines.length,
            percent: routineAvg,
            accentColor: palette.accentCoral,
            surfaceColor: palette.bentoCalendar,
            palette: palette,
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isKids ? palette.bentoGoals : palette.bentoHabits,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: palette.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isKids ? LucideIcons.star : LucideIcons.flame,
                          size: 38,
                          color:
                              isKids ? palette.accentButter : palette.accentCoral,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isKids
                                    ? 'Chuỗi ngày Siêu Nhí'
                                    : 'Chuỗi duy trì hiện tại',
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                '${state.currentStreak} ngày liên tiếp',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isKids
                                    ? 'Mỗi ngày đạt ≥ 80% nhiệm vụ là bé nối dài chuỗi sao thưởng!'
                                    : 'Tính khi hoàn thành ≥ 80% thói quen sinh hoạt & thuốc mỗi ngày.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (largeText) ...[
                    taskDonut,
                    const SizedBox(height: 12),
                    routineDonut,
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: taskDonut),
                        const SizedBox(width: 12),
                        Expanded(child: routineDonut),
                      ],
                    ),
                  const SizedBox(height: 14),
                  _EditorialMetricsStrip(
                    avgPerDay: avgItemsPerDay,
                    doneToday: state.todayDoneCount,
                    overallRate: combinedAvg,
                    palette: palette,
                    largeText: largeText,
                  ),
                  const SizedBox(height: 14),
                  _WeeklyDotMatrixCard(
                    routineRates: routineRates,
                    taskRates: taskRates,
                    palette: palette,
                    isKids: isKids,
                  ),
                  const SizedBox(height: 14),
                  _SevenDayCapsuleCard(
                    rates: routineRates,
                    palette: palette,
                    isKids: isKids,
                  ),
                  const SizedBox(height: 14),
                  _SevenDayChartCard(
                    title: 'Biểu đồ tuân thủ 7 ngày (Thói quen & Thuốc)',
                    rates: routineRates,
                    barColor: palette.accentCoral,
                    palette: palette,
                  ),
                  const SizedBox(height: 14),
                  _SevenDayChartCard(
                    title: 'Biểu đồ hoàn thành Công việc 7 ngày',
                    rates: taskRates,
                    barColor: palette.accentSage,
                    palette: palette,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotebookDonutCard extends StatelessWidget {
  const _NotebookDonutCard({
    required this.title,
    required this.done,
    required this.total,
    required this.percent,
    required this.accentColor,
    required this.surfaceColor,
    required this.palette,
  });

  final String title;
  final int done;
  final int total;
  final int percent;
  final Color accentColor;
  final Color surfaceColor;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillVal = percent > 0 ? percent.toDouble() : 0.01;
    final remVal = (100 - percent).clamp(0.01, 100).toDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        startDegreeOffset: -90,
                        sectionsSpace: 0,
                        centerSpaceRadius: 22,
                        sections: [
                          PieChartSectionData(
                            value: fillVal,
                            color: accentColor,
                            radius: 9,
                            showTitle: false,
                          ),
                          PieChartSectionData(
                            value: remVal,
                            color: palette.surfaceCard.withValues(alpha: 0.7),
                            radius: 9,
                            showTitle: false,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hôm nay: $done/$total',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'TB 7 ngày: $percent%',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditorialMetricsStrip extends StatelessWidget {
  const _EditorialMetricsStrip({
    required this.avgPerDay,
    required this.doneToday,
    required this.overallRate,
    required this.palette,
    required this.largeText,
  });

  final int avgPerDay;
  final int doneToday;
  final int overallRate;
  final BentoPalette palette;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _MetricCallout(
        label: 'TB mục/ngày',
        value: '$avgPerDay',
        palette: palette,
      ),
      _MetricCallout(
        label: 'Đã xong hôm nay',
        value: '$doneToday',
        palette: palette,
      ),
      _MetricCallout(
        label: 'Tỷ lệ tuần',
        value: '$overallRate%',
        palette: palette,
      ),
    ];

    if (largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            tiles[i],
            if (i < tiles.length - 1) const SizedBox(height: 8),
          ],
        ],
      );
    }

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          Expanded(child: tiles[i]),
          if (i < tiles.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _MetricCallout extends StatelessWidget {
  const _MetricCallout({
    required this.label,
    required this.value,
    required this.palette,
  });

  final String label;
  final String value;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _WeeklyDotMatrixCard extends StatelessWidget {
  const _WeeklyDotMatrixCard({
    required this.routineRates,
    required this.taskRates,
    required this.palette,
    required this.isKids,
  });

  final Map<String, double> routineRates;
  final Map<String, double> taskRates;
  final BentoPalette palette;
  final bool isKids;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keys = routineRates.keys.toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isKids ? 'Bảng Sao Tuần ⭐' : 'Ma trận duy trì 7 ngày',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isKids
                ? 'Mỗi ngôi sao vàng là một ngày bé chăm ngoan hoàn thành lịch!'
                : 'Mỗi chấm đậm thể hiện mức hoàn thành ≥ 70% trong ngày.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (keys.isEmpty)
            const Text('Chưa có dữ liệu 7 ngày.')
          else ...[
            _DotRow(
              label: isKids ? 'Thói quen' : 'Thói quen & Thuốc',
              keys: keys,
              rates: routineRates,
              activeColor: isKids ? palette.accentButter : palette.accentCoral,
              palette: palette,
              useStars: isKids,
            ),
            const SizedBox(height: 10),
            _DotRow(
              label: isKids ? 'Nhiệm vụ' : 'Công việc',
              keys: keys,
              rates: taskRates,
              activeColor: isKids ? palette.accentButter : palette.accentSage,
              palette: palette,
              useStars: isKids,
            ),
          ],
        ],
      ),
    );
  }
}

class _DotRow extends StatelessWidget {
  const _DotRow({
    required this.label,
    required this.keys,
    required this.rates,
    required this.activeColor,
    required this.palette,
    required this.useStars,
  });

  final String label;
  final List<String> keys;
  final Map<String, double> rates;
  final Color activeColor;
  final BentoPalette palette;
  final bool useStars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: keys.map((k) {
            final rate = rates[k] ?? 0.0;
            final achieved = rate >= 0.7;
            final partial = rate > 0 && !achieved;
            final dayLabel = StatsScreen._weekdayLabelFromKey(k);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (useStars)
                  Icon(
                    LucideIcons.star,
                    size: 24,
                    color: achieved
                        ? activeColor
                        : (partial
                            ? activeColor.withValues(alpha: 0.45)
                            : palette.cardBorder),
                  )
                else
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: achieved
                          ? activeColor
                          : (partial
                              ? activeColor.withValues(alpha: 0.35)
                              : palette.bentoTodo),
                      border: Border.all(
                        color: achieved ? activeColor : palette.cardBorder,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(dayLabel, style: theme.textTheme.labelSmall),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SevenDayCapsuleCard extends StatelessWidget {
  const _SevenDayCapsuleCard({
    required this.rates,
    required this.palette,
    required this.isKids,
  });

  final Map<String, double> rates;
  final BentoPalette palette;
  final bool isKids;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = rates.entries.toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.bentoGoals,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nhịp độ 7 ngày (T2–CN)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            const Text('Chưa có dữ liệu 7 ngày.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: entries.map((e) {
                  final pct = e.value.clamp(0.0, 1.0);
                  final dayLabel = StatsScreen._weekdayLabelFromKey(e.key);
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 84,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: palette.surfaceCard,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.cardBorder),
                          ),
                          child: FractionallySizedBox(
                            heightFactor: pct.clamp(0.12, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: pct >= 0.8
                                    ? palette.accentSage
                                    : (pct > 0
                                        ? palette.accentCoral
                                        : palette.cardBorder),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          dayLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _SevenDayChartCard extends StatelessWidget {
  const _SevenDayChartCard({
    required this.title,
    required this.rates,
    required this.barColor,
    required this.palette,
  });

  final String title;
  final Map<String, double> rates;
  final Color barColor;
  final BentoPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = rates.entries.toList();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final reservedBottom = textScale > 1.35 ? 36.0 : 28.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              const Text('Chưa có dữ liệu 7 ngày.')
            else
              SizedBox(
                height: 196,
                child: BarChart(
                  BarChartData(
                    maxY: 100,
                    minY: 0,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 25,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: palette.cardBorder.withValues(alpha: 0.7),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        HorizontalLine(
                          y: 80,
                          color: palette.accentButter.withValues(alpha: 0.75),
                          strokeWidth: 1.5,
                          dashArray: [6, 4],
                        ),
                      ],
                    ),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '${rod.toY.round()}%',
                            TextStyle(
                              color: theme.colorScheme.onInverseSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: textScale > 1.35 ? 50 : 38,
                          interval: 50,
                          getTitlesWidget: (value, meta) => Text(
                            '${value.toInt()}%',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: reservedBottom,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= entries.length) {
                              return const SizedBox.shrink();
                            }
                            final key = entries[idx].key;
                            final shortDate =
                                key.length >= 10 ? key.substring(8, 10) : key;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                shortDate,
                                style: theme.textTheme.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(entries.length, (i) {
                      final pct =
                          (entries[i].value * 100).clamp(0, 100).toDouble();
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: pct,
                            width: 18,
                            color: barColor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: 100,
                              color: palette.bentoTodo,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
