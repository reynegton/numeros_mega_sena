import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mega_sena_conferencia/data/services/app_update_service.dart';

class _SpyHttpClient extends http.BaseClient {
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw UnimplementedError();
  }

  @override
  void close() {
    closeCount++;
    super.close();
  }
}

class _FakeAndroidUpdatePlatform implements AndroidUpdatePlatform {
  _FakeAndroidUpdatePlatform({required this.updatesDir});

  final AppVersionInfo version = const AppVersionInfo(
    versionName: '1.0.0',
    versionCode: 1,
  );
  final Directory updatesDir;
  ApkInstallOutcome installOutcome = ApkInstallOutcome.started;
  bool canInstall = true;
  int openSettingsCalls = 0;
  final List<String> openedUrls = [];
  final List<String> installedPaths = [];

  @override
  bool get isAndroid => true;

  @override
  Future<AppVersionInfo> getAppVersion() async => version;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> openUnknownAppSourcesSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return true;
  }

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    installedPaths.add(filePath);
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

void main() {
  late Directory tempDir;
  late _FakeAndroidUpdatePlatform platform;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('app_update_test_');
    platform = _FakeAndroidUpdatePlatform(updatesDir: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ReleaseTargetConfig', () {
    test('expõe valores padrão e permite override customizado', () {
      const defaults = ReleaseTargetConfig.defaultTarget;
      expect(defaults.repoOwner, 'reynegton');
      expect(defaults.repoName, 'numeros_mega_sena');
      expect(defaults.tagPrefix, 'v');
      expect(defaults.manifestUrl, isNull);

      const custom = ReleaseTargetConfig(
        repoOwner: 'org-hub',
        repoName: 'releases-hub',
        tagPrefix: 'loteria-v',
        manifestUrl: 'https://example.com/manifest.json',
      );
      final service = AppUpdateService(
        platform: platform,
        releaseTarget: custom,
      );
      addTearDown(service.close);

      expect(service.repoOwner, 'org-hub');
      expect(service.repoName, 'releases-hub');
      expect(service.tagPrefix, 'loteria-v');
      expect(service.manifestUrl, 'https://example.com/manifest.json');
    });
  });

  group('AppUpdateService.compareVersions', () {
    test('compara versões semânticas corretamente', () {
      expect(AppUpdateService.compareVersions('1.0.0', 'v1.1.0'), isNegative);
      expect(AppUpdateService.compareVersions('1.2.0+5', '1.2.0'), 0);
      expect(AppUpdateService.compareVersions('2.0.0', '1.9.9'), isPositive);
      expect(AppUpdateService.compareVersions('1.0', '1.0.0'), 0);
      expect(AppUpdateService.compareVersions('v1.2.3-beta.1', '1.2.3'), 0);
    });

    test('normaliza e compara versões com tagPrefix customizado', () {
      expect(
        AppUpdateService.normalizeVersion('loteria-v2.0.3+1', tagPrefix: 'loteria-v'),
        '2.0.3',
      );
      expect(
        AppUpdateService.compareVersions(
          'loteria-v2.0.3',
          '2.0.2',
          tagPrefix: 'loteria-v',
        ),
        isPositive,
      );
      expect(
        AppUpdateService.matchesTagPrefix('loteria-v2.0.3', 'loteria-v'),
        isTrue,
      );
      expect(
        AppUpdateService.matchesTagPrefix('outro-v9.9.9', 'loteria-v'),
        isFalse,
      );
      expect(
        AppUpdateService.matchesTagPrefix('viewer-2.0.0', 'v'),
        isFalse,
      );
    });
  });

  group('AppUpdateService.checkForUpdate', () {
    test('identifica atualização disponível e prefere APK release', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.github.com/repos/reynegton/numeros_mega_sena/releases?per_page=30',
        );
        expect(request.headers['Accept'], 'application/vnd.github+json');
        expect(request.headers['User-Agent'], 'mega-sena-conferencia-app');
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'v1.2.0',
              'name': 'Mega-Sena v1.2.0',
              'body': 'Correções e melhorias.',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.2.0',
              'published_at': '2026-12-28T12:00:00Z',
              'assets': [
                {
                  'name': 'mega-sena-debug.apk',
                  'browser_download_url':
                      'https://example.com/mega-sena-debug.apk',
                  'size': 1024,
                },
                {
                  'name': 'mega-sena-release.apk',
                  'browser_download_url':
                      'https://example.com/mega-sena-release.apk',
                  'size': 2048,
                },
              ],
            },
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(client: client, platform: platform);
      final result = await service.checkForUpdate();

      expect(result.currentVersion, '1.0.0');
      expect(result.hasUpdate, isTrue);
      expect(result.latestRelease, isNotNull);
      expect(result.latestRelease!.version, '1.2.0');
      expect(result.latestRelease!.apkFileName, 'mega-sena-release.apk');
      expect(
        result.latestRelease!.apkDownloadUrl,
        'https://example.com/mega-sena-release.apk',
      );
      expect(result.latestRelease!.apkSizeBytes, 2048);
    });

    test('filtra hub compartilhado, ignora draft/prerelease e escolhe maior versão fora de ordem', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.github.com/repos/org/hub/releases?per_page=30',
        );
        return http.Response(
          jsonEncode([
            {'tag_name': 'outro-v9.9.9', 'name': 'Outro app', 'assets': []},
            {'tag_name': 'viewer-2.0.0', 'name': 'Viewer', 'assets': []},
            {
              'tag_name': 'loteria-v3.0.0',
              'name': 'Draft',
              'draft': true,
              'assets': [],
            },
            {
              'tag_name': 'loteria-v2.5.0',
              'name': 'Prerelease',
              'prerelease': true,
              'assets': [],
            },
            {'tag_name': 'loteria-v1.5.0', 'name': 'Antiga', 'assets': []},
            {'tag_name': 'loteria-v2.0.3', 'name': 'Mais nova', 'assets': []},
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(
        client: client,
        platform: platform,
        repoOwner: 'org',
        repoName: 'hub',
        tagPrefix: 'loteria-v',
      );
      final result = await service.checkForUpdate();

      expect(result.hasUpdate, isTrue);
      expect(result.latestRelease?.tagName, 'loteria-v2.0.3');
      expect(result.latestRelease?.version, '2.0.3');
    });

    test('retorna sem atualização quando lista é vazia', () async {
      final client = MockClient((_) async => http.Response(jsonEncode([]), 200));
      final service = AppUpdateService(client: client, platform: platform);

      final result = await service.checkForUpdate();

      expect(result.currentVersion, '1.0.0');
      expect(result.latestRelease, isNull);
      expect(result.hasUpdate, isFalse);
    });

    test('retorna hasUpdate falso quando app já está atualizado', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'v1.0.0',
              'name': 'v1.0.0',
              'body': 'Versão atual.',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.0.0',
              'assets': [],
            },
          ]),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(client: client, platform: platform);
      final result = await service.checkForUpdate();

      expect(result.hasUpdate, isFalse);
      expect(result.latestRelease, isNotNull);
      expect(result.latestRelease!.version, '1.0.0');
      expect(result.latestRelease!.apkDownloadUrl, isNull);
    });

    test('retorna sem atualização em HTTP 404', () async {
      final client = MockClient((_) async => http.Response('Not Found', 404));
      final service = AppUpdateService(client: client, platform: platform);

      final result = await service.checkForUpdate();

      expect(result.currentVersion, '1.0.0');
      expect(result.latestRelease, isNull);
      expect(result.hasUpdate, isFalse);
    });

    test('lança AppUpdateException em HTTP 500', () async {
      final client = MockClient(
        (_) async => http.Response('Internal Server Error', 500),
      );
      final service = AppUpdateService(client: client, platform: platform);

      await expectLater(
        service.checkForUpdate(),
        throwsA(isA<AppUpdateException>()),
      );
    });
  });

  group('AppUpdateService.downloadApk e installApk', () {
    test('baixa em streaming, reporta progresso e remove APKs antigos', () async {
      final oldApk = File('${tempDir.path}${Platform.pathSeparator}old.apk');
      await oldApk.writeAsString('old-apk-bytes');
      expect(await oldApk.exists(), isTrue);

      final chunk1 = List<int>.filled(64, 1);
      final chunk2 = List<int>.filled(64, 2);
      final totalBytes = chunk1.length + chunk2.length;

      final client = MockClient.streaming((request, _) async {
        expect(request.headers['User-Agent'], 'mega-sena-conferencia-app');
        return http.StreamedResponse(
          Stream.fromIterable([chunk1, chunk2]),
          200,
          contentLength: totalBytes,
        );
      });

      final service = AppUpdateService(client: client, platform: platform);
      final release = ReleaseUpdateInfo(
        tagName: 'v1.1.0',
        version: '1.1.0',
        title: 'v1.1.0',
        notes: 'Notas',
        htmlUrl: 'https://github.com/example/release',
        apkDownloadUrl: 'https://example.com/app-release.apk',
        apkFileName: 'app-release.apk',
        apkSizeBytes: totalBytes,
      );

      final progressEvents = <double?>[];
      final file = await service.downloadApk(
        release,
        onProgress: (progress, received, total) {
          progressEvents.add(progress);
        },
      );

      expect(await oldApk.exists(), isFalse);
      expect(await file.exists(), isTrue);
      expect(await file.length(), totalBytes);
      expect(progressEvents, isNotEmpty);
      expect(progressEvents.first, closeTo(0.5, 0.01));
      expect(progressEvents.last, closeTo(1.0, 0.01));
    });

    test('remove arquivo parcial quando o stream falha', () async {
      final client = MockClient.streaming((_, _) async {
        final stream = () async* {
          yield List<int>.filled(32, 9);
          throw const SocketException('Conexão perdida');
        }();
        return http.StreamedResponse(stream, 200, contentLength: 100);
      });

      final service = AppUpdateService(client: client, platform: platform);
      final release = ReleaseUpdateInfo(
        tagName: 'v1.1.0',
        version: '1.1.0',
        title: 'v1.1.0',
        notes: 'Notas',
        htmlUrl: 'https://github.com/example/release',
        apkDownloadUrl: 'https://example.com/app-release.apk',
        apkFileName: 'app-release.apk',
        apkSizeBytes: 100,
      );

      await expectLater(
        service.downloadApk(release),
        throwsA(isA<AppUpdateException>()),
      );

      final targetFile = File(
        '${tempDir.path}${Platform.pathSeparator}mega-sena-update-1.1.0.apk',
      );
      expect(await targetFile.exists(), isFalse);
    });

    test('retorna outcomes started e permissionRequired do platform fake', () async {
      final service = AppUpdateService(
        client: MockClient((_) async => http.Response('', 200)),
        platform: platform,
      );

      platform.installOutcome = ApkInstallOutcome.permissionRequired;
      expect(
        await service.installApk('/tmp/fake.apk'),
        ApkInstallOutcome.permissionRequired,
      );

      platform.installOutcome = ApkInstallOutcome.started;
      expect(
        await service.installApk('/tmp/fake.apk'),
        ApkInstallOutcome.started,
      );
      expect(platform.installedPaths, ['/tmp/fake.apk', '/tmp/fake.apk']);
    });
  });

  group('AppUpdateService.close', () {
    test('não fecha o client externo quando injetado', () {
      final spyClient = _SpyHttpClient();
      final service = AppUpdateService(client: spyClient, platform: platform);

      service.close();
      service.close();

      expect(spyClient.closeCount, 0);
    });

    test('fecha o client interno ao chamar close() e segunda chamada é segura', () {
      var createdClients = 0;
      late _SpyHttpClient spyClient;

      final service = http.runWithClient(
        () => AppUpdateService(platform: platform),
        () {
          createdClients++;
          spyClient = _SpyHttpClient();
          return spyClient;
        },
      );

      expect(createdClients, 1);
      expect(spyClient.closeCount, 0);

      service.close();
      expect(spyClient.closeCount, 1);

      expect(() => service.close(), returnsNormally);
    });

    test('fecha o client interno real sem erro e com segurança quando chamado repetidas vezes', () {
      final service = AppUpdateService(platform: platform);

      expect(() => service.close(), returnsNormally);
      expect(() => service.close(), returnsNormally);
    });
  });

  group('AppUpdateService.sanitizeReleaseNotes', () {
    test('remove blocos duplicados de Full Changelog preservando ordem', () {
      const duplicated =
          '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/compare/v2.0.0...v2.0.1\r\n\r\n'
          '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/compare/v2.0.0...v2.0.1';

      expect(
        AppUpdateService.sanitizeReleaseNotes(duplicated),
        '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/compare/v2.0.0...v2.0.1',
      );
    });

    test('fetchRecentReleases retorna até 5 releases publicadas ignorando drafts e outras tags', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/repos/reynegton/numeros_mega_sena/releases');
        expect(request.url.queryParameters['per_page'], '30');
        return http.Response(
          jsonEncode([
            {
              'tag_name': 'outro-v9.9.9',
              'name': 'Outro app',
              'draft': false,
              'body': '',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/outro-v9.9.9',
              'assets': [],
            },
            {
              'tag_name': 'v2.0.2',
              'name': 'v2.0.2',
              'draft': true,
              'body': 'Rascunho',
              'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/v2.0.2',
              'assets': [],
            },
            for (final tag in ['v2.0.1', 'v2.0.0', 'v1.2.0', 'v1.1.1', 'v1.1.0'])
              {
                'tag_name': tag,
                'name': tag,
                'draft': false,
                'body': '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/releases/tag/$tag\n\n**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/releases/tag/$tag',
                'html_url': 'https://github.com/reynegton/numeros_mega_sena/releases/tag/$tag',
                'published_at': '2026-12-30T20:00:00Z',
                'assets': [],
              },
          ]),
          200,
        );
      });
      final service = AppUpdateService(client: client, platform: platform);
      addTearDown(service.close);

      final releases = await service.fetchRecentReleases(limit: 5);
      expect(releases.map((r) => r.tagName).toList(), [
        'v2.0.1',
        'v2.0.0',
        'v1.2.0',
        'v1.1.1',
        'v1.1.0',
      ]);
      expect(
        releases.first.notes,
        '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/releases/tag/v2.0.1',
      );
    });
  });
}
