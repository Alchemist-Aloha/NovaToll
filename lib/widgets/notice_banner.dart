import 'package:material_ui/material_ui.dart';

import 'package:nova_toll/theme/brand.dart';

enum NoticeTone { info, error }

/// Explanatory or error notice. Pairs color with an icon and readable text so
/// status never depends on color alone.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner(
    this.message, {
    super.key,
    this.tone = NoticeTone.info,
    this.onDismiss,
  });
  final String message;
  final NoticeTone tone;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NovaPalette.of(context);
    final error = tone == NoticeTone.error;
    final background = error ? scheme.errorContainer : palette.notice;
    final foreground = error ? scheme.onErrorContainer : palette.onNotice;
    return Semantics(
      container: true,
      liveRegion: error,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(12, 10, onDismiss == null ? 12 : 2, 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(Brand.controlRadius),
        ),
        child: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.info_outline,
              size: 20,
              color: foreground,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: foreground),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                tooltip: 'Dismiss notice',
                onPressed: onDismiss,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                icon: Icon(Icons.close, size: 20, color: foreground),
              ),
          ],
        ),
      ),
    );
  }
}
