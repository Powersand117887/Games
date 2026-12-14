import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Where the app keeps its data. Everything stays on the device.
abstract class Storage {
  Future<String?> read();
  Future<void> write(String json);

  /// Copies a picked image into app storage and returns its new path.
  Future<String?> keepImage(String sourcePath, String name);
  Future<void> deleteFile(String path);
  Future<void> clear();
}

/// Stores data as a JSON file in the app's private folder.
class FileStorage implements Storage {
  Directory? _dir;

  Future<Directory> _folder() async =>
      _dir ??= await getApplicationSupportDirectory();

  Future<File> _dataFile() async => File('${(await _folder()).path}/data.json');

  @override
  Future<String?> read() async {
    try {
      final f = await _dataFile();
      if (!await f.exists()) return null;
      return await f.readAsString();
    } catch (e) {
      debugPrint('Could not read data: $e');
      return null;
    }
  }

  @override
  Future<void> write(String json) async {
    final f = await _dataFile();
    // Write to a temp file first so a crash never leaves half a file.
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename(f.path);
  }

  @override
  Future<String?> keepImage(String sourcePath, String name) async {
    final dir = await _folder();
    final ext = sourcePath.contains('.')
        ? sourcePath.substring(sourcePath.lastIndexOf('.'))
        : '.jpg';
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final dest = File('${dir.path}/${name}_$stamp$ext');
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  @override
  Future<void> deleteFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    final dir = await _folder();
    if (!await dir.exists()) return;
    // Only the files this app writes: data and portraits.
    await for (final e in dir.list()) {
      final name = e.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (e is File &&
          (name.startsWith('data.json') || name.startsWith('portrait_'))) {
        try {
          await e.delete();
        } catch (_) {}
      }
    }
  }
}

/// Keeps data in memory only (tests and previews).
class MemoryStorage implements Storage {
  MemoryStorage([this.data]);
  String? data;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String json) async => data = json;

  @override
  Future<String?> keepImage(String sourcePath, String name) async => null;

  @override
  Future<void> deleteFile(String path) async {}

  @override
  Future<void> clear() async => data = null;
}
