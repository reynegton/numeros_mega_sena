import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/app.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/services/app_update_service.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/ui/core/services/file_picker_service.dart';

/// Implementação fake de [AndroidUpdatePlatform] para testes E2E.
class E2eFakeAndroidUpdatePlatform implements AndroidUpdatePlatform {
  E2eFakeAndroidUpdatePlatform({
    this.isAndroid = true,
    this.currentVersion = '1.0.0',
    this.currentVersionCode = 1,
    this.canRequestPackageInstallsValue = true,
    this.installOutcome = ApkInstallOutcome.started,
    this.openExternalUrlResult = true,
    this.updatesDirectory,
  });

  @override
  bool isAndroid;

  String currentVersion;
  int currentVersionCode;
  bool canRequestPackageInstallsValue;
  ApkInstallOutcome installOutcome;
  bool openExternalUrlResult;
  final Directory? updatesDirectory;

  /// Chamadas registradas a [installApk].
  final List<String> installedApkPaths = [];

  /// Chamadas registradas a [openExternalUrl].
  final List<String> openedExternalUrls = [];

  /// Número de vezes que [openUnknownAppSourcesSettings] foi chamado.
  int openUnknownAppSourcesSettingsCount = 0;

  @override
  Future<AppVersionInfo> getAppVersion() async {
    return AppVersionInfo(
      versionName: currentVersion,
      versionCode: currentVersionCode,
    );
  }

  @override
  Future<bool> canRequestPackageInstalls() async =>
      canRequestPackageInstallsValue;

  @override
  Future<void> openUnknownAppSourcesSettings() async {
    openUnknownAppSourcesSettingsCount++;
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedExternalUrls.add(url);
    return openExternalUrlResult;
  }

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    installedApkPaths.add(filePath);
    return installOutcome;
  }

  @override
  Future<Directory> getUpdatesDirectory() async {
    return updatesDirectory ?? Directory.systemTemp;
  }
}

/// Implementação fake em memória de [FilePickerService] para exportação/restauração de backup.
class E2eFakeFilePickerService implements FilePickerService {
  E2eFakeFilePickerService({
    this.nextPickContent,
    this.saveResultPath = '/fake/backup.json',
  });

  /// Conteúdo retornado pela próxima chamada a [pickTextFile].
  String? nextPickContent;

  /// Caminho/URI retornado por [saveTextFile]. Defina `null` para simular cancelamento.
  String? saveResultPath;

  /// Último conteúdo salvo via [saveTextFile].
  String? savedContent;

  /// Último nome de arquivo informado em [saveTextFile].
  String? savedFileName;

  /// Último título de diálogo informado em [saveTextFile].
  String? savedDialogTitle;

  /// Últimas extensões permitidas informadas em [saveTextFile].
  List<String>? savedExtensions;

  @override
  Future<String?> saveTextFile({
    required String dialogTitle,
    required String fileName,
    required String content,
    required List<String> allowedExtensions,
  }) async {
    savedDialogTitle = dialogTitle;
    savedFileName = fileName;
    savedContent = content;
    savedExtensions = List.unmodifiable(allowedExtensions);
    return saveResultPath;
  }

  @override
  Future<String?> pickTextFile({
    required String dialogTitle,
    required List<String> allowedExtensions,
    bool allowMalformed = false,
  }) async {
    return nextPickContent;
  }
}

/// Gera resposta JSON compatível com a API da Caixa para Mega-Sena.
Map<String, dynamic> mockCaixaMegaSenaJson({
  int contestNumber = 2850,
  String date = '10/04/2025',
  List<String> numbers = const ['01', '05', '12', '23', '34', '58'],
  bool accumulated = false,
  double nextEstimatedPrize = 38000000.0,
}) {
  return {
    'numero': contestNumber,
    'dataApuracao': date,
    'listaDezenas': numbers,
    'dezenasSorteadasOrdemSorteio': numbers.reversed.toList(),
    'acumulado': accumulated,
    'listaRateioPremio': [
      {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': 15000000.0},
      {'faixa': 2, 'numeroDeGanhadores': 40, 'valorPremio': 45000.0},
      {'faixa': 3, 'numeroDeGanhadores': 3100, 'valorPremio': 950.0},
    ],
    'numeroConcursoProximo': contestNumber + 1,
    'dataProximoConcurso': '12/04/2025',
    'valorEstimadoProximoConcurso': nextEstimatedPrize,
    'valorAcumuladoProximoConcurso': 0.0,
  };
}

/// Gera resposta JSON compatível com a API da Caixa para Lotofácil.
Map<String, dynamic> mockCaixaLotofacilJson({
  int contestNumber = 3360,
  String date = '10/04/2025',
  List<String> numbers = const [
    '01',
    '02',
    '04',
    '05',
    '07',
    '09',
    '10',
    '12',
    '14',
    '15',
    '18',
    '20',
    '21',
    '23',
    '25',
  ],
  bool accumulated = false,
  double nextEstimatedPrize = 1800000.0,
}) {
  return {
    'numero': contestNumber,
    'dataApuracao': date,
    'listaDezenas': numbers,
    'dezenasSorteadasOrdemSorteio': numbers.reversed.toList(),
    'acumulado': accumulated,
    'listaRateioPremio': [
      {'faixa': 1, 'numeroDeGanhadores': 2, 'valorPremio': 900000.0},
      {'faixa': 2, 'numeroDeGanhadores': 180, 'valorPremio': 1800.0},
      {'faixa': 3, 'numeroDeGanhadores': 6200, 'valorPremio': 30.0},
      {'faixa': 4, 'numeroDeGanhadores': 75000, 'valorPremio': 12.0},
      {'faixa': 5, 'numeroDeGanhadores': 410000, 'valorPremio': 6.0},
    ],
    'numeroConcursoProximo': contestNumber + 1,
    'dataProximoConcurso': '11/04/2025',
    'valorEstimadoProximoConcurso': nextEstimatedPrize,
    'valorAcumuladoProximoConcurso': 0.0,
  };
}

/// Gera resposta JSON compatível com a API da Caixa para Quina.
Map<String, dynamic> mockCaixaQuinaJson({
  int contestNumber = 6700,
  String date = '10/04/2025',
  List<String> numbers = const ['07', '19', '33', '54', '78'],
  bool accumulated = true,
  double nextEstimatedPrize = 6500000.0,
}) {
  return {
    'numero': contestNumber,
    'dataApuracao': date,
    'listaDezenas': numbers,
    'dezenasSorteadasOrdemSorteio': numbers.reversed.toList(),
    'acumulado': accumulated,
    'listaRateioPremio': [
      {'faixa': 1, 'numeroDeGanhadores': 0, 'valorPremio': 0.0},
      {'faixa': 2, 'numeroDeGanhadores': 55, 'valorPremio': 8200.0},
      {'faixa': 3, 'numeroDeGanhadores': 4100, 'valorPremio': 110.0},
      {'faixa': 4, 'numeroDeGanhadores': 98000, 'valorPremio': 4.5},
    ],
    'numeroConcursoProximo': contestNumber + 1,
    'dataProximoConcurso': '11/04/2025',
    'valorEstimadoProximoConcurso': nextEstimatedPrize,
    'valorAcumuladoProximoConcurso': 4200000.0,
  };
}

/// Gera resposta JSON compatível com a API de Releases do GitHub.
Map<String, dynamic> mockGitHubReleaseJson({
  String tagName = 'v1.2.0',
  String name = 'Release 1.2.0',
  String body = 'Melhorias gerais',
  String htmlUrl = 'https://example.com/releases/v1.2.0',
  String apkName = 'mega-sena-1.2.0-release.apk',
  String apkDownloadUrl = 'https://example.com/mega-sena-1.2.0-release.apk',
  int apkSize = 123456,
}) {
  return {
    'tag_name': tagName,
    'name': name,
    'body': body,
    'html_url': htmlUrl,
    'assets': [
      {
        'name': apkName,
        'browser_download_url': apkDownloadUrl,
        'size': apkSize,
      },
    ],
  };
}

http.Response _jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Cria um [MockClient] padrão para [LotteryApiService] cobrindo Mega-Sena, Lotofácil e Quina.
MockClient createDefaultE2eLotteryMockClient({
  Future<http.Response> Function(http.Request request)? handler,
}) {
  return MockClient((request) async {
    if (handler != null) {
      return handler(request);
    }
    final path = request.url.path.toLowerCase();
    if (path.contains('lotofacil')) {
      return _jsonResponse(mockCaixaLotofacilJson());
    }
    if (path.contains('quina')) {
      return _jsonResponse(mockCaixaQuinaJson());
    }
    return _jsonResponse(mockCaixaMegaSenaJson());
  });
}

/// Cria um [MockClient] padrão para [AppUpdateService] retornando a release informada.
MockClient createDefaultE2eUpdateMockClient({
  Map<String, dynamic>? releaseJson,
  List<Map<String, dynamic>>? releasesJson,
  int statusCode = 200,
  Future<http.Response> Function(http.Request request)? handler,
}) {
  return MockClient((request) async {
    if (handler != null) {
      return handler(request);
    }
    if (statusCode != 200) {
      return http.Response('Error', statusCode);
    }
    return _jsonResponse(releasesJson ?? [releaseJson ?? mockGitHubReleaseJson()]);
  });
}

/// Harness reutilizável para testes de integração/E2E de [MegaSenaApp].
class E2eTestHarness {
  E2eTestHarness({
    AppDatabase? db,
    MockClient? lotteryClient,
    MockClient? updateClient,
    E2eFakeAndroidUpdatePlatform? androidPlatform,
    E2eFakeFilePickerService? filePickerService,
  }) : db = db ?? AppDatabase.forTesting(NativeDatabase.memory()),
       androidPlatform = androidPlatform ?? E2eFakeAndroidUpdatePlatform(),
       filePickerService = filePickerService ?? E2eFakeFilePickerService() {
    apiService = LotteryApiService(
      client: lotteryClient ?? createDefaultE2eLotteryMockClient(),
    );
    updateService = AppUpdateService(
      client: updateClient ?? createDefaultE2eUpdateMockClient(),
      platform: this.androidPlatform,
    );
  }

  final AppDatabase db;
  late final LotteryApiService apiService;
  late final AppUpdateService updateService;
  final E2eFakeAndroidUpdatePlatform androidPlatform;
  final E2eFakeFilePickerService filePickerService;

  /// Constrói o widget raiz [MegaSenaApp] com todas as dependências falsas injetadas.
  Widget buildApp({bool autoCheckUpdatesOnStart = false}) {
    return MegaSenaApp(
      database: db,
      apiService: apiService,
      appUpdateService: updateService,
      filePickerService: filePickerService,
      autoCheckUpdatesOnStart: autoCheckUpdatesOnStart,
    );
  }

  /// Desmonta estritamente o [MegaSenaApp] antes de fechar serviços e banco de dados.
  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    updateService.close();
    apiService.close();
    await db.close();
  }
}
