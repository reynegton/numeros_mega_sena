import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mega_sena_conferencia/data/services/app_update_service.dart';
import 'package:mega_sena_conferencia/ui/features/settings/view_models/app_update_view_model.dart';

class _FakeAndroidUpdatePlatform implements AndroidUpdatePlatform {
  _FakeAndroidUpdatePlatform({
    required this.updatesDir,
    this.isAndroid = true,
    this.appVersion = const AppVersionInfo(versionName: '1.0.0', versionCode: 1),
    this.installOutcome = ApkInstallOutcome.started,
    this.getVersionCompleter,
  });

  final Directory updatesDir;
  @override
  bool isAndroid;
  AppVersionInfo appVersion;
  ApkInstallOutcome installOutcome;
  Completer<AppVersionInfo>? getVersionCompleter;
  Object? openSettingsError;
  Object? installError;

  int openSettingsCalls = 0;
  final List<String> openedUrls = [];
  final List<String> installedPaths = [];

  @override
  Future<AppVersionInfo> getAppVersion() async {
    final completer = getVersionCompleter;
    if (completer != null) {
      return completer.future;
    }
    return appVersion;
  }

  @override
  Future<bool> canRequestPackageInstalls() async =>
      installOutcome == ApkInstallOutcome.started;

  @override
  Future<void> openUnknownAppSourcesSettings() async {
    openSettingsCalls++;
    if (openSettingsError != null) {
      throw openSettingsError!;
    }
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return true;
  }

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    installedPaths.add(filePath);
    if (installError != null) {
      throw installError!;
    }
    return installOutcome;
  }

  @override
  Future<Directory> getUpdatesDirectory() async {
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    return updatesDir;
  }
}

class _SpyHttpClient extends http.BaseClient {
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = utf8.encode(
      jsonEncode([
        {
          'tag_name': 'v1.0.0',
          'name': 'v1.0.0',
          'body': '',
          'html_url': '',
          'assets': [],
        },
      ]),
    );
    return http.StreamedResponse(Stream.value(bytes), 200);
  }

  @override
  void close() {
    closeCount++;
    super.close();
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('app_update_vm_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('AppUpdateViewModel - versão inicial', () {
    test('carrega a versão atual do AppUpdateService na inicialização', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        appVersion: const AppVersionInfo(versionName: ' 1.4.2 ', versionCode: 14),
      );
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('{}', 404)),
        platform: platform,
      );
      addTearDown(service.close);

      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(vm.dispose);

      expect(vm.isAndroidUpdaterSupported, isTrue);

      await Future<void>.delayed(Duration.zero);

      expect(vm.currentAppVersion, '1.4.2');
    });
  });

  group('AppUpdateViewModel - checkForUpdates', () {
    test('identifica atualização disponível', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'v1.2.0',
              'name': 'Versão 1.2.0',
              'body': 'Novos recursos.',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.2.0',
              'assets': [
                {
                  'name': 'mega-sena-release.apk',
                  'browser_download_url': 'https://example.com/mega-sena-release.apk',
                  'size': 256,
                },
              ],
            },
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();

      expect(vm.isCheckingUpdate, isFalse);
      expect(vm.updateError, isNull);
      expect(vm.updateMessage, isNull);
      expect(vm.updateCheckResult, isNotNull);
      expect(vm.updateCheckResult!.hasUpdate, isTrue);
      expect(vm.updateCheckResult!.latestRelease!.version, '1.2.0');
    });

    test('informa quando já está na versão mais recente', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        appVersion: const AppVersionInfo(versionName: '1.2.0', versionCode: 2),
      );
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'v1.2.0',
              'name': 'v1.2.0',
              'body': '',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.2.0',
              'assets': [],
            },
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();

      expect(vm.updateError, isNull);
      expect(vm.updateCheckResult?.hasUpdate, isFalse);
      expect(
        vm.updateMessage,
        'Seu aplicativo já está na versão mais recente (v1.2.0).',
      );
    });

    test('informa quando não há releases publicadas (HTTP 404)', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final client = MockClient((_) async => http.Response('Not Found', 404));
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();

      expect(vm.updateError, isNull);
      expect(vm.updateCheckResult?.latestRelease, isNull);
      expect(vm.updateCheckResult?.hasUpdate, isFalse);
      expect(vm.updateMessage, 'Nenhuma atualização publicada no momento.');
    });

    test('captura AppUpdateException e expõe updateError', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final client = MockClient((_) async => http.Response('Server Error', 500));
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();

      expect(vm.isCheckingUpdate, isFalse);
      expect(
        vm.updateError,
        'Não foi possível verificar atualizações (HTTP 500).',
      );
    });
  });

  group('AppUpdateViewModel - downloadAndInstallUpdate', () {
    MockClient createReleaseAndDownloadClient(List<List<int>> chunks) {
      final totalBytes = chunks.fold<int>(0, (sum, c) => sum + c.length);
      return MockClient.streaming((request, _) async {
        if (request.url.host == 'api.github.com') {
          final body = utf8.encode(
            jsonEncode([
              {
                'tag_name': 'v1.1.0',
                'name': 'v1.1.0',
                'body': 'Correções.',
                'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.1.0',
                'assets': [
                  {
                    'name': 'mega-sena-release.apk',
                    'browser_download_url': 'https://example.com/mega-sena-release.apk',
                    'size': totalBytes,
                  },
                ],
              },
            ]),
          );
          return http.StreamedResponse(
            Stream.value(body),
            200,
            contentLength: body.length,
          );
        }

        return http.StreamedResponse(
          Stream.fromIterable(chunks),
          200,
          contentLength: totalBytes,
        );
      });
    }

    test('reporta progresso de download e lida com ApkInstallOutcome.started', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        installOutcome: ApkInstallOutcome.started,
      );
      final chunk1 = List<int>.filled(40, 1);
      final chunk2 = List<int>.filled(60, 2);
      final client = createReleaseAndDownloadClient([chunk1, chunk2]);
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();

      final observedProgress = <double?>[];
      final observedBytes = <int>[];
      vm.addListener(() {
        if (vm.isDownloadingUpdate) {
          observedProgress.add(vm.updateDownloadProgress);
          observedBytes.add(vm.downloadedBytes);
        }
      });

      await vm.downloadAndInstallUpdate();

      expect(observedProgress, containsAllInOrder([null, 0.4, 1.0]));
      expect(observedBytes, containsAllInOrder([0, 40, 100]));
      expect(vm.isDownloadingUpdate, isFalse);
      expect(vm.updateDownloadProgress, 1.0);
      expect(vm.totalDownloadBytes, 100);
      expect(vm.downloadedApkPath, isNotNull);
      expect(await File(vm.downloadedApkPath!).exists(), isTrue);
      expect(vm.needsInstallPermission, isFalse);
      expect(vm.updateError, isNull);
      expect(
        vm.updateMessage,
        'Instalador do Android aberto. Confirme a atualização para concluir.',
      );
    });

    test('lida com ApkInstallOutcome.permissionRequired', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        installOutcome: ApkInstallOutcome.permissionRequired,
      );
      final client = createReleaseAndDownloadClient([List<int>.filled(32, 3)]);
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();
      await vm.downloadAndInstallUpdate();

      expect(vm.needsInstallPermission, isTrue);
      expect(vm.updateError, isNull);
      expect(
        vm.updateMessage,
        'Autorize a instalação de apps desconhecidos para continuar.',
      );
    });

    test('lida com ApkInstallOutcome.unsupportedPlatform', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        isAndroid: false,
        installOutcome: ApkInstallOutcome.unsupportedPlatform,
      );
      final client = createReleaseAndDownloadClient([List<int>.filled(16, 4)]);
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();
      await vm.downloadAndInstallUpdate();

      expect(vm.isAndroidUpdaterSupported, isFalse);
      expect(vm.needsInstallPermission, isFalse);
      expect(
        vm.updateMessage,
        'Instalação automática disponível apenas no Android.',
      );
    });

    test('retorna erro se chamado antes de verificar atualizações', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('{}', 404)),
        platform: platform,
      );
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.downloadAndInstallUpdate();

      expect(
        vm.updateError,
        'Verifique atualizações antes de iniciar o download.',
      );
    });
  });

  group('AppUpdateViewModel - retry e permissões', () {
    test('retryInstallDownloadedApk retorna erro quando não há APK baixado', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('{}', 404)),
        platform: platform,
      );
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.retryInstallDownloadedApk();

      expect(vm.updateError, 'Nenhum APK baixado para instalar.');
      expect(platform.installedPaths, isEmpty);
    });

    test('retryInstallDownloadedApk reinstala APK já baixado após permissão concedida', () async {
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        installOutcome: ApkInstallOutcome.permissionRequired,
      );
      final client = MockClient.streaming((request, _) async {
        if (request.url.host == 'api.github.com') {
          final body = utf8.encode(
            jsonEncode([
              {
                'tag_name': 'v1.1.0',
                'name': 'v1.1.0',
                'body': '',
                'html_url': '',
                'assets': [
                  {
                    'name': 'mega-sena-release.apk',
                    'browser_download_url': 'https://example.com/mega-sena-release.apk',
                    'size': 16,
                  },
                ],
              },
            ]),
          );
          return http.StreamedResponse(Stream.value(body), 200);
        }
        return http.StreamedResponse(Stream.value(List<int>.filled(16, 5)), 200);
      });
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdates();
      await vm.downloadAndInstallUpdate();
      expect(vm.needsInstallPermission, isTrue);

      platform.installOutcome = ApkInstallOutcome.started;
      await vm.retryInstallDownloadedApk();

      expect(vm.needsInstallPermission, isFalse);
      expect(vm.updateError, isNull);
      expect(
        vm.updateMessage,
        'Instalador do Android aberto. Confirme a atualização para concluir.',
      );
      expect(platform.installedPaths, hasLength(2));
    });

    test('openInstallPermissionSettings delega ao serviço e trata falha', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('{}', 404)),
        platform: platform,
      );
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.openInstallPermissionSettings();
      expect(platform.openSettingsCalls, 1);
      expect(vm.updateError, isNull);

      platform.openSettingsError = StateError('falha ao abrir');
      await vm.openInstallPermissionSettings();
      expect(platform.openSettingsCalls, 2);
      expect(
        vm.updateError,
        contains('Erro ao abrir configurações de permissão:'),
      );
    });
  });

  group('AppUpdateViewModel - dispose seguro', () {
    test('não lança erro de notifyListeners após dispose mesmo com operação pendente', () async {
      final versionCompleter = Completer<AppVersionInfo>();
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        getVersionCompleter: versionCompleter,
      );
      final spyClient = _SpyHttpClient();
      final service = AppUpdateService(client: spyClient, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);

      var notifications = 0;
      vm.addListener(() => notifications++);

      vm.dispose();

      versionCompleter.complete(
        const AppVersionInfo(versionName: '2.0.0', versionCode: 20),
      );
      await Future<void>.delayed(Duration.zero);

      expect(notifications, 0);
      expect(spyClient.closeCount, 0);
      service.close();
    });

    test('fecha AppUpdateService quando criado internamente', () {
      late _SpyHttpClient spyClient;
      final vm = http.runWithClient(
        AppUpdateViewModel.new,
        () {
          spyClient = _SpyHttpClient();
          return spyClient;
        },
      );

      expect(spyClient.closeCount, 0);
      vm.dispose();
      expect(spyClient.closeCount, 1);
    });
  });

  group('AppUpdateViewModel - checkForUpdatesSilently e banner', () {
    test(
      'detecta atualização no Android, habilita banner, roda uma vez e permite dispensar',
      () async {
        var requestCount = 0;
        final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
        final client = MockClient((_) async {
          requestCount++;
          return http.Response(
            jsonEncode([
              {
                'tag_name': 'v1.2.0',
                'name': 'Versão 1.2.0',
                'body': 'Novos recursos.',
                'html_url':
                    'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.2.0',
                'assets': [
                  {
                    'name': 'mega-sena-release.apk',
                    'browser_download_url':
                        'https://example.com/mega-sena-release.apk',
                    'size': 256,
                  },
                ],
              },
            ]),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        });
        final service = AppUpdateService(client: client, platform: platform);
        final vm = AppUpdateViewModel(appUpdateService: service);
        addTearDown(() {
          vm.dispose();
          service.close();
        });

        await vm.checkForUpdatesSilently();

        expect(requestCount, 1);
        expect(vm.hasAutoChecked, isTrue);
        expect(vm.shouldShowUpdateBanner, isTrue);
        expect(vm.updateCheckResult?.hasUpdate, isTrue);
        expect(vm.updateError, isNull);
        expect(vm.updateMessage, isNull);

        await vm.checkForUpdatesSilently();

        expect(requestCount, 1);

        vm.dismissUpdateBanner();

        expect(vm.isUpdateBannerDismissed, isTrue);
        expect(vm.shouldShowUpdateBanner, isFalse);
      },
    );

    test(
      'permanece silencioso quando já está na versão mais recente',
      () async {
        final platform = _FakeAndroidUpdatePlatform(
          updatesDir: tempDir,
          appVersion: const AppVersionInfo(versionName: '1.2.0', versionCode: 2),
        );
        final client = MockClient((_) async {
          return http.Response(
            jsonEncode([
              {
                'tag_name': 'v1.2.0',
                'name': 'v1.2.0',
                'body': '',
                'html_url':
                    'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.2.0',
                'assets': [],
              },
            ]),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        });
        final service = AppUpdateService(client: client, platform: platform);
        final vm = AppUpdateViewModel(appUpdateService: service);
        addTearDown(() {
          vm.dispose();
          service.close();
        });

        await vm.checkForUpdatesSilently();

        expect(vm.shouldShowUpdateBanner, isFalse);
        expect(vm.updateMessage, isNull);
        expect(vm.updateError, isNull);
      },
    );

    test('permanece silencioso em erro HTTP/rede', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final client = MockClient((_) async => http.Response('Server Error', 500));
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdatesSilently();

      expect(vm.isCheckingUpdate, isFalse);
      expect(vm.shouldShowUpdateBanner, isFalse);
      expect(vm.updateError, isNull);
      expect(vm.updateMessage, isNull);
    });

    test('não faz requisição fora do Android', () async {
      var requestCount = 0;
      final platform = _FakeAndroidUpdatePlatform(
        updatesDir: tempDir,
        isAndroid: false,
      );
      final client = MockClient((_) async {
        requestCount++;
        return http.Response('Not Found', 404);
      });
      final service = AppUpdateService(client: client, platform: platform);
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      await vm.checkForUpdatesSilently();

      expect(requestCount, 0);
      expect(vm.hasAutoChecked, isFalse);
      expect(vm.shouldShowUpdateBanner, isFalse);
    });

    test('openExternalUrl abre URLs http/https válidas e rejeita inválidas', () async {
      final platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('Not Found', 404)),
        platform: platform,
      );
      final vm = AppUpdateViewModel(appUpdateService: service);
      addTearDown(() {
        vm.dispose();
        service.close();
      });

      const validUrl =
          'https://github.com/reynegton/numeros_mega_sena/compare/v2.0.0...v2.0.1';
      expect(await vm.openExternalUrl(validUrl), isTrue);
      expect(platform.openedUrls, [validUrl]);

      expect(await vm.openExternalUrl('javascript:alert(1)'), isFalse);
      expect(platform.openedUrls, [validUrl]);
    });
  });
}
