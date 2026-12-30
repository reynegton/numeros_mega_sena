import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/lottery_game_type.dart';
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
import '../../features/settings/views/settings_view.dart';
import '../../features/tickets/view_models/tickets_view_model.dart';
import '../../features/tickets/views/tickets_view.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_banner.dart';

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
  _AppDestination(
    label: 'Configurações',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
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
                  onTestInHistory: (numbers, gameType) {
                    context.go(
                      '/historico',
                      extra: (numbers: numbers, gameType: gameType),
                    );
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
                  final List<int>? initialNumbers;
                  final LotteryGameType? initialGameType;
                  if (extra
                      is ({List<int> numbers, LotteryGameType gameType})) {
                    initialNumbers = extra.numbers;
                    initialGameType = extra.gameType;
                  } else if (extra is List<int>) {
                    initialNumbers = extra;
                    initialGameType = null;
                  } else {
                    initialNumbers = null;
                    initialGameType = null;
                  }
                  return HistoryCheckView(
                    viewModel: context.read<HistoryCheckViewModel>(),
                    initialNumbers: initialNumbers,
                    initialGameType: initialGameType,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/financeiro',
                builder: (context, state) => FinanceView(
                  financeViewModel: context.read<FinanceViewModel>(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/configuracoes',
                builder: (context, state) => SettingsView(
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
    title: 'PRINCIPAL',
    indices: [0, 1, 2],
  ),
  _AppDestinationSection(
    title: 'RESULTADOS & ANÁLISE',
    indices: [3, 4],
  ),
  _AppDestinationSection(
    title: 'GESTÃO',
    indices: [5, 6],
  ),
];

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    Widget dot() {
      return Container(
        width: 4,
        height: 4,
        decoration: BoxDecoration(
          color: colorScheme.onPrimary,
          shape: BoxShape.circle,
        ),
      );
    }

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: colors.positive,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  dot(),
                  const SizedBox(width: 3),
                  dot(),
                  const SizedBox(width: 3),
                  dot(),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  dot(),
                  const SizedBox(width: 3),
                  dot(),
                  const SizedBox(width: 3),
                  dot(),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Loteria',
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                  height: 1.15,
                ),
              ),
              Text(
                'Conferência',
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.xs),
          trailing!,
        ],
      ],
    );
  }
}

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

  Widget _buildShellContent(BuildContext context) {
    final appUpdateViewModel = Provider.of<AppUpdateViewModel?>(
      context,
      listen: false,
    );
    if (appUpdateViewModel == null) return widget.navigationShell;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: appUpdateViewModel,
          builder: (context, _) {
            if (widget.navigationShell.currentIndex == 6 ||
                !appUpdateViewModel.shouldShowUpdateBanner) {
              return const SizedBox.shrink();
            }

            final version =
                appUpdateViewModel.updateCheckResult?.latestRelease?.version;

            return Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: AppBanner(
                tone: AppBannerTone.info,
                icon: Icons.system_update_outlined,
                message: version != null && version.isNotEmpty
                    ? 'Nova versão v$version disponível.'
                    : 'Nova atualização disponível.',
                onDismiss: appUpdateViewModel.dismissUpdateBanner,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _goToBranch(6),
                    child: const Text('Ir para Configurações'),
                  ),
                ),
              ),
            );
          },
        ),
        Expanded(child: widget.navigationShell),
      ],
    );
  }

  List<Widget> _buildDrawerChildren(
    BuildContext context, {
    required Widget header,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return [
      header,
      for (var s = 0; s < _drawerSections.length; s++) ...[
        if (s > 0)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: AppSpacing.sm,
            ),
            child: Divider(
              height: 1,
              thickness: 1,
              color: colors.border,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            28,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Text(
            _drawerSections[s].title,
            style: textTheme.labelSmall?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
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
      const SizedBox(height: AppSpacing.md),
    ];
  }

  Widget _buildMobileShell(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: colors.canvas,
      drawer: NavigationDrawer(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: (index) {
          _goToBranch(index);
          Navigator.of(context).pop();
        },
        children: _buildDrawerChildren(
          context,
          header: const Padding(
            padding: EdgeInsets.fromLTRB(
              28,
              AppSpacing.xxl,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: _BrandHeader(),
          ),
        ),
      ),
      body: SafeArea(child: _buildShellContent(context)),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(
            top: BorderSide(color: colors.border),
          ),
        ),
        child: NavigationBar(
          backgroundColor: colors.card,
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
      ),
    );
  }

  Widget _buildExpandedSidebar(BuildContext context) {
    final colors = AppColors.of(context);

    return SizedBox(
      width: 260,
      child: NavigationDrawer(
        elevation: 0,
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        selectedIndex: widget.navigationShell.currentIndex,
        onDestinationSelected: _goToBranch,
        children: _buildDrawerChildren(
          context,
          header: Padding(
            padding: const EdgeInsets.fromLTRB(
              28,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: _BrandHeader(
              trailing: IconButton(
                icon: const Icon(Icons.menu_open),
                tooltip: 'Recolher menu',
                onPressed: () {
                  setState(() {
                    _desktopExpandedOverride = false;
                  });
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedRail(BuildContext context) {
    final colors = AppColors.of(context);

    return ColoredBox(
      color: colors.card,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: NavigationRail(
                  backgroundColor: colors.card,
                  selectedIndex: widget.navigationShell.currentIndex,
                  onDestinationSelected: _goToBranch,
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.menu),
                      tooltip: 'Expandir menu',
                      onPressed: () {
                        setState(() {
                          _desktopExpandedOverride = true;
                        });
                      },
                    ),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppShell.desktopBreakpoint) {
          return _buildMobileShell(context);
        }

        final isExpanded = _desktopExpandedOverride ??
            (constraints.maxWidth >= AppShell.expandedDesktopBreakpoint);

        return Scaffold(
          backgroundColor: colors.canvas,
          body: Row(
            children: [
              if (isExpanded)
                _buildExpandedSidebar(context)
              else
                _buildCollapsedRail(context),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colors.border,
              ),
              Expanded(
                child: ColoredBox(
                  color: colors.canvas,
                  child: SafeArea(child: _buildShellContent(context)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
