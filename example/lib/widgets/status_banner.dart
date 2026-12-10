import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../constants/sample_presets.dart';
import '../controllers/media_info_workbench_controller.dart';

/// Top status banner showing the latest inspection event, active delivery mode,
/// and timing/inspection counters with fine-grained [SignalBuilder] scopes.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.controller});

  final MediaInfoWorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: colors.surfaceContainerHighest,
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: SignalBuilder(
              builder: (BuildContext context) => Text(
                controller.statusLog.value,
                key: const ValueKey<String>('status-banner-text'),
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SignalBuilder(
            builder: (BuildContext context) {
              final SourceDeliveryMode mode = controller.sourceMode.value;
              final int? elapsed = controller.lastElapsedMs.value;
              final int count = controller.totalInspections.value;
              final String summary =
                  '${mode.label} • ${elapsed != null ? "${elapsed}ms" : "--"} • $count runs';
              return Chip(
                label: Text(summary),
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        ],
      ),
    );
  }
}
