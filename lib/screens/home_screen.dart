import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:weight_tracker_app/models/weight_entry.dart';
import 'package:intl/intl.dart';
import '../providers/weight_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WeightProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              const _AppBarSection(),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _CurrentWeightCard(provider: provider),
                    const SizedBox(height: 20),
                    _WeightChart(provider: provider),
                    const SizedBox(height: 20),
                    _StatisticsSection(provider: provider),
                  ]),
                ),
              ),
            ],
          ),
          floatingActionButton: _AddWeightFAB(),
        );
      },
    );
  }
}

class _AppBarSection extends StatelessWidget {
  const _AppBarSection();

  @override
  Widget build(BuildContext context) {
    return const SliverAppBar.large(
      title: Text('Weight Tracker'),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
    );
  }
}

class _AddWeightFAB extends StatelessWidget {
  const _AddWeightFAB();

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      elevation: 0,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
      onPressed: () => _showAddWeightDialog(context),
      tooltip: 'Add weight entry',
      child: const Icon(Icons.add),
    );
  }

  void _showAddWeightDialog(BuildContext context) {
    final weightController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    DateTime selectedDate = DateTime.now();
    final focusNode = FocusNode();

    // Delay focus to wait for dialog to show
    Future.delayed(const Duration(milliseconds: 100), () {
      if (focusNode.canRequestFocus) {
        focusNode.requestFocus();
      }
    });

    showDialog(
      context: context,
      builder: (context) => _AddWeightDialog(
        weightController: weightController,
        formKey: formKey,
        selectedDate: selectedDate,
        focusNode: focusNode,
      ),
    ).then((_) {
      // Clean up resources
      weightController.dispose();
      focusNode.dispose();
    });
  }
}

class _AddWeightDialog extends StatefulWidget {
  final TextEditingController weightController;
  final GlobalKey<FormState> formKey;
  final DateTime selectedDate;
  final FocusNode focusNode;

  const _AddWeightDialog({
    required this.weightController,
    required this.formKey,
    required this.selectedDate,
    required this.focusNode,
  });

  @override
  State<_AddWeightDialog> createState() => _AddWeightDialogState();
}

class _AddWeightDialogState extends State<_AddWeightDialog> {
  late DateTime selectedDate;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.selectedDate;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log Weight'),
      content: Form(
        key: widget.formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _WeightInputField(
              controller: widget.weightController,
              focusNode: widget.focusNode,
              formKey: widget.formKey,
              selectedDate: selectedDate,
            ),
            const SizedBox(height: 16),
            _DateSelector(
              selectedDate: selectedDate,
              onDateChanged: (date) => setState(() => selectedDate = date),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => _saveWeight(context),
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _saveWeight(BuildContext context) async {
    if (!widget.formKey.currentState!.validate()) return;

    final weight = double.parse(widget.weightController.text);
    final entry = WeightEntry(weight: weight, date: selectedDate);

    final success = await context.read<WeightProvider>().addEntry(entry);

    if (!context.mounted) return;

    final message = success
        ? 'Weight saved successfully'
        : 'Failed to save weight';

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));

    if (success) {
      Navigator.pop(context);
    }
  }
}

class _WeightInputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final GlobalKey<FormState> formKey;
  final DateTime selectedDate;

  const _WeightInputField({
    required this.controller,
    required this.focusNode,
    required this.formKey,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submitForm(context),
      decoration: const InputDecoration(
        labelText: 'Weight (kg)',
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.monitor_weight_outlined),
      ),
      validator: _validateWeight,
    );
  }

  String? _validateWeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your weight';
    }
    if (double.tryParse(value) == null) {
      return 'Please enter a valid number';
    }
    return null;
  }

  void _submitForm(BuildContext context) {
    if (formKey.currentState!.validate()) {
      final weight = double.parse(controller.text);
      final entry = WeightEntry(weight: weight, date: selectedDate);
      context.read<WeightProvider>().addEntry(entry);
      Navigator.pop(context);
    }
  }
}

class _DateSelector extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateChanged;

  const _DateSelector({
    required this.selectedDate,
    required this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.calendar_today),
      title: const Text('Date'),
      subtitle: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
      onTap: () => _selectDate(context),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != selectedDate) {
      onDateChanged(picked);
    }
  }
}

class _CurrentWeightCard extends StatelessWidget {
  final WeightProvider provider;

  const _CurrentWeightCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final currentWeight = provider.currentWeight;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primaryContainer,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Current Weight',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: currentWeight != null
                ? 'Current weight is ${currentWeight.toStringAsFixed(1)} kilograms'
                : 'No current weight data',
            child: Text(
              currentWeight?.toStringAsFixed(1) ?? '-- kg',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
                letterSpacing: -1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightChart extends StatelessWidget {
  final WeightProvider provider;

  const _WeightChart({required this.provider});

  @override
  Widget build(BuildContext context) {
    final spots = provider.graphData;

    if (spots.isEmpty) {
      return _EmptyChartPlaceholder();
    }

    return _ChartContainer(
      child: Stack(
        children: [
          _LineChart(provider: provider, spots: spots),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () => _showChartInfo(context),
              tooltip: 'Chart Information',
            ),
          ),
        ],
      ),
    );
  }

  void _showChartInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chart Information'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Tap any point to see detailed information'),
            Text('• Drag horizontally to explore the chart'),
            Text('• Pinch to zoom in/out'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class _EmptyChartPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.25,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.12),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.show_chart,
              size: 48,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 8),
            Text(
              'Add weight entries to see your progress',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartContainer extends StatelessWidget {
  final Widget child;

  const _ChartContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.38,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LineChart extends StatelessWidget {
  final WeightProvider provider;
  final List<FlSpot> spots;

  const _LineChart({required this.provider, required this.spots});

  @override
  Widget build(BuildContext context) {
    return LineChart(
      LineChartData(
        lineTouchData: _buildTouchData(context),
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        minY: (provider.minWeight ?? 0) - 0.5,
        maxY: (provider.maxWeight ?? 0) + 0.5,
        lineBarsData: [_buildLineBarData(context)],
      ),
    );
  }

  LineTouchData _buildTouchData(BuildContext context) {
    return LineTouchData(
      enabled: true,
      touchCallback: (FlTouchEvent event, LineTouchResponse? response) {
        if (event is FlTapUpEvent && response?.lineBarSpots != null) {
          _showDetailedStats(context, response!.lineBarSpots!.first);
        }
      },
      touchTooltipData: LineTouchTooltipData(
        tooltipBgColor: Theme.of(context).colorScheme.primaryContainer,
        tooltipRoundedRadius: 12,
        tooltipPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        tooltipMargin: 8,
        getTooltipItems: (spots) => _buildTooltipItems(context, spots),
      ),
    );
  }

  List<LineTooltipItem> _buildTooltipItems(
    BuildContext context,
    List<LineBarSpot> spots,
  ) {
    return spots.map((spot) {
      final date = provider.getDateForSpot(spot);
      return LineTooltipItem(
        '${spot.y.toStringAsFixed(1)} kg',
        TextStyle(
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
        children: [
          const TextSpan(text: '\n'),
          TextSpan(
            text: date != null ? DateFormat('MMM d, y').format(date) : '',
            style: TextStyle(
              color: Theme.of(
                context,
              ).colorScheme.onPrimaryContainer.withOpacity(0.8),
              fontSize: 13,
            ),
          ),
        ],
      );
    }).toList();
  }

  LineChartBarData _buildLineBarData(BuildContext context) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: Theme.of(context).colorScheme.primary,
      barWidth: 3,
      curveSmoothness: 0.25,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          return FlDotCirclePainter(
            radius: 6,
            color: Theme.of(context).colorScheme.surface,
            strokeWidth: 3,
            strokeColor: Theme.of(context).colorScheme.primary,
          );
        },
      ),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary.withOpacity(0.22),
            Theme.of(context).colorScheme.primary.withOpacity(0.04),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }

  void _showDetailedStats(BuildContext context, LineBarSpot spot) {
    final date = provider.getDateForSpot(spot);
    if (date == null) return;

    showModalBottomSheet(
      context: context,
      builder: (context) =>
          _DetailedStatsSheet(date: date, spot: spot, provider: provider),
    );
  }
}

class _DetailedStatsSheet extends StatelessWidget {
  final DateTime date;
  final LineBarSpot spot;
  final WeightProvider provider;

  const _DetailedStatsSheet({
    required this.date,
    required this.spot,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            DateFormat('MMMM d, y').format(date),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatItem(
                label: 'Weight',
                value: '${spot.y.toStringAsFixed(1)} kg',
              ),
              _StatItem(
                label: 'Change',
                value: provider.getWeightChange(spot.y),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            label: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  final WeightProvider provider;

  const _StatisticsSection({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              title: 'Weekly Change',
              change: provider.weeklyChange,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _StatCard(
              title: 'Monthly Change',
              change: provider.monthlyChange,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final double? change;

  const _StatCard({required this.title, required this.change});

  @override
  Widget build(BuildContext context) {
    final value = _formatChange(change);
    final icon = _getStatusIcon(change);
    final color = _getStatusColor(context, change);
    final detail = _getDetailText(change);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (change != null) ...[
            Row(
              children: [
                Icon(_getChangeIcon(change!), color: color, size: 18),
                const SizedBox(width: 4),
                Text(
                  detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatChange(double? change) {
    if (change == null) return '-- kg';
    final prefix = change > 0 ? '+' : '';
    return '$prefix${change.toStringAsFixed(1)} kg';
  }

  IconData _getStatusIcon(double? change) {
    if (change == null) return Icons.trending_flat;
    if (change > 0) return Icons.trending_up;
    if (change < 0) return Icons.trending_down;
    return Icons.trending_flat;
  }

  Color _getStatusColor(BuildContext context, double? change) {
    if (change == null) return Theme.of(context).colorScheme.outline;
    if (change > 0) return Theme.of(context).colorScheme.error;
    if (change < 0) return Colors.green;
    return Theme.of(context).colorScheme.outline;
  }

  IconData _getChangeIcon(double change) {
    if (change > 0) return Icons.arrow_upward;
    if (change < 0) return Icons.arrow_downward;
    return Icons.remove;
  }

  String _getDetailText(double? change) {
    if (change == null) return '--';
    if (change > 0) return 'Weight Gained';
    if (change < 0) return 'Weight Lost';
    return 'No Change';
  }
}
