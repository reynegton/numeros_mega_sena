import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/services/app_update_service.dart';

/// ViewModel responsável pela verificação, download e instalação de atualizações do aplicativo.
class AppUpdateViewModel extends ChangeNotifier {
  AppUpdateViewModel({AppUpdateService? appUpdateService})
    : _ownsAppUpdateService = appUpdateService == null,
      _appUpdateService = appUpdateService ?? AppUpdateService() {
    unawaited(_loadCurrentAppVersion());
  }

  final bool _ownsAppUpdateService;
  final AppUpdateService _appUpdateService;

  bool _disposed = false;
  String _currentAppVersion = '1.0.0';
  bool _isCheckingUpdate = false;
  bool _hasAutoChecked = false;
  bool _isUpdateBannerDismissed = false;
  bool _isDownloadingUpdate = false;
  double? _updateDownloadProgress;
  int _downloadedBytes = 0;
  int? _totalDownloadBytes;
  UpdateCheckResult? _updateCheckResult;
  bool _needsInstallPermission = false;
  String? _downloadedApkPath;
  String? _updateMessage;
  String? _updateError;
  List<ReleaseUpdateInfo> _recentReleases = const [];
  bool _isLoadingRecentReleases = false;
  bool _hasLoadedRecentReleases = false;

  String get currentAppVersion => _currentAppVersion;
  bool get isAndroidUpdaterSupported =>
      _appUpdateService.isAndroidInstallerSupported;
  bool get isCheckingUpdate => _isCheckingUpdate;
  bool get hasAutoChecked => _hasAutoChecked;
  bool get isUpdateBannerDismissed => _isUpdateBannerDismissed;
  bool get shouldShowUpdateBanner =>
      isAndroidUpdaterSupported &&
      !_isUpdateBannerDismissed &&
      (_updateCheckResult?.hasUpdate ?? false);
  bool get isDownloadingUpdate => _isDownloadingUpdate;
  double? get updateDownloadProgress => _updateDownloadProgress;
  int get downloadedBytes => _downloadedBytes;
  int? get totalDownloadBytes => _totalDownloadBytes;
  UpdateCheckResult? get updateCheckResult => _updateCheckResult;
  bool get needsInstallPermission => _needsInstallPermission;
  String? get downloadedApkPath => _downloadedApkPath;
  String? get updateMessage => _updateMessage;
  String? get updateError => _updateError;
  List<ReleaseUpdateInfo> get recentReleases => _recentReleases;
  bool get isLoadingRecentReleases => _isLoadingRecentReleases;

  Future<void> _loadCurrentAppVersion() async {
    try {
      final info = await _appUpdateService.getCurrentVersion();
      if (info.versionName.trim().isNotEmpty) {
        _currentAppVersion = info.versionName.trim();
        _safeNotify();
      }
    } catch (_) {
      // Mantém versão padrão '1.0.0' em caso de falha.
    }
  }

  Future<void> checkForUpdates() async {
    if (_isCheckingUpdate || _isDownloadingUpdate) return;
    _isCheckingUpdate = true;
    _updateError = null;
    _updateMessage = null;
    _needsInstallPermission = false;
    _safeNotify();

    try {
      final result = await _appUpdateService.checkForUpdate();
      _currentAppVersion = result.currentVersion;
      _updateCheckResult = result;

      if (!result.hasUpdate) {
        _updateMessage = result.latestRelease == null
            ? 'Nenhuma atualização publicada no momento.'
            : 'Seu aplicativo já está na versão mais recente (v${result.currentVersion}).';
      }
      unawaited(loadRecentReleases(force: true));
    } on AppUpdateException catch (error) {
      _updateError = error.message;
    } catch (error) {
      _updateError = 'Erro ao verificar atualizações: $error';
    } finally {
      _isCheckingUpdate = false;
      _safeNotify();
    }
  }

  Future<void> checkForUpdatesSilently() async {
    if (!isAndroidUpdaterSupported || _hasAutoChecked) return;
    if (_isCheckingUpdate || _isDownloadingUpdate) {
      _hasAutoChecked = true;
      return;
    }

    _hasAutoChecked = true;
    _isCheckingUpdate = true;
    _safeNotify();

    try {
      final result = await _appUpdateService.checkForUpdate();
      _currentAppVersion = result.currentVersion;
      _updateCheckResult = result;
    } catch (_) {
      // Falha silenciosa: não exibe erro nem mensagem na verificação automática.
    } finally {
      _isCheckingUpdate = false;
      _safeNotify();
    }
  }

  void dismissUpdateBanner() {
    if (_isUpdateBannerDismissed) return;
    _isUpdateBannerDismissed = true;
    _safeNotify();
  }

  Future<void> downloadAndInstallUpdate() async {
    if (_isCheckingUpdate || _isDownloadingUpdate) return;
    final release = _updateCheckResult?.latestRelease;
    if (release == null) {
      _updateError = 'Verifique atualizações antes de iniciar o download.';
      _safeNotify();
      return;
    }

    _isDownloadingUpdate = true;
    _updateDownloadProgress = null;
    _downloadedBytes = 0;
    _totalDownloadBytes = release.apkSizeBytes;
    _updateError = null;
    _updateMessage = null;
    _needsInstallPermission = false;
    _safeNotify();

    try {
      final apkFile = await _appUpdateService.downloadApk(
        release,
        onProgress: (progress, receivedBytes, totalBytes) {
          _updateDownloadProgress = progress;
          _downloadedBytes = receivedBytes;
          _totalDownloadBytes = totalBytes;
          _safeNotify();
        },
      );
      _downloadedApkPath = apkFile.path;
      _updateDownloadProgress = 1.0;
      _isDownloadingUpdate = false;
      await _triggerInstall(apkFile.path);
    } on AppUpdateException catch (error) {
      _updateError = error.message;
    } catch (error) {
      _updateError = 'Erro ao baixar atualização: $error';
    } finally {
      _isDownloadingUpdate = false;
      _safeNotify();
    }
  }

  Future<void> retryInstallDownloadedApk() async {
    final apkPath = _downloadedApkPath;
    if (apkPath == null || apkPath.isEmpty) {
      _updateError = 'Nenhum APK baixado para instalar.';
      _safeNotify();
      return;
    }
    _updateError = null;
    _safeNotify();
    try {
      await _triggerInstall(apkPath);
    } on AppUpdateException catch (error) {
      _updateError = error.message;
      _safeNotify();
    } catch (error) {
      _updateError = 'Erro ao iniciar instalação: $error';
      _safeNotify();
    }
  }

  Future<void> openInstallPermissionSettings() async {
    _updateError = null;
    try {
      await _appUpdateService.openUnknownAppSourcesSettings();
    } catch (error) {
      _updateError = 'Erro ao abrir configurações de permissão: $error';
      _safeNotify();
    }
  }

  Future<void> loadRecentReleases({int limit = 5, bool force = false}) async {
    if (!isAndroidUpdaterSupported) return;
    if (_isLoadingRecentReleases) return;
    if (!force && _hasLoadedRecentReleases) return;

    _isLoadingRecentReleases = true;
    _safeNotify();

    try {
      final releases = await _appUpdateService.fetchRecentReleases(
        limit: limit,
      );
      if (releases.isNotEmpty) {
        _recentReleases = List.unmodifiable(releases);
      }
      _hasLoadedRecentReleases = true;
    } catch (_) {
      // Falha silenciosa: histórico de releases é informativo.
    } finally {
      _isLoadingRecentReleases = false;
      _safeNotify();
    }
  }

  Future<bool> openExternalUrl(String url) async {
    final trimmed = url.trim();
    if (!trimmed.startsWith('https://') && !trimmed.startsWith('http://')) {
      return false;
    }
    try {
      return await _appUpdateService.openExternalUrl(trimmed);
    } catch (error) {
      _updateError = 'Não foi possível abrir o link: $error';
      _safeNotify();
      return false;
    }
  }

  Future<void> _triggerInstall(String filePath) async {
    final outcome = await _appUpdateService.installApk(filePath);
    switch (outcome) {
      case ApkInstallOutcome.started:
        _needsInstallPermission = false;
        _updateError = null;
        _updateMessage =
            'Instalador do Android aberto. Confirme a atualização para concluir.';
      case ApkInstallOutcome.permissionRequired:
        _needsInstallPermission = true;
        _updateError = null;
        _updateMessage =
            'Autorize a instalação de apps desconhecidos para continuar.';
      case ApkInstallOutcome.unsupportedPlatform:
        _needsInstallPermission = false;
        _updateMessage =
            'Instalação automática disponível apenas no Android.';
    }
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsAppUpdateService) {
      _appUpdateService.close();
    }
    super.dispose();
  }
}
