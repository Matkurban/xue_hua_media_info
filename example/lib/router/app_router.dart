import 'package:material_ui/material_ui.dart';
import 'package:xue_hua_adaptive_sliding_layout/xue_hua_adaptive_sliding_layout.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import '../constants/sample_presets.dart';
import '../models/media_detail_target.dart';
import '../pages/media_detail_page.dart';
import '../pages/pick_file_page.dart';
import '../pages/samples_page.dart';

/// Builds the application's single [AdaptiveRouter] with two branches:
/// - `/pick`: pick local files via `xue_hua_file_operations`
/// - `/samples`: inspect bundled sample assets
AdaptiveRouter createAppRouter() {
  return AdaptiveRouter(
    initialLocation: '/pick',
    errorBuilder: (BuildContext context, AdaptiveRouteState state) {
      return Scaffold(
        appBar: AppBar(title: const Text('页面不存在')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('未找到路由: ${state.uri}'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => AdaptiveRouter.of(
                  context,
                ).pushNamedAndRemoveUntil('/pick', (_) => false),
                child: const Text('返回首页'),
              ),
            ],
          ),
        ),
      );
    },
    routes: <AdaptiveRouteBase>[
      AdaptiveShellRoute(
        builder:
            (BuildContext context, AdaptiveShellState shell, Widget child) {
              return _AppShellScaffold(shell: shell, child: child);
            },
        placeholder: (BuildContext context) {
          final ColorScheme colors = Theme.of(context).colorScheme;
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.perm_media_outlined,
                      size: 48,
                      color: colors.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '选择左侧文件查看媒体元数据',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        branches: <AdaptiveBranch>[
          AdaptiveBranch(
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/pick',
                name: 'pick',
                title: (_) => '选择文件',
                builder: (BuildContext context, AdaptiveRouteState state) {
                  return const PickFilePage();
                },
                routes: <AdaptiveRoute>[
                  AdaptiveRoute(
                    path: 'detail',
                    name: 'pickDetail',
                    title: (_) => '媒体详情',
                    builder: (BuildContext context, AdaptiveRouteState state) {
                      final Object? args = state.arguments;
                      if (args is MediaDetailTarget) {
                        return MediaDetailPage(target: args);
                      }
                      return const _EmptyTargetPage(message: '请先在左侧选择一个本地文件');
                    },
                  ),
                ],
              ),
            ],
          ),
          AdaptiveBranch(
            routes: <AdaptiveRoute>[
              AdaptiveRoute(
                path: '/samples',
                name: 'samples',
                title: (_) => '内置示例',
                builder: (BuildContext context, AdaptiveRouteState state) {
                  return const SamplesPage();
                },
                routes: <AdaptiveRoute>[
                  AdaptiveRoute(
                    path: ':id',
                    name: 'sampleDetail',
                    title: (_) => '示例详情',
                    builder: (BuildContext context, AdaptiveRouteState state) {
                      final String? id = state.pathParameters['id'];
                      final SampleMediaItem? item = id == null
                          ? null
                          : findSampleById(id);
                      if (item == null) {
                        return const _EmptyTargetPage(message: '未找到对应的内置示例');
                      }
                      return MediaDetailPage(
                        target: MediaDetailTarget(
                          id: 'sample:${item.id}',
                          title: item.title,
                          subtitle: item.assetPath,
                          source: MediaSource.asset(item.assetPath),
                          assetPreviewPath: item.expectedKind == MediaKind.image
                              ? item.assetPath
                              : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.shell, required this.child});

  final AdaptiveShellState shell;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (shell.isCompact) {
      return Scaffold(
        body: child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (int index) {
            shell.goBranch(index, initialLocation: index == shell.currentIndex);
          },
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.folder_open_outlined),
              selectedIcon: Icon(Icons.folder_open),
              label: '选择文件',
            ),
            NavigationDestination(
              icon: Icon(Icons.collections_outlined),
              selectedIcon: Icon(Icons.collections),
              label: '内置示例',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: <Widget>[
          NavigationRail(
            selectedIndex: shell.currentIndex,
            labelType: NavigationRailLabelType.all,
            onDestinationSelected: (int index) {
              shell.goBranch(
                index,
                initialLocation: index == shell.currentIndex,
              );
            },
            destinations: const <NavigationRailDestination>[
              NavigationRailDestination(
                icon: Icon(Icons.folder_open_outlined),
                selectedIcon: Icon(Icons.folder_open),
                label: Text('选择文件'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.collections_outlined),
                selectedIcon: Icon(Icons.collections),
                label: Text('内置示例'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _EmptyTargetPage extends StatelessWidget {
  const _EmptyTargetPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('媒体详情')),
      body: Center(child: Text(message)),
    );
  }
}
