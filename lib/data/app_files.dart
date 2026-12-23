import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// A text file chosen by the user.
class PickedTextFile {
  const PickedTextFile({required this.name, required this.content});

  final String name;
  final String content;
}

/// Thin device boundary for picking and sharing files. Screens depend on this
/// instead of plugins directly so imports, backups and Taste DNA sharing are
/// testable without platform channels.
class AppFiles {
  const AppFiles();

  /// Opens the system file picker filtered to [extensions] and returns the
  /// decoded UTF-8 content, or `null` when the user cancels.
  Future<PickedTextFile?> pickTextFile({
    required List<String> extensions,
    String? dialogTitle,
  }) async {
    final file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedTextFile(
      name: file.name,
      content: utf8.decode(bytes, allowMalformed: true),
    );
  }

  /// Writes [content] to a temporary file and opens the Android share sheet.
  Future<void> shareText({
    required String fileName,
    required String content,
    required String mimeType,
    String? text,
  }) {
    return shareBytes(
      fileName: fileName,
      bytes: utf8.encode(content),
      mimeType: mimeType,
      text: text,
    );
  }

  /// Writes [bytes] to a temporary file and opens the Android share sheet.
  Future<void> shareBytes({
    required String fileName,
    required List<int> bytes,
    required String mimeType,
    String? text,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: mimeType, name: fileName)],
        fileNameOverrides: <String>[fileName],
        text: text,
        subject: fileName,
      ),
    );
  }
}
