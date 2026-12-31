import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nova_toll/core/formatting.dart';
import 'package:nova_toll/data/pricing.dart';
import 'package:nova_toll/state/planner_controller.dart';
import 'package:nova_toll/theme/brand.dart';
import 'package:nova_toll/widgets/notice_banner.dart';
import 'package:nova_toll/widgets/route_map.dart';
import 'package:nova_toll/widgets/trip_estimate.dart';

class MapRoutePage extends StatefulWidget {
  const MapRoutePage({
    super.key,
    required this.controller,
    required this.choose,
    required this.onManual,
    required this.onEdit,
  });
  final PlannerController controller;
  final ChooseRoute choose;
  final VoidCallback onManual;
  final VoidCallback onEdit;
  @override
  State<MapRoutePage> createState() => _MapRoutePageState();
}

class _MapRoutePageState extends State<MapRoutePage> {
  final sheet = DraggableScrollableController();
  final sideScroll = ScrollController();
  ScrollController? detailsScroll;
  static const _restingExtent = .40;
  // Not page state: the sheet reports a new extent on every dragged frame.
  final extent = ValueNotifier(_restingExtent);
  bool editingMap = false;
  Json? lastTrip;
  PlannerController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    lastTrip = c.trip;
  }

  @override
  void didUpdateWidget(covariant MapRoutePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(lastTrip, c.trip)) {
      lastTrip = c.trip;
      if (c.trip != null) {
        editingMap = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            if (detailsScroll?.hasClients ?? false) {
              detailsScroll!.jumpTo(0);
            }
            if (sideScroll.hasClients) {
              sideScroll.jumpTo(0);
            }
            // Leaves the whole map, and so both pins, in view above the price.
            expandTo(_restingExtent);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    sheet.dispose();
    extent.dispose();
    sideScroll.dispose();
    super.dispose();
  }

  void expandTo(double size) {
    if (!sheet.isAttached) return;
    final target = size.clamp(.18, .92).toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      sheet.jumpTo(target);
    } else {
      sheet.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void chooseStop(bool entry) {
    setState(() => editingMap = true);
    c.setChoosingEntry(entry || c.mapEntryId == null);
    FocusManager.instance.primaryFocus?.unfocus();
    expandTo(.30);
  }

  Widget buildMap({
    ValueNotifier<double>? overlayExtent,
    double fitBottomPadding = 0,
  }) => RouteMap(
    key: const ValueKey('planning-map'),
    ramps: c.mapRecords,
    onChoose: (records) => c.selectMap(records, widget.choose),
    entry: switch (c.mapEntryId) {
      final id? => c.service.mapEntry(id),
      null => null,
    },
    exit: switch (c.mapExitId) {
      final id? => c.service.mapExit(id),
      null => null,
    },
    reachableIds: c.mapBusy
        ? const <String>{}
        : c.choosingEntry
        ? null
        : c.mapRoutes
              .expand(
                (r) => (r['exits'] as List<dynamic>).cast<Json>().map(
                  (e) => e['id'] as String,
                ),
              )
              .toSet(),
    overlayExtent: overlayExtent,
    fitBottomPadding: fitBottomPadding,
    location: c.location,
    locating: c.locating,
    onLocate: c.toggleLocation,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final sideBySide =
          bounds.maxWidth >= 800 ||
          (bounds.maxWidth >= 640 && bounds.maxHeight < 460);
      final colors = Theme.of(context).colorScheme;
      if (sideBySide) {
        return Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 0, 12),
                child: buildMap(),
              ),
            ),
            SizedBox(
              width: 360,
              child: Material(
                color: colors.surface,
                child: ListView(
                  controller: sideScroll,
                  padding: const EdgeInsets.all(20),
                  children: details(draggable: false),
                ),
              ),
            ),
          ],
        );
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          // The map is fitted once above the resting sheet height; pulling
          // the sheet up covers the map rather than rescaling it.
          buildMap(
            overlayExtent: extent,
            fitBottomPadding: bounds.maxHeight * _restingExtent,
          ),
          NotificationListener<DraggableScrollableNotification>(
            onNotification: (notification) {
              extent.value = notification.extent;
              return false;
            },
            child: DraggableScrollableSheet(
              key: const ValueKey('trip-sheet'),
              controller: sheet,
              initialChildSize: _restingExtent,
              minChildSize: .18,
              maxChildSize: .92,
              snap: true,
              snapSizes: const [.18, .40, .72, .92],
              shouldCloseOnMinExtent: false,
              builder: (context, scroll) {
                detailsScroll = scroll;
                return Material(
                  color: colors.surfaceContainerLow,
                  elevation: 6,
                  shadowColor: colors.shadow.withValues(alpha: .35),
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: ListView(
                    controller: scroll,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      0,
                      20,
                      math.max(20, MediaQuery.viewPaddingOf(context).bottom),
                    ),
                    children: details(draggable: true),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );

  List<Widget> details({required bool draggable}) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasEstimate = c.trip != null && !editingMap;
    return [
      if (draggable)
        Semantics(
          label: 'Drag to expand trip details',
          child: Center(
            child: Container(
              width: 32,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: colors.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: hasEstimate
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.pricingBusy ? 'Checking toll…' : 'Trip estimate',
                        style: text.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (c.pricingBusy)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: LinearProgressIndicator(),
                        )
                      else if (c.quote?['price'] is num)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              money(c.quote!['price']),
                              key: const ValueKey('estimate-amount'),
                              style: amountStyle(context, 48),
                            ),
                          ),
                        )
                      else
                        // Price Truth Rule: an incomplete or unavailable total
                        // reads differently from a full amount.
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            c.quote?['knownPrice'] is num
                                ? 'Incomplete total'
                                : 'Total unavailable',
                            style: amountStyle(
                              context,
                              28,
                            ).copyWith(color: colors.onSurfaceVariant),
                          ),
                        ),
                    ],
                  )
                : Text(
                    c.mapBusy
                        ? 'Finding your route…'
                        : c.choosingEntry
                        ? 'Choose your entry'
                        : 'Choose your exit',
                    style: text.titleLarge,
                  ),
          ),
          if (c.mapEntryId != null)
            IconButton(
              tooltip: 'Clear trip',
              onPressed: () {
                setState(() => editingMap = false);
                c.clearTrip();
                expandTo(.40);
              },
              icon: const Icon(Icons.close),
            ),
          if (draggable)
            ValueListenableBuilder(
              valueListenable: extent,
              builder: (_, value, _) {
                final raised = value > .55;
                return IconButton(
                  tooltip: raised
                      ? 'Collapse trip details'
                      : 'Expand trip details',
                  onPressed: () => expandTo(raised ? .18 : .72),
                  icon: Icon(
                    raised
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_up,
                  ),
                );
              },
            ),
        ],
      ),
      if (!hasEstimate) ...[
        const SizedBox(height: 8),
        Text(
          c.choosingEntry
              ? 'Tap a ramp to start your trip.'
              : 'Tap a reachable exit on the map.',
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
      if (c.mapBusy)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator(),
        ),
      if (c.notice.isNotEmpty && !c.mapBusy)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: NoticeBanner(
            c.notice,
            tone: NoticeTone.error,
            onDismiss: c.dismissNotice,
          ),
        ),
      const SizedBox(height: 16),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            stop('A', 'Entry', c.mapOriginLabel, true),
            const Divider(height: 1, indent: 64),
            stop('B', 'Exit', c.trip?['exitLabel'] as String?, false),
          ],
        ),
      ),
      if (hasEstimate) ...[
        const SizedBox(height: 10),
        Text(
          '${roadNames[c.trip!['road']]} · ${c.trip!['dir']}',
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        TripEstimate(controller: c, onEdit: widget.onEdit),
      ] else ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: widget.onManual,
          icon: const Icon(Icons.edit_road_outlined),
          label: const Text('Choose route by road'),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.touch_app_outlined,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Drag with one finger. Pinch with two to zoom. Ramp positions are approximate.',
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
    ];
  }

  Widget stop(String letter, String label, String? value, bool entry) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final palette = NovaPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 10, 4),
      shape: const RoundedRectangleBorder(),
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: entry ? palette.entry : palette.exit,
        foregroundColor: entry ? palette.onEntry : palette.onExit,
        child: Text(
          letter,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        label,
        style: text.labelMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
      subtitle: Text(
        value ?? (entry ? 'Choose a starting ramp' : 'Choose your destination'),
        style: text.bodyLarge?.copyWith(
          color: value == null ? colors.onSurfaceVariant : colors.onSurface,
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
      onTap: () => chooseStop(entry),
    );
  }
}
