import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/dashboard/view_models/dashboard_view_model.dart';
import '../../features/dashboard/views/dashboard_view.dart';
import '../../features/draws/view_models/draws_view_model.dart';
import '../../features/draws/views/draws_view.dart';
import '../../features/favorites/view_models/favorites_view_model.dart';
import '../../features/favorites/views/favorites_view.dart';
import '../../features/finance/view_models/finance_view_model.dart';
import '../../features/finance/views/finance_settings_view.dart';
import '../../features/history/view_models/history_check_view_model.dart';
import '../../features/history/views/history_check_view.dart';
import '../../features/settings/view_models/app_update_view_model.dart';
import '../../features/settings/view_models/settings_view_model.dart';
import '../../features/tickets/view_models/tickets_view_model.dart';
import '../../features/tickets/views/tickets_view.dart';

/// Destinos de navegação principal do aplicativo.
class _AppDestination {
  const _AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const List<_AppDestination> _appDestinations = [
  _AppDestination(
    label: 'Início',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  _AppDestination(
    label: 'Bilhetes',
    icon: Icons.confirmation_number_outlined,
    selectedIcon: Icons.confirmation_number,
  ),
  _AppDestination(
    label: 'Favoritos',
    icon: Icons.star_outline,
    selectedIcon: Icons.star,
  ),
  _AppDestination(
    label: 'Sorteios',
    icon: Icons.casino_outlined,
    selectedIcon: Icons.casino,
  ),
  _AppDestination(
    label: 'Histórico',
    icon: Icons.history_outlined,
    selectedIcon: Icons.history,
  ),
  _AppDestination(
    label: 'Financeiro',
    icon: Icons.account_balance_wallet_outlined,
    selectedIcon: Icons.account_balance_wallet,
  ),
];

/// Cria a configuração de rotas do aplicativo usando [StatefulShellRoute.indexedStack].
GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => DashboardView(
                  viewModel: context.read<DashboardViewModel>(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bilhetes',
                builder: (context, state) => TicketsView(
                  viewModel: context.read<TicketsViewModel>(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favoritos',
                builder: (context, state) => FavoritesView(
                  viewModel: context.read<FavoritesViewModel>(),
                  onTestInHistory: (numbers) {
                    context.go('/historico', extra: numbers);
                  },
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sorteios',
                builder: (context, state) => DrawsView(
                  viewModel: context.read<DrawsViewModel>(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/historico',
                builder: (context, state) {
                  final extra = state.extra;
                  return HistoryCheckView(
                    viewModel: context.read<HistoryCheckViewModel>(),
                    initialNumbers: extra is List<int> ? extra : null,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/financeiro',
                builder: (context, state) => FinanceSettingsView(
                  financeViewModel: context.read<FinanceViewModel>(),
                  settingsViewModel: context.read<SettingsViewModel>(),
                  appUpdateViewModel: context.read<AppUpdateViewModel>(),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Seção de destinos agrupados no menu lateral ([NavigationDrawer]).
class _AppDestinationSection {
  const _AppDestinationSection({
    required this.title,
    required this.indices,
  });

  final String title;
  final List<int> indices;
}

const List<_AppDestinationSection> _drawerSections = [
  _AppDestinationSection(
    title: 'Principal',
    indices: [0, 1, 2],
  ),
  _AppDestinationSection(
    title: 'Resultados & Análise',
    indices: [3, 4],
  ),
  _AppDestinationSection(
    title: 'Gestão',
    indices: [5],
  ),
];

/// Shell responsivo com navegação híbrida:
/// - Mobile (`< 768px`): [NavigationBar] com 4 abas + [NavigationDrawer] ("Mais").
/// - Desktop (`>= 768px`): [NavigationDrawer] lateral recolhível (`>= 1100px` expandido
///   por padrão) e [NavigationRail] recolhido (`768px..1099px` por padrão).
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
  });

  static const double desktopBreakpoint = 768;
  static const double expandedDesktopBreakpoint = 1100;

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool? _desktopExpandedOverride;

  void _goToBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  int _mobileBarSelectedIndex(int branchIndex) {
    return switch (branchIndex) {
      0 => 0,
      1 => 1,
      3 => 2,
      _ => 3,
    };
  }

  void _onMobileBarSelected(int barIndex) {
    switch (barIndex) {
      case 0:
        _goToBranch(0);
      case 1:
        _goToBranch(1);
      case 2:
        _goToBranch(3);
      case 3:
        _scaffoldKey.currentState?.openDrawer();
    }
  }

  List<Widget> _buildDrawerChildren(
    BuildContext context, {
    required Widget header,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return [
      header,
      for (var s = 0; s < _drawerSections.length; s++) ...[
        if (s > 0)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 28, vertical: 8),
            child: Divider(),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 16, 8),
          child: Text(
            _drawerSections[s].title,
            style: textTheme.titleSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        for (final index in _drawerSections[s].indices)
          NavigationDrawerDestination(
            icon: Icon(_appDestinations[index].icon),
            selectedIcon: Icon(_appDestinations[index].selectedIcon),
            label: Text(_appDestinations[index].label),
          ),
      ],
      const SizedBox(height: 12),
    ];
  }

  Widget _buildMobileShell(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      key: _scaffoldKey,
      drawer: NavigationDrawer(
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: (index) {
          _goToBranch(index);
          Navigator.of(context).pop();
        },
        children: _buildDrawerChildren(
          context,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 16, 8),
            child: Text(
              'Mega-Sena Conferência',
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(child: widget.navigationShell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _mobileBarSelectedIndex(
          widget.navigationShell.currentIndex,
        ),
        onDestinationSelected: _onMobileBarSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Bilhetes',
          ),
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino),
            label: 'Sorteios',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            selectedIcon: Icon(Icons.menu_open),
            label: 'Mais',
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedSidebar(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 260,
      child: NavigationDrawer(
        elevation: 0,
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: _goToBranch,
        children: _buildDrawerChildren(
          context,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Mega-Sena',
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.menu_open),
                  tooltip: 'Recolher menu',
                  onPressed: () {
                    setState(() {
                      _desktopExpandedOverride = false;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedRail() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: NavigationRail(
                selectedIndex: widget.navigationShell.currentIndex,
                onDestinationSelected: _goToBranch,
                labelType: NavigationRailLabelType.all,
                leading: IconButton(
                  icon: const Icon(Icons.menu),
                  tooltip: 'Expandir menu',
                  onPressed: () {
                    setState(() {
                      _desktopExpandedOverride = true;
                    });
                  },
                ),
                destinations: [
                  for (final destination in _appDestinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.selectedIcon),
                      label: Text(destination.label),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppShell.desktopBreakpoint) {
          return _buildMobileShell(context);
        }

        final isExpanded = _desktopExpandedOverride ??
            (constraints.maxWidth >= AppShell.expandedDesktopBreakpoint);

        return Scaffold(
          body: Row(
            children: [
              if (isExpanded)
                _buildExpandedSidebar(context)
              else
                _buildCollapsedRail(),
              const VerticalDivider(width: 1),
              Expanded(
                child: SafeArea(child: widget.navigationShell),
              ),
            ],
          ),
        );
      },
    );
  }
}
