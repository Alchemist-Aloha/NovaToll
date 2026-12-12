import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nova_toll/core/formatting.dart';
import 'package:nova_toll/data/pricing.dart';
import 'package:nova_toll/state/planner_controller.dart';

class SavedTripsPage extends StatelessWidget {
  const SavedTripsPage({
    super.key,
    required this.controller,
    required this.onLoad,
    required this.onPlan,
  });
  final PlannerController controller;
  final void Function(Json) onLoad;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = <Widget>[
      Text(
        'Saved on this device. No account or sync.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 16),
    ];
    if (controller.saved.isEmpty) {
      content.add(
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.tertiaryContainer,
                  foregroundColor: theme.colorScheme.onTertiaryContainer,
                  child: const Icon(Icons.bookmark_border, size: 28),
                ),
                const SizedBox(height: 12),
                Text('No saved trips yet', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'Save a route after checking its toll estimate.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onPlan,
                  child: const Text('Plan a trip'),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      for (final trip in controller.saved) {
        content.add(
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              onTap: () => onLoad(trip),
              shape: const RoundedRectangleBorder(),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondaryContainer,
                foregroundColor: theme.colorScheme.onSecondaryContainer,
                child: const Icon(Icons.route, size: 20),
              ),
              title: Text('${trip['entryLabel']} → ${trip['exitLabel']}'),
              subtitle: Text(
                '${roadNames[trip['road']] ?? trip['road']} · ${trip['dir']}',
              ),
              trailing: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Delete saved trip',
                onPressed: () {
                  final index = controller.saved.indexOf(trip);
                  unawaited(controller.deleteTrip(trip));
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: const Text('Trip deleted'),
                        action: SnackBarAction(
                          label: 'Undo',
                          onPressed: () => controller.restoreTrip(trip, index),
                        ),
                      ),
                    );
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ),
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content,
            ),
          ),
        ),
      ],
    );
  }
}
