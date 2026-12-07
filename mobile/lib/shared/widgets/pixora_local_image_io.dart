import 'dart:io';

import 'package:flutter/widgets.dart';

ImageProvider<Object>? fileImageProviderFromPath(String path) {
  if (path.isEmpty) return null;
  final file = File(path);
  if (!file.existsSync()) return null;
  return FileImage(file);
}

Future<bool> fileExistsAtPath(String path) async {
  if (path.isEmpty) return false;
  return File(path).exists();
}

Future<int> computeDirectoryBytes(String path) async {
  final dir = Directory(path);
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final entity in dir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      total += await entity.length();
    }
  }
  return total;
}
