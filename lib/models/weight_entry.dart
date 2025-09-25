class WeightEntry {
  final double weight;
  final DateTime date;

  WeightEntry({required this.weight, required this.date});

  Map<String, dynamic> toJson() => {
    'weight': weight,
    'date': date.toIso8601String(),
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) =>
      WeightEntry(weight: json['weight'], date: DateTime.parse(json['date']));
}
