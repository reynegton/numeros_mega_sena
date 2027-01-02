import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Resultado da tentativa de abrir o instalador de APK no Android.
enum ApkInstallOutcome {
  started,
  permissionRequired,
  unsupportedPlatform,
}

/// Exceção lançada em falhas de verificação, download ou instalação de atualização.
class AppUpdateException implements Exception {
  const AppUpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Informações da versão instalada do aplicativo.
class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.versionCode,
  });

  final String versionName;
  final int versionCode;
}

/// Metadados de uma release publicada no GitHub Releases.
class ReleaseUpdateInfo {
  const ReleaseUpdateInfo({
    required this.tagName,
    required this.version,
    required this.title,
    required this.notes,
    required this.htmlUrl,
    required this.apkDownloadUrl,
    required this.apkFileName,
    required this.apkSizeBytes,
    this.publishedAt,
  });

  final String tagName;
  final String version;
  final String title;
  final String notes;
  final String htmlUrl;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int? apkSizeBytes;
  final DateTime? publishedAt;
}

/// Resultado da verificação de atualização comparando a versão local e a remota.
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.currentVersion,
    this.latestRelease,
    required this.hasUpdate,
  });

  final String currentVersion;
  final ReleaseUpdateInfo? latestRelease;
  final bool hasUpdate;
}

/// Abstração de plataforma para leitura de versão e instalação de APK no Android.
abstract class AndroidUpdatePlatform {
  bool get isAndroid;

  Future<AppVersionInfo> getAppVersion();

  Future<bool> canRequestPackageInstalls();

  Future<void> openUnknownAppSourcesSettings();

  Future<bool> openExternalUrl(String url);

  Future<ApkInstallOutcome> installApk(String filePath);

  Future<Directory> getUpdatesDirectory();
}

/// Implementação padrão via [MethodChannel] para Android.
class MethodChannelAndroidUpdatePlatform implements AndroidUpdatePlatform {
  const MethodChannelAndroidUpdatePlatform();

  static const MethodChannel _channel = MethodChannel(
    'com.megasena.mega_sena_conferencia/app_updater',
  );

  static const AppVersionInfo _fallbackVersion = AppVersionInfo(
    versionName: '1.0.0',
    versionCode: 1,
  );

  @override
  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<AppVersionInfo> getAppVersion() async {
    if (!isAndroid) {
      return _fallbackVersion;
    }
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersion',
      );
      if (result == null) {
        return _fallbackVersion;
      }
      final versionName = (result['versionName'] as String?)?.trim();
      final rawCode = result['versionCode'];
      final versionCode = switch (rawCode) {
        int value => value,
        num value => value.toInt(),
        String value => int.tryParse(value) ?? 1,
        _ => 1,
      };
      return AppVersionInfo(
        versionName: (versionName == null || versionName.isEmpty)
            ? _fallbackVersion.versionName
            : versionName,
        versionCode: versionCode,
      );
    } on MissingPluginException {
      return _fallbackVersion;
    } on PlatformException {
      return _fallbackVersion;
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!isAndroid) {
      return false;
    }
    try {
      final result = await _channel.invokeMethod<bool>(
        'canRequestPackageInstalls',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openUnknownAppSourcesSettings() async {
    if (!isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('openUnknownAppSourcesSettings');
    } on MissingPluginException {
      // Sem suporte nativo neste ambiente.
    }
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    final trimmed = url.trim();
    if (!isAndroid ||
        (!trimmed.startsWith('https://') && !trimmed.startsWith('http://'))) {
      return false;
    }
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        {'url': trimmed},
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    if (!isAndroid) {
      return ApkInstallOutcome.unsupportedPlatform;
    }
    try {
      final outcome = await _channel.invokeMethod<String>(
        'installApk',
        {'filePath': filePath},
      );
      return switch (outcome) {
        'started' => ApkInstallOutcome.started,
        'permission_required' => ApkInstallOutcome.permissionRequired,
        _ => ApkInstallOutcome.unsupportedPlatform,
      };
    } on MissingPluginException {
      return ApkInstallOutcome.unsupportedPlatform;
    }
  }

  @override
  Future<Directory> getUpdatesDirectory() async {
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory(
      '${tempDir.path}${Platform.pathSeparator}updates',
    );
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    return updatesDir;
  }
}

/// Serviço para verificação, download e instalação de atualizações via GitHub Releases.
class ReleaseTargetConfig {
  const ReleaseTargetConfig({
    this.repoOwner = defaultRepoOwner,
    this.repoName = defaultRepoName,
    this.tagPrefix = defaultTagPrefix,
    this.manifestUrl,
  });

  static const String defaultRepoOwner = 'reynegton';
  static const String defaultRepoName = 'numeros_mega_sena';
  static const String defaultTagPrefix = 'v';
  static const ReleaseTargetConfig defaultTarget = ReleaseTargetConfig();

  final String repoOwner;
  final String repoName;
  final String tagPrefix;
  final String? manifestUrl;
}

class AppUpdateService {
  AppUpdateService({
    http.Client? client,
    AndroidUpdatePlatform? platform,
    ReleaseTargetConfig? releaseTarget,
    String? repoOwner,
    String? repoName,
    String? tagPrefix,
    String? manifestUrl,
  }) : _ownsClient = client == null,
       _client = client ?? http.Client(),
       _platform = platform ?? const MethodChannelAndroidUpdatePlatform(),
       releaseTarget = ReleaseTargetConfig(
         repoOwner:
             repoOwner ??
             (releaseTarget ?? ReleaseTargetConfig.defaultTarget).repoOwner,
         repoName:
             repoName ??
             (releaseTarget ?? ReleaseTargetConfig.defaultTarget).repoName,
         tagPrefix:
             tagPrefix ??
             (releaseTarget ?? ReleaseTargetConfig.defaultTarget).tagPrefix,
         manifestUrl:
             manifestUrl ??
             (releaseTarget ?? ReleaseTargetConfig.defaultTarget).manifestUrl,
       );

  final bool _ownsClient;
  final http.Client _client;
  final AndroidUpdatePlatform _platform;
  final ReleaseTargetConfig releaseTarget;

  String get repoOwner => releaseTarget.repoOwner;
  String get repoName => releaseTarget.repoName;
  String get tagPrefix => releaseTarget.tagPrefix;
  String? get manifestUrl => releaseTarget.manifestUrl;

  static const Duration _requestTimeout = Duration(seconds: 15);

  bool get isAndroidInstallerSupported => _platform.isAndroid;

  /// Verifica se [tagName] corresponde ao [tagPrefix] e possui versão numérica válida.
  static bool matchesTagPrefix(String tagName, String tagPrefix) {
    final trimmedTag = tagName.trim();
    final prefix = tagPrefix.trim();
    if (trimmedTag.isEmpty) return false;
    String remainder;
    if (prefix.isEmpty) {
      remainder = (trimmedTag.startsWith('v') || trimmedTag.startsWith('V'))
          ? trimmedTag.substring(1)
          : trimmedTag;
    } else {
      if (!trimmedTag.toLowerCase().startsWith(prefix.toLowerCase())) {
        return false;
      }
      remainder = trimmedTag.substring(prefix.length);
    }
    final core = remainder.split(RegExp(r'[+-]')).first.trim();
    return RegExp(r'^\d+(?:\.\d+)*$').hasMatch(core);
  }

  /// Compara duas versões semânticas (ignorando [tagPrefix], prefixo `v`/`V` e sufixos `-`/`+`).
  ///
  /// Retorna negativo se [a] < [b], zero se iguais e positivo se [a] > [b].
  static int compareVersions(String a, String b, {String tagPrefix = ''}) {
    final partsA = _parseVersionSegments(a, tagPrefix: tagPrefix);
    final partsB = _parseVersionSegments(b, tagPrefix: tagPrefix);
    final maxLength = partsA.length > partsB.length
        ? partsA.length
        : partsB.length;

    for (var i = 0; i < maxLength; i++) {
      final segA = i < partsA.length ? partsA[i] : 0;
      final segB = i < partsB.length ? partsB[i] : 0;
      if (segA != segB) {
        return segA.compareTo(segB);
      }
    }
    return 0;
  }

  static List<int> _parseVersionSegments(String raw, {String tagPrefix = ''}) {
    final normalized = normalizeVersion(raw, tagPrefix: tagPrefix);
    if (normalized.isEmpty) {
      return const [0];
    }
    return normalized
        .split('.')
        .map((segment) => int.tryParse(segment.trim()) ?? 0)
        .toList();
  }

  static String normalizeVersion(String raw, {String tagPrefix = ''}) {
    var value = raw.trim();
    final prefix = tagPrefix.trim();
    if (prefix.isNotEmpty &&
        value.toLowerCase().startsWith(prefix.toLowerCase())) {
      value = value.substring(prefix.length);
    }
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }
    final plusIndex = value.indexOf('+');
    if (plusIndex != -1) {
      value = value.substring(0, plusIndex);
    }
    final dashIndex = value.indexOf('-');
    if (dashIndex != -1) {
      value = value.substring(0, dashIndex);
    }
    return value.trim();
  }

  /// Remove blocos/linhas duplicados (ex.: `Full Changelog` gerado duas vezes pelo CI).
  static String sanitizeReleaseNotes(String raw) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) {
      return '';
    }

    final blocks = normalized.split(RegExp(r'\n{2,}'));
    final seenBlocks = <String>{};
    final uniqueBlocks = <String>[];

    for (final block in blocks) {
      final trimmedBlock = block.trim();
      if (trimmedBlock.isEmpty) continue;
      if (seenBlocks.add(trimmedBlock)) {
        uniqueBlocks.add(trimmedBlock);
      }
    }

    return uniqueBlocks.join('\n\n');
  }

  Future<AppVersionInfo> getCurrentVersion() => _platform.getAppVersion();

  Future<UpdateCheckResult> checkForUpdate() async {
    final current = await getCurrentVersion();
    final uri = Uri.https(
      'api.github.com',
      '/repos/$repoOwner/$repoName/releases',
      {'per_page': '30'},
    );

    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'mega-sena-conferencia-app',
            },
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const AppUpdateException(
        'Tempo esgotado ao verificar atualizações. Tente novamente.',
      );
    } catch (error) {
      throw AppUpdateException(
        'Erro de conexão ao verificar atualizações: $error',
      );
    }

    if (response.statusCode == 404) {
      return UpdateCheckResult(
        currentVersion: current.versionName,
        latestRelease: null,
        hasUpdate: false,
      );
    }

    if (response.statusCode != 200) {
      throw AppUpdateException(
        'Não foi possível verificar atualizações (HTTP ${response.statusCode}).',
      );
    }

    final List<dynamic> items;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List) {
        throw const FormatException('JSON raiz não é uma lista.');
      }
      items = decoded;
    } catch (_) {
      throw const AppUpdateException(
        'Resposta inválida ao verificar atualizações.',
      );
    }

    ReleaseUpdateInfo? best;
    for (final item in items) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (map['draft'] == true || map['prerelease'] == true) continue;
      final tagName = (map['tag_name'] as String?)?.trim() ?? '';
      if (!matchesTagPrefix(tagName, tagPrefix)) continue;
      final candidate = _parseRelease(map);
      if (candidate == null) continue;
      if (best == null ||
          compareVersions(candidate.version, best.version) > 0) {
        best = candidate;
      }
    }

    if (best == null) {
      return UpdateCheckResult(
        currentVersion: current.versionName,
        latestRelease: null,
        hasUpdate: false,
      );
    }

    final hasUpdate = compareVersions(best.version, current.versionName) > 0;
    return UpdateCheckResult(
      currentVersion: current.versionName,
      latestRelease: best,
      hasUpdate: hasUpdate,
    );
  }

  /// Busca as últimas [limit] releases publicadas no GitHub Releases.
  Future<List<ReleaseUpdateInfo>> fetchRecentReleases({int limit = 5}) async {
    final safeLimit = limit.clamp(1, 20);
    final uri = Uri.https(
      'api.github.com',
      '/repos/$repoOwner/$repoName/releases',
      {'per_page': '30'},
    );

    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'mega-sena-conferencia-app',
            },
          )
          .timeout(_requestTimeout);
    } catch (_) {
      return const [];
    }

    if (response.statusCode != 200) {
      return const [];
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return const [];
    }
    if (decoded is! List) {
      return const [];
    }

    final releases = <ReleaseUpdateInfo>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (map['draft'] == true) continue;
      final tagName = (map['tag_name'] as String?)?.trim() ?? '';
      if (!matchesTagPrefix(tagName, tagPrefix)) continue;
      final parsed = _parseRelease(map);
      if (parsed != null) {
        releases.add(parsed);
      }
      if (releases.length >= safeLimit) break;
    }
    return releases;
  }

  ReleaseUpdateInfo? _parseRelease(Map<String, dynamic> data) {
    final tagName = (data['tag_name'] as String?)?.trim() ?? '';
    if (tagName.isEmpty) {
      return null;
    }

    final version = normalizeVersion(tagName, tagPrefix: tagPrefix);
    final title = (data['name'] as String?)?.trim();
    final notes = sanitizeReleaseNotes((data['body'] as String?) ?? '');
    final htmlUrl = (data['html_url'] as String?)?.trim() ?? '';
    final publishedAtRaw = (data['published_at'] as String?)?.trim();
    final publishedAt =
        publishedAtRaw == null ? null : DateTime.tryParse(publishedAtRaw);

    final apkAsset = _pickApkAsset(data['assets']);
    return ReleaseUpdateInfo(
      tagName: tagName,
      version: version,
      title: (title == null || title.isEmpty) ? tagName : title,
      notes: notes,
      htmlUrl: htmlUrl,
      apkDownloadUrl: apkAsset?.downloadUrl,
      apkFileName: apkAsset?.name,
      apkSizeBytes: apkAsset?.sizeBytes,
      publishedAt: publishedAt,
    );
  }

  _ApkAsset? _pickApkAsset(Object? rawAssets) {
    if (rawAssets is! List) {
      return null;
    }

    _ApkAsset? fallback;
    for (final entry in rawAssets) {
      if (entry is! Map) continue;
      final name = (entry['name'] as String?)?.trim() ?? '';
      final url = (entry['browser_download_url'] as String?)?.trim() ?? '';
      if (name.isEmpty || url.isEmpty) continue;
      if (!name.toLowerCase().endsWith('.apk')) continue;

      final rawSize = entry['size'];
      final sizeBytes = switch (rawSize) {
        int value => value,
        num value => value.toInt(),
        _ => null,
      };

      final asset = _ApkAsset(
        name: name,
        downloadUrl: url,
        sizeBytes: sizeBytes,
      );
      if (name.toLowerCase().contains('release')) {
        return asset;
      }
      fallback ??= asset;
    }
    return fallback;
  }

  Future<File> downloadApk(
    ReleaseUpdateInfo release, {
    void Function(double? progress, int receivedBytes, int? totalBytes)?
    onProgress,
  }) async {
    final downloadUrl = release.apkDownloadUrl?.trim() ?? '';
    if (downloadUrl.isEmpty || !downloadUrl.startsWith('https://')) {
      throw const AppUpdateException(
        'URL de download do APK inválida ou indisponível.',
      );
    }

    final uri = Uri.tryParse(downloadUrl);
    if (uri == null || !uri.hasAuthority) {
      throw const AppUpdateException('URL de download do APK malformada.');
    }

    final updatesDir = await _platform.getUpdatesDirectory();
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    await for (final entity in updatesDir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
        try {
          await entity.delete();
        } catch (_) {
          // Ignora falha ao limpar APK antigo.
        }
      }
    }

    final safeVersion = release.version.replaceAll(
      RegExp(r'[^a-zA-Z0-9._-]'),
      '_',
    );
    final targetFile = File(
      '${updatesDir.path}${Platform.pathSeparator}mega-sena-update-$safeVersion.apk',
    );

    IOSink? sink;
    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'mega-sena-conferencia-app';
      final response = await _client.send(request).timeout(_requestTimeout);

      if (response.statusCode != 200) {
        throw AppUpdateException(
          'Falha ao baixar o APK (HTTP ${response.statusCode}).',
        );
      }

      final totalBytes =
          response.contentLength != null && response.contentLength! > 0
          ? response.contentLength
          : release.apkSizeBytes;
      var receivedBytes = 0;

      sink = targetFile.openWrite();
      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress = (totalBytes != null && totalBytes > 0)
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : null;
        onProgress?.call(progress, receivedBytes, totalBytes);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      return targetFile;
    } on AppUpdateException {
      await _cleanupPartialDownload(sink, targetFile);
      rethrow;
    } on TimeoutException {
      await _cleanupPartialDownload(sink, targetFile);
      throw const AppUpdateException(
        'Tempo esgotado ao baixar o arquivo de atualização.',
      );
    } catch (error) {
      await _cleanupPartialDownload(sink, targetFile);
      throw AppUpdateException(
        'Erro ao baixar o arquivo de atualização: $error',
      );
    }
  }

  Future<void> _cleanupPartialDownload(IOSink? sink, File file) async {
    try {
      await sink?.close();
    } catch (_) {
      // Ignora erro ao fechar stream com falha.
    }
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignora erro ao remover arquivo parcial.
    }
  }

  Future<ApkInstallOutcome> installApk(String filePath) {
    return _platform.installApk(filePath);
  }

  Future<void> openUnknownAppSourcesSettings() {
    return _platform.openUnknownAppSourcesSettings();
  }

  Future<bool> openExternalUrl(String url) {
    return _platform.openExternalUrl(url);
  }

  /// Fecha o cliente HTTP interno, caso tenha sido criado por esta instância.
  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class _ApkAsset {
  const _ApkAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final int? sizeBytes;
}
