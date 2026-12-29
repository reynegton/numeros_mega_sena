import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Serviço injetável para seleção e salvamento de arquivos de texto via diálogo nativo.
class FilePickerService {
  const FilePickerService();

  /// Codifica [content] em UTF-8 e abre o diálogo nativo para salvar o arquivo.
  ///
  /// Retorna o caminho/URI salvo como [String], ou `null` caso o usuário cancele.
  Future<String?> saveTextFile({
    required String dialogTitle,
    required String fileName,
    required String content,
    required List<String> allowedExtensions,
  }) async {
    final normalizedExtensions = _normalizeExtensions(allowedExtensions);
    final bytes = Uint8List.fromList(utf8.encode(content));
    final extensionsOrNull = normalizedExtensions.isEmpty
        ? null
        : normalizedExtensions;

    final savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: _resolveMimeType(fileName, normalizedExtensions),
      dialogTitle: dialogTitle,
      darwinOptions: DarwinOptions(saveExtensions: extensionsOrNull),
      windowsOptions: WindowsOptions(saveExtensions: extensionsOrNull),
      linuxOptions: LinuxOptions(saveExtensions: extensionsOrNull),
    );
    return savedUri?.toString();
  }

  /// Abre o diálogo nativo para selecionar um arquivo de texto e decodifica seu conteúdo em UTF-8.
  ///
  /// Retorna o conteúdo textual do arquivo, ou `null` caso o usuário cancele.
  Future<String?> pickTextFile({
    required String dialogTitle,
    required List<String> allowedExtensions,
    bool allowMalformed = false,
  }) async {
    final normalizedExtensions = _normalizeExtensions(allowedExtensions);
    final file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: normalizedExtensions.isEmpty ? FileType.any : FileType.custom,
      allowedExtensions: normalizedExtensions.isEmpty
          ? null
          : normalizedExtensions,
    );
    if (file == null) return null;

    final bytes = await file.readAsBytes();
    return utf8.decode(bytes, allowMalformed: allowMalformed);
  }

  List<String> _normalizeExtensions(List<String> extensions) {
    return extensions
        .map((ext) => ext.trim().replaceFirst(RegExp(r'^\.'), '').toLowerCase())
        .where((ext) => ext.isNotEmpty)
        .toList(growable: false);
  }

  String _resolveMimeType(String fileName, List<String> normalizedExtensions) {
    final lowerName = fileName.trim().toLowerCase();
    if (lowerName.endsWith('.json')) {
      return 'application/json';
    }
    if (lowerName.endsWith('.csv')) {
      return 'text/csv';
    }
    if (lowerName.endsWith('.txt')) {
      return 'text/plain';
    }
    if (normalizedExtensions.contains('json')) {
      return 'application/json';
    }
    if (normalizedExtensions.contains('csv')) {
      return 'text/csv';
    }
    if (normalizedExtensions.contains('txt')) {
      return 'text/plain';
    }
    return 'application/octet-stream';
  }
}
