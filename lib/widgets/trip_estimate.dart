import 'package:material_ui/material_ui.dart';
import 'package:nova_toll/core/formatting.dart';
import 'package:nova_toll/state/planner_controller.dart';
import 'package:nova_toll/theme/brand.dart';
import 'package:nova_toll/widgets/notice_banner.dart';
import 'package:url_launcher/url_launcher.dart';

class TripEstimate extends StatelessWidget {
  const TripEstimate({
    super.key,
    required this.controller,
    required this.onEdit,
  });
  final PlannerController controller;
  final VoidCallback onEdit;

  List<Map<String, String>> _officialSources(
    Map<String, dynamic>? trip,
    Map<String, dynamic>? quote,
    List<String> routeRoads,
  ) {
    final roads = <String>{
      '${trip?['road'] ?? ''}',
      ...routeRoads,
      for (final road in (quote?['roads'] as List<dynamic>? ?? const []))
        '$road',
    };
    return [
      if (roads.any({'495', '95', '395'}.contains))
        {
          'label': 'I-495 / I-95 / I-395 Express Lanes',
          'url': 'https://www.expresslanes.com/map-your-trip',
        },
      if (roads.contains('66'))
        {
          'label': 'I-66 inside Beltway · VDOT',
          'url': 'https://vai66tolls.com',
        },
      if (roads.contains('66outside'))
        {
          'label': 'I-66 outside Beltway · Ride66Express',
          'url': 'https://ride66express.com/pricing/plan-your-trip/',
        },
    ];
  }

  Future<void> _open(BuildContext context, String url) async {
    try {
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('No browser');
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the official toll website.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final q = c.quote;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final officialSources = _officialSources(
      c.trip,
      q,
      c.trip == null ? const [] : c.service.routeRoads(c.trip!),
    );
    final legs = (q?['legs'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final notes = <Widget>[
      if (q?['error'] case final String error)
        NoticeBanner(error, tone: NoticeTone.error),
      if (q?['knownPrice'] is num)
        NoticeBanner(
          'Known subtotal: ${money(q!['knownPrice'])}. The full trip toll is incomplete.',
        ),
      if (q?['warning'] case final String warning when warning.isNotEmpty)
        NoticeBanner(warning),
      if (q?['note'] case final String value when value.isNotEmpty)
        NoticeBanner(value),
    ];
    Widget meta(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: muted)),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Standard vehicle · Paid E-ZPass trip',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        for (final note in notes) ...[const SizedBox(height: 10), note],
        if (legs.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Route components',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final (i, leg) in legs.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text('${leg['road'] ?? 'Road segment'}'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Text(
                              leg['price'] is num
                                  ? money(leg['price'])
                                  : '${leg['error'] ?? 'Unavailable'}',
                              textAlign: TextAlign.end,
                              style: leg['price'] is num
                                  ? const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: Brand.tabular,
                                    )
                                  : TextStyle(color: scheme.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (q?['fetchedAt'] is String)
          meta(
            Icons.schedule,
            'Fetched ${easternTime('${q!['fetchedAt']}')}. Fetch time does not prove a new rate.',
          ),
        if (q?['source'] is String)
          meta(Icons.verified_outlined, 'Source: ${q!['source']}'),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: c.tripSaved ? null : c.saveTrip,
          icon: Icon(
            c.tripSaved ? Icons.bookmark_added : Icons.bookmark_border,
          ),
          label: Text(c.tripSaved ? 'Trip saved' : 'Save this trip'),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            final refresh = OutlinedButton.icon(
              onPressed: c.pricingBusy ? null : c.refresh,
              icon: const Icon(Icons.refresh),
              label: Text(c.pricingBusy ? 'Checking…' : 'Refresh price'),
            );
            final edit = OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit route'),
            );
            // Side by side only when both labels fit at the current text size.
            if (box.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                330) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [refresh, const SizedBox(height: 10), edit],
              );
            }
            return Row(
              children: [
                Expanded(child: refresh),
                const SizedBox(width: 10),
                Expanded(child: edit),
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Refresh every 60 seconds'),
          subtitle: const Text('While viewing this estimate'),
          value: c.autoRefresh,
          onChanged: c.setAutoRefresh,
        ),
        if (officialSources.isNotEmpty) ...[
          const Divider(height: 24),
          Text(
            'Official toll check websites',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          for (final source in officialSources)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(Icons.open_in_new, color: scheme.tertiary),
              title: Text(
                source['label']!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.tertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => _open(context, source['url']!),
            ),
        ],
      ],
    );
  }
}
