import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/database/app_database.dart';
import 'data/repositories/draw_repository.dart';
import 'data/repositories/favorite_game_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/ticket_repository.dart';
import 'data/services/app_update_service.dart';
import 'data/services/backup_service.dart';
import 'data/services/lottery_api_service.dart';
import 'ui/core/navigation/app_router.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'ui/features/draws/view_models/draws_view_model.dart';
import 'ui/features/favorites/view_models/favorites_view_model.dart';
import 'ui/features/finance/view_models/finance_settings_view_model.dart';
import 'ui/features/history/view_models/history_check_view_model.dart';
import 'ui/features/tickets/view_models/tickets_view_model.dart';

/// Widget raiz do aplicativo Mega-Sena Conferência.
class MegaSenaApp extends StatefulWidget {
  const MegaSenaApp({
    super.key,
    this.database,
    this.apiService,
    this.backupService,
    this.appUpdateService,
  });

  final AppDatabase? database;
  final LotteryApiService? apiService;
  final BackupService? backupService;
  final AppUpdateService? appUpdateService;

  @override
  State<MegaSenaApp> createState() => _MegaSenaAppState();
}

class _MegaSenaAppState extends State<MegaSenaApp> {
  AppDatabase? _ownedDatabase;
  late final AppDatabase _database;
  late final LotteryApiService _apiService;
  late final BackupService _backupService;
  late final AppUpdateService _appUpdateService;
  late final DrawRepository _drawRepository;
  late final TicketRepository _ticketRepository;
  late final FavoriteGameRepository _favoriteGameRepository;
  late final SettingsRepository _settingsRepository;
  late final Stream<String> _themeModeStream;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    if (widget.database == null) {
      _ownedDatabase = AppDatabase();
      _database = _ownedDatabase!;
    } else {
      _database = widget.database!;
    }

    _apiService = widget.apiService ?? LotteryApiService();
    _backupService = widget.backupService ?? const BackupService();
    _appUpdateService = widget.appUpdateService ?? AppUpdateService();

    _drawRepository = DrawRepository(
      db: _database,
      apiService: _apiService,
    );
    _ticketRepository = TicketRepository(_database);
    _favoriteGameRepository = FavoriteGameRepository(_database);
    _settingsRepository = SettingsRepository(_database);

    _themeModeStream = _settingsRepository.watchThemeMode();
    _router = createAppRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    _ownedDatabase?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: _database),
        Provider<LotteryApiService>.value(value: _apiService),
        Provider<BackupService>.value(value: _backupService),
        Provider<AppUpdateService>.value(value: _appUpdateService),
        Provider<DrawRepository>.value(value: _drawRepository),
        Provider<TicketRepository>.value(value: _ticketRepository),
        Provider<FavoriteGameRepository>.value(value: _favoriteGameRepository),
        Provider<SettingsRepository>.value(value: _settingsRepository),
        ChangeNotifierProvider<DashboardViewModel>(
          create: (_) => DashboardViewModel(
            drawRepository: _drawRepository,
            ticketRepository: _ticketRepository,
            favoriteGameRepository: _favoriteGameRepository,
          ),
        ),
        ChangeNotifierProvider<TicketsViewModel>(
          create: (_) => TicketsViewModel(
            ticketRepository: _ticketRepository,
            drawRepository: _drawRepository,
            settingsRepository: _settingsRepository,
          ),
        ),
        ChangeNotifierProvider<FavoritesViewModel>(
          create: (_) => FavoritesViewModel(
            favoriteRepository: _favoriteGameRepository,
            ticketRepository: _ticketRepository,
            drawRepository: _drawRepository,
            settingsRepository: _settingsRepository,
          ),
        ),
        ChangeNotifierProvider<DrawsViewModel>(
          create: (_) => DrawsViewModel(
            drawRepository: _drawRepository,
          ),
        ),
        ChangeNotifierProvider<HistoryCheckViewModel>(
          create: (_) => HistoryCheckViewModel(
            drawRepository: _drawRepository,
            favoriteGameRepository: _favoriteGameRepository,
          ),
        ),
        ChangeNotifierProvider<FinanceSettingsViewModel>(
          create: (_) => FinanceSettingsViewModel(
            ticketRepository: _ticketRepository,
            drawRepository: _drawRepository,
            favoriteGameRepository: _favoriteGameRepository,
            settingsRepository: _settingsRepository,
            backupService: _backupService,
            appUpdateService: _appUpdateService,
          ),
        ),
      ],
      child: StreamBuilder<String>(
        stream: _themeModeStream,
        initialData: SettingsRepository.defaultThemeMode,
        builder: (context, snapshot) {
          final themeMode = AppTheme.parseThemeMode(
            snapshot.data ?? SettingsRepository.defaultThemeMode,
          );
          return MaterialApp.router(
            title: 'Mega-Sena Conferência',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
