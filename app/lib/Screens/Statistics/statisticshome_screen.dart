// Weekly study hours chart. Weeks run Friday to Thursday.
import 'package:app/core/utils/week_utils.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:app/core/services/storage_service.dart';

// This widget shows the study statistics.
class StatisticshomeScreen extends StatefulWidget {
  const StatisticshomeScreen({super.key});

  // This function creates the state of this widget.
  @override
  State<StatisticshomeScreen> createState() => _StatisticshomeScreenState();
}

// This class manages the selected week and chart data.
class _StatisticshomeScreenState extends State<StatisticshomeScreen> {
  bool _loading = true;

  Map<String, dynamic> _allData = {};
  List<_StudyPoint> _points = [];

  late DateTime _currentWeekStart;

  // This function starts on the current week and loads hours.
  @override
  void initState() {
    super.initState();

    _currentWeekStart = getStartOfWeek(DateTime.now());

    _loadStudyHours();
  }

  // This function returns the Friday of a week.
  DateTime getStartOfWeek(DateTime date) => WeekUtils.startOfWeek(date);

  // This function returns the Thursday of a week.
  DateTime getEndOfWeek(DateTime date) => WeekUtils.endOfWeek(date);

  // This function reads study hours from daily check-ins.
  Future<void> _loadStudyHours() async {
    try {
      _allData = await StorageService.readMap('daily_checkin');

      setState(() {
        _points = getWeekPoints(_currentWeekStart, _allData);

        _loading = false;
      });
    } catch (e) {
      setState(() {
        _points = getWeekPoints(_currentWeekStart, {});

        _loading = false;
      });
    }
  }

  // This function prepares the 7 chart points of a week.
  List<_StudyPoint> getWeekPoints(
    DateTime weekStart,
    Map<String, dynamic> allData,
  ) {
    List<_StudyPoint> weekPoints = [];

    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));

      final key = '${day.year}-${day.month}-${day.day}';

      double hours = 0;

      if (allData.containsKey(key)) {
        final data = allData[key];

        if (data is Map<String, dynamic>) {
          hours = (data['study_hours'] is num)
              ? (data['study_hours'] as num).toDouble()
              : double.tryParse(data['study_hours']?.toString() ?? '') ?? 0;
        }
      }

      weekPoints.add(
        _StudyPoint(rawDate: key, label: '${day.day}', hours: hours),
      );
    }

    return weekPoints;
  }

  // This function returns the week's date range as text.
  String formatWeekRange() {
    final end = _currentWeekStart.add(const Duration(days: 6));

    return '${_currentWeekStart.day}/${_currentWeekStart.month}'
        ' - '
        '${end.day}/${end.month}';
  }

  // This function shows the previous week.
  void previousWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.subtract(const Duration(days: 7));

      _points = getWeekPoints(_currentWeekStart, _allData);
    });
  }

  // This function shows the next week.
  void nextWeek() {
    setState(() {
      _currentWeekStart = _currentWeekStart.add(const Duration(days: 7));

      _points = getWeekPoints(_currentWeekStart, _allData);
    });
  }

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final maxHours = _points.isEmpty
        ? 0.0
        : _points.map((e) => e.hours).reduce(math.max);

    final chartMaxY = math.max(6.0, (maxHours + 1).ceilToDouble());
    final totalHours = _points.fold(0.0, (sum, item) => sum + item.hours);

    final bestDay = _points.isEmpty
        ? null
        : _points.reduce((a, b) => a.hours >= b.hours ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        backgroundColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: previousWeek,
                      icon: const Icon(Icons.arrow_back_ios),
                    ),
                    Text(
                      formatWeekRange(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: nextWeek,
                      icon: const Icon(Icons.arrow_forward_ios),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: scheme.surface.withValues(alpha: 0.75),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Study Hours',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Friday to Thursday',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        height: 280,
                        child: _StudyLineChart(
                          points: _points,
                          maxY: chartMaxY,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Hours',
                        value: totalHours.toStringAsFixed(1),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: _StatCard(
                        title: 'Best Day',
                        value: bestDay == null
                            ? 'No data'
                            : '${bestDay.label} (${bestDay.hours.toStringAsFixed(1)}h)',
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

// This class holds the hours of one day.
class _StudyPoint {
  final String rawDate;
  final String label;
  final double hours;

  const _StudyPoint({
    required this.rawDate,
    required this.label,
    required this.hours,
  });
}

// This widget shows one statistic.
class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: scheme.surface.withValues(alpha: 0.74),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// This widget shows the study line chart.
class _StudyLineChart extends StatelessWidget {
  final List<_StudyPoint> points;
  final double maxY;

  const _StudyLineChart({required this.points, required this.maxY});

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return CustomPaint(
      painter: _StudyLineChartPainter(
        points: points,
        maxY: maxY,
        lineColor: scheme.primary,
        gridColor: scheme.outlineVariant.withValues(alpha: 0.3),
        fillColor: scheme.primary.withValues(alpha: 0.15),
        labelColor: scheme.onSurfaceVariant,
        axisColor: scheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
      child: const SizedBox.expand(),
    );
  }
}

// This class draws the line chart.
class _StudyLineChartPainter extends CustomPainter {
  final List<_StudyPoint> points;
  final double maxY;
  final Color lineColor;
  final Color gridColor;
  final Color fillColor;
  final Color labelColor;
  final Color axisColor;

  _StudyLineChartPainter({
    required this.points,
    required this.maxY,
    required this.lineColor,
    required this.gridColor,
    required this.fillColor,
    required this.labelColor,
    required this.axisColor,
  });

  // This function draws the grid, line and labels.
  @override
  void paint(Canvas canvas, Size size) {
    const leftPadding = 40.0;
    const rightPadding = 16.0;
    const topPadding = 20.0;
    const bottomPadding = 40.0;

    final chartWidth = size.width - leftPadding - rightPadding;

    final chartHeight = size.height - topPadding - bottomPadding;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i <= 4; i++) {
      final y = topPadding + chartHeight - (chartHeight / 4) * i;

      canvas.drawLine(
        Offset(leftPadding, y),
        Offset(size.width - rightPadding, y),
        gridPaint,
      );
    }

    canvas.drawLine(
      Offset(leftPadding, topPadding),
      Offset(leftPadding, topPadding + chartHeight),
      axisPaint,
    );

    canvas.drawLine(
      Offset(leftPadding, topPadding + chartHeight),
      Offset(size.width - rightPadding, topPadding + chartHeight),
      axisPaint,
    );

    final stepX = chartWidth / (points.length - 1);

    final dots = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final point = points[i];

      final x = leftPadding + stepX * i;

      final normalized = (point.hours / maxY).clamp(0.0, 1.0);

      final y = topPadding + chartHeight - (chartHeight * normalized);

      dots.add(Offset(x, y));
    }

    final fillPath = Path()
      ..moveTo(dots.first.dx, topPadding + chartHeight)
      ..lineTo(dots.first.dx, dots.first.dy);

    for (final dot in dots.skip(1)) {
      fillPath.lineTo(dot.dx, dot.dy);
    }

    fillPath
      ..lineTo(dots.last.dx, topPadding + chartHeight)
      ..close();

    canvas.drawPath(fillPath, fillPaint);

    final linePath = Path()..moveTo(dots.first.dx, dots.first.dy);

    for (final dot in dots.skip(1)) {
      linePath.lineTo(dot.dx, dot.dy);
    }

    canvas.drawPath(linePath, linePaint);

    for (int i = 0; i < dots.length; i++) {
      final dot = dots[i];

      canvas.drawCircle(dot, 5, Paint()..color = Colors.white);

      canvas.drawCircle(dot, 3.5, Paint()..color = lineColor);

      textPainter.text = TextSpan(
        text: points[i].label,
        style: TextStyle(
          color: labelColor,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      );

      textPainter.layout();

      textPainter.paint(
        canvas,
        Offset(dot.dx - textPainter.width / 2, topPadding + chartHeight + 10),
      );
    }
  }

  // This function decides if the chart must be drawn again.
  @override
  bool shouldRepaint(covariant _StudyLineChartPainter oldDelegate) {
    return true;
  }
}
