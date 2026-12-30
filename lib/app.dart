import 'dart:async';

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
import 'ui/core/services/file_picker_service.dart';
import 'ui/core/state/active_lottery_controller.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'ui/features/draws/view_models/draws_view_model.dart';
import 'ui/features/favorites/view_models/favorites_view_model.dart';
import 'ui/features/finance/view_models/finance_view_model.dart';
import 'ui/features/history/view_models/history_check_view_model.dart';
import 'ui/features/settings/view_models/app_update_view_model.dart';
import 'ui/features/settings/view_models/settings_view_model.dart';
import 'ui/features/tickets/view_models/tickets_view_model.dart';

/// Widget raiz do aplicativo Loteria Conferência.
class MegaSenaApp extends StatefulWidget {
  const MegaSenaApp({
    super.key,
    this.database,
    this.apiService,
    this.backupService,
    this.appUpdateService,
    this.filePickerService,
    this.autoCheckUpdatesOnStart = true,
  });

  final AppDatabase? database;
  final LotteryApiService? apiService;
  final BackupService? backupService;
  final AppUpdateService? appUpdateService;
  final FilePickerService? filePickerService;
  final bool autoCheckUpdatesOnStart;

  @override
  State<MegaSenaApp> createState() => _MegaSenaAppState();
}

class _MegaSenaAppState extends State<MegaSenaApp> {
  AppDatabase? _ownedDatabase;
  late final AppDatabase _database;
  LotteryApiService? _ownedApiService;
  late final LotteryApiService _apiService;
  late final BackupService _backupService;
  AppUpdateService? _ownedAppUpdateService;
  late final AppUpdateService _appUpdateService;
  late final FilePickerService _filePickerService;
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

    if (widget.apiService == null) {
      _ownedApiService = LotteryApiService();
      _apiService = _ownedApiService!;
    } else {
      _apiService = widget.apiService!;
    }

    _backupService = widget.backupService ?? const BackupService();
    _filePickerService = widget.filePickerService ?? const FilePickerService();

    if (widget.appUpdateService == null) {
      _ownedAppUpdateService = AppUpdateService();
      _appUpdateService = _ownedAppUpdateService!;
    } else {
      _appUpdateService = widget.appUpdateService!;
    }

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
    _drawRepository.dispose();
    _ownedApiService?.close();
    _ownedAppUpdateService?.close();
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
        Provider<FilePickerService>.value(value: _filePickerService),
        Provider<DrawRepository>.value(value: _drawRepository),
        Provider<TicketRepository>.value(value: _ticketRepository),
        Provider<FavoriteGameRepository>.value(value: _favoriteGameRepository),
        Provider<SettingsRepository>.value(value: _settingsRepository),
        ChangeNotifierProvider<ActiveLotteryController>(
          create: (_) => ActiveLotteryController(
            settingsRepository: _settingsRepository,
          ),
        ),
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
        ChangeNotifierProvider<FinanceViewModel>(
          create: (_) => FinanceViewModel(
            ticketRepository: _ticketRepository,
            drawRepository: _drawRepository,
          ),
        ),
        ChangeNotifierProvider<SettingsViewModel>(
          create: (_) => SettingsViewModel(
            ticketRepository: _ticketRepository,
            favoriteGameRepository: _favoriteGameRepository,
            drawRepository: _drawRepository,
            settingsRepository: _settingsRepository,
            backupService: _backupService,
          ),
        ),
        ChangeNotifierProvider<AppUpdateViewModel>(
          lazy: false,
          create: (_) {
            final viewModel = AppUpdateViewModel(
              appUpdateService: _appUpdateService,
            );
            if (widget.autoCheckUpdatesOnStart) {
              unawaited(viewModel.checkForUpdatesSilently());
            }
            return viewModel;
          },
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
            title: 'Loteria Conferência',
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
