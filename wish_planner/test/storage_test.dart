import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:wish_planner/state/storage.dart';

class _FakePaths extends PathProviderPlatform {
  _FakePaths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
}

void main() {
  test(
    'file storage writes, reads, keeps images and clears only its own files',
    () async {
      final tmp = await Directory.systemTemp.createTemp('wish_planner_test');
      addTearDown(() => tmp.delete(recursive: true));
      PathProviderPlatform.instance = _FakePaths(tmp.path);

      final s = FileStorage();
      expect(await s.read(), isNull);
      await s.write('{"a":1}');
      expect(await s.read(), '{"a":1}');

      final picked = File('${tmp.path}/picked.jpg')..writeAsStringSync('img');
      final kept = await s.keepImage(picked.path, 'portrait_character');
      expect(kept, isNotNull);
      expect(File(kept!).readAsStringSync(), 'img');

      final other = File('${tmp.path}/not_ours.txt')..writeAsStringSync('x');
      await s.clear();
      expect(await s.read(), isNull);
      expect(File(kept).existsSync(), isFalse);
      expect(other.existsSync(), isTrue);
    },
  );
}
