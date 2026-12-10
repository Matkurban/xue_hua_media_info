import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';

import '../constants/sample_presets.dart';
import '../widgets/section_card.dart';

/// Page 2 (`/samples`): Clean list of bundled sample media files.
/// Tapping any item navigates to `/samples/:id` (slides open in the right pane
/// on wide screens).
class SamplesPage extends StatelessWidget {
  const SamplesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('内置示例')),
      body: SelectionArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: kSampleMediaItems.map((SampleMediaItem item) {
                  return ListTile(
                    key: ValueKey<String>('sample-${item.id}'),
                    leading: Icon(item.icon),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(item.subtitle),
                    trailing: Chip(
                      label: Text(
                        item.tag,
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onTap: () {
                      final AdaptiveRouter router = AdaptiveRouter.of(context);
                      router.pushNamed(
                        router.namedLocation(
                          'sampleDetail',
                          pathParameters: <String, String>{'id': item.id},
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
