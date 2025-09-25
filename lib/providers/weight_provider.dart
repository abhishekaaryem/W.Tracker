import 'package:flutter/foundation.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/weight_entry.dart';
import '../services/weight_service.dart';

class WeightProvider extends ChangeNotifier {
  final WeightService _service = WeightService();
  List<WeightEntry> _entries = [];
  bool _isLoading = false;
  String? _error;

  List<WeightEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;
  String? get error => _error;

  double? get currentWeight =>
      _entries.isNotEmpty ? _entries.first.weight : null;

  List<FlSpot> get graphData {
    if (_entries.isEmpty) return [];
    if (_entries.length == 1) {
      return [FlSpot(0, _entries.first.weight)];
    }

    final sorted = List<WeightEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    // Use indices for x-axis to avoid zero interval
    return List.generate(sorted.length, (index) {
      return FlSpot(index.toDouble(), sorted[index].weight);
    });
  }

  // Add these getters for graph information
  double? get minWeight => _entries.isEmpty
      ? null
      : _entries.map((e) => e.weight).reduce((a, b) => a < b ? a : b);

  double? get maxWeight => _entries.isEmpty
      ? null
      : _entries.map((e) => e.weight).reduce((a, b) => a > b ? a : b);

  List<String> getGraphLabels() {
    if (_entries.isEmpty) return [];
    if (_entries.length == 1)
      return [DateFormat('MMM d').format(_entries.first.date)];

    final sorted = List<WeightEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    // For fewer entries, show all dates
    if (sorted.length <= 3) {
      return sorted.map((e) => DateFormat('MMM d').format(e.date)).toList();
    }

    // Otherwise show first, middle and last date
    return [
      DateFormat('MMM d').format(sorted.first.date),
      DateFormat('MMM d').format(sorted[sorted.length ~/ 2].date),
      DateFormat('MMM d').format(sorted.last.date),
    ];
  }

  double? get weeklyChange {
    if (_entries.length < 2) return null;
    final now = DateTime.now();
    final weekAgo = now.subtract(Duration(days: 7));

    final recentEntries = _entries
        .where((e) => e.date.isAfter(weekAgo))
        .toList();
    if (recentEntries.isEmpty) return null;

    final latestWeight = recentEntries.first.weight;
    final earliestWeight = recentEntries.last.weight;
    return latestWeight - earliestWeight;
  }

  double? get monthlyChange {
    if (_entries.length < 2) return null;
    final now = DateTime.now();
    final monthAgo = DateTime(now.year, now.month - 1, now.day);

    final recentEntries = _entries
        .where((e) => e.date.isAfter(monthAgo))
        .toList();
    if (recentEntries.isEmpty) return null;

    final latestWeight = recentEntries.first.weight;
    final earliestWeight = recentEntries.last.weight;
    return latestWeight - earliestWeight;
  }

  Future<void> loadEntries() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _entries = await _service.getWeights();
      _entries.sort((a, b) => b.date.compareTo(a.date));
    } catch (e) {
      _error = 'Failed to load weight entries';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addEntry(WeightEntry entry) async {
    try {
      await _service.addWeight(entry);
      await loadEntries();
      return true;
    } catch (e) {
      _error = 'Failed to add weight entry';
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteEntry(WeightEntry entry) async {
    try {
      _entries.remove(entry);
      await _service.saveEntries(_entries);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to delete entry';
      notifyListeners();
    }
  }

  Future<void> clearAllEntries() async {
    try {
      _entries.clear();
      await _service.saveEntries(_entries);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to clear entries';
      notifyListeners();
    }
  }

  WeightStatus getWeeklyStatus() {
    if (weeklyChange == null) return WeightStatus.noChange;
    if (weeklyChange! < 0) return WeightStatus.loss;
    if (weeklyChange! > 0) return WeightStatus.gain;
    return WeightStatus.noChange;
  }

  WeightStatus getMonthlyStatus() {
    if (monthlyChange == null) return WeightStatus.noChange;
    if (monthlyChange! < 0) return WeightStatus.loss;
    if (monthlyChange! > 0) return WeightStatus.gain;
    return WeightStatus.noChange;
  }

  DateTime? getDateForSpot(FlSpot spot) {
    if (_entries.isEmpty) return null;
    final sorted = List<WeightEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final index = spot.x.round();
    if (index >= 0 && index < sorted.length) {
      return sorted[index].date;
    }
    return null;
  }

  DateTime? getDateForX(double x) {
    if (_entries.isEmpty) return null;
    final sorted = List<WeightEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final firstDate = sorted.first.date;
    return firstDate.add(Duration(days: x.round()));
  }

  String getWeightChange(double currentWeight) {
    if (_entries.isEmpty || _entries.length == 1) return '--';

    final sorted = List<WeightEntry>.from(_entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final index = sorted.indexWhere((entry) => entry.weight == currentWeight);
    if (index <= 0) return '--';

    final change = currentWeight - sorted[index - 1].weight;
    return '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg';
  }
}

enum WeightStatus { gain, loss, noChange }
