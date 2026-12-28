import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'export_result.dart';

Future<ExportResult> exportFile({
  required String name,
  required List<int> bytes,
  required String mimeType,
}) async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/$name');
  await file.writeAsBytes(bytes, flush: true);

  try {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
    return ExportResult(completed: true, path: file.path);
  } on MissingPluginException {
    return ExportResult(completed: true, path: file.path);
  } on Exception {
    return ExportResult(completed: true, path: file.path);
  }
}
