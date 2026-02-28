import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'features/search/search_page.dart';
import 'features/detail/detail_page.dart';
import 'features/browse/browse_page.dart';
import 'features/favorites/favorites_page.dart';
import 'shared/theme.dart';

class AlaApp extends StatelessWidget {
  const AlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '阿拉寧波話',
      theme: appTheme,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}

final _router = GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) => _ScaffoldWithNav(child: child),
      routes: [
        GoRoute(path: '/',          builder: (_, __) => const SearchPage()),
        GoRoute(path: '/browse',    builder: (_, __) => const BrowsePage()),
        GoRoute(path: '/favorites', builder: (_, __) => const FavoritesPage()),
      ],
    ),
    GoRoute(
      path: '/entry/:id',
      builder: (context, state) => EntryDetailPage(
        entryId: int.parse(state.pathParameters['id']!),
      ),
    ),
  ],
);

class _ScaffoldWithNav extends StatelessWidget {
  const _ScaffoldWithNav({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = switch (location) {
      '/'          => 0,
      '/browse'    => 1,
      '/favorites' => 2,
      _            => 0,
    };

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) {
          switch (i) {
            case 0: context.go('/');
            case 1: context.go('/browse');
            case 2: context.go('/favorites');
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search),      label: '搜尋'),
          NavigationDestination(icon: Icon(Icons.menu_book),   label: '瀏覽'),
          NavigationDestination(icon: Icon(Icons.bookmark),    label: '收藏'),
        ],
      ),
    );
  }
}
