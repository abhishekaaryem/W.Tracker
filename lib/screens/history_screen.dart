import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/weight_provider.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatelessWidget {
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy, HH:mm');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weight History'),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline),
            onPressed: () => _showClearConfirmation(context),
          ),
        ],
      ),
      body: Consumer<WeightProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return Center(child: CircularProgressIndicator());
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: provider.entries.length,
            itemBuilder: (context, index) {
              final entry = provider.entries[index];
              final prevWeight = index < provider.entries.length - 1
                  ? provider.entries[index + 1].weight
                  : null;
              final weightDiff = prevWeight != null
                  ? entry.weight - prevWeight
                  : 0.0;

              return TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: 300),
                tween: Tween(begin: 1.0, end: 0.0),
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(value * 100, 0),
                    child: Opacity(
                      opacity: 1 - value,
                      child: Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        child: Dismissible(
                          key: Key(entry.date.toString()),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.error,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.delete,
                              color: Theme.of(context).colorScheme.onError,
                            ),
                          ),
                          onDismissed: (_) =>
                              context.read<WeightProvider>().deleteEntry(entry),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _dateFormat.format(entry.date),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${entry.weight.toStringAsFixed(1)} kg',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(
                                                context,
                                              ).primaryColor,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (weightDiff != 0) ...[
                                  Container(
                                    constraints: BoxConstraints(minWidth: 80),
                                    child: Text(
                                      '${weightDiff.toStringAsFixed(1)} kg',
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        color: weightDiff < 0
                                            ? Colors.green
                                            : Colors.red,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    weightDiff <= 0
                                        ? Icons.trending_down
                                        : Icons.trending_up,
                                    color: weightDiff <= 0
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showClearConfirmation(BuildContext context) {
    showGeneralDialog(
      context: context,
      pageBuilder: (context, animation, secondaryAnimation) {
        return ScaleTransition(
          scale: animation,
          child: AlertDialog(
            title: Text('Clear All Entries'),
            content: Text('Are you sure you want to delete all entries?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  context.read<WeightProvider>().clearAllEntries();
                  Navigator.pop(context);
                },
                child: Text('Clear All'),
              ),
            ],
          ),
        );
      },
    );
  }
}
