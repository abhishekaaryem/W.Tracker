import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weight_entry.dart';

class WeightService {
  static const String _key = 'weight_entries';

  Future<void> addWeight(WeightEntry entry) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entries = await getWeights();
      entries.add(entry);
      await prefs.setString(
        _key,
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      throw Exception('Failed to save weight entry: $e');
    }
  }

  Future<List<WeightEntry>> getWeights() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_key);
    if (data == null) return [];

    final List<dynamic> jsonList = jsonDecode(data);
    return jsonList.map((json) => WeightEntry.fromJson(json)).toList();
  }

  Future<void> saveEntries(List<WeightEntry> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode(entries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      throw Exception('Failed to save entries: $e');
    }
  }
}
