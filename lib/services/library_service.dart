import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/track.dart';

/// 系统选择器返回的待导入文件
class PickedAudio {
  const PickedAudio({required this.name, required this.path});

  final String name;
  final String path;
}

class ImportOutcome {
  const ImportOutcome({required this.added, required this.failed});

  final List<Track> added;
  final int failed;
}

/// 曲库:<文档目录>/audio 下放音频,library.json 存清单。
///
/// 清单损坏或丢失时回退到扫描目录,所以不会因为一次写失败就丢曲库。
class LibraryService {
  Directory? _cachedDir;

  Future<Directory> _ensureDir() async {
    final cached = _cachedDir;
    if (cached != null && await cached.exists()) return cached;

    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cachedDir = dir;
    return dir;
  }

  String _pathOf(Directory dir, String fileName) =>
      '${dir.path}${Platform.pathSeparator}$fileName';

  String _indexPath(Directory dir) => _pathOf(dir, 'library.json');

  /// 曲目的绝对路径,播放时用
  Future<String> pathFor(Track track) async {
    final dir = await _ensureDir();
    return _pathOf(dir, track.fileName);
  }

  Future<List<Track>> load() async {
    final dir = await _ensureDir();
    final index = File(_indexPath(dir));

    if (!await index.exists()) return _rebuild(dir);

    List<Track>? parsed;
    try {
      final raw = jsonDecode(await index.readAsString());
      if (raw is List) {
        parsed = raw.map(Track.fromJson).whereType<Track>().toList();
      }
    } catch (_) {
      parsed = null;
    }
    if (parsed == null) return _rebuild(dir);

    // 清单里可能有已被删除或清空的文件,逐条校验
    final alive = <Track>[];
    for (final track in parsed) {
      final file = File(_pathOf(dir, track.fileName));
      try {
        if (await file.exists() && await file.length() > 0) alive.add(track);
      } catch (_) {
        // 忽略读不到的文件
      }
    }
    alive.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return alive;
  }

  Future<List<Track>> _rebuild(Directory dir) async {
    final rebuilt = <Track>[];
    try {
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name == 'library.json' || !isSafeFileName(name) || !hasAudioExtension(name)) {
          continue;
        }
        int modified = 0;
        try {
          if (await entity.length() == 0) continue;
          modified = (await entity.stat()).modified.millisecondsSinceEpoch;
        } catch (_) {
          continue;
        }
        rebuilt.add(Track(
          fileName: name,
          title: titleFromFileName(name),
          addedAt: modified,
        ));
      }
    } catch (_) {
      // 目录读不了就返回空库
    }
    rebuilt.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return rebuilt;
  }

  Future<void> save(List<Track> tracks) async {
    final dir = await _ensureDir();
    final index = File(_indexPath(dir));
    final temp = File('${index.path}.tmp');
    await temp.writeAsString(
      jsonEncode(tracks.map((t) => t.toJson()).toList()),
      flush: true,
    );
    if (await index.exists()) await index.delete();
    await temp.rename(index.path);
  }

  /// 打开系统选择器并导入,返回成功导入的数量
  Future<int> pickAndImport() async {
    final files = await FilePicker.pickFiles(type: FileType.audio);
    if (files.isEmpty) return 0;

    final picks = <PickedAudio>[];
    for (final file in files) {
      final path = file.path;
      if (path != null && path.isNotEmpty) {
        picks.add(PickedAudio(name: file.name, path: path));
      }
    }
    if (picks.isEmpty) return 0;

    final outcome = await importFiles(picks);
    if (outcome.added.isNotEmpty) {
      final existing = await load();
      await save([...outcome.added, ...existing]);
    }
    return outcome.added.length;
  }

  Future<ImportOutcome> importFiles(List<PickedAudio> files) async {
    final dir = await _ensureDir();
    final added = <Track>[];
    var failed = 0;
    final random = Random();

    for (final pick in files) {
      final ext = extensionOf(pick.name) ?? 'mp3';
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final suffix = random.nextInt(1 << 32).toRadixString(36);
      final fileName = '$stamp-$suffix.$ext';
      final target = File(_pathOf(dir, fileName));

      try {
        await File(pick.path).copy(target.path);
        if (!await target.exists() || await target.length() == 0) {
          throw FileSystemException('音频文件为空', target.path);
        }
        added.add(Track(
          fileName: fileName,
          title: titleFromFileName(pick.name),
          addedAt: DateTime.now().millisecondsSinceEpoch,
        ));
      } catch (_) {
        failed += 1;
        try {
          if (await target.exists()) await target.delete();
        } catch (_) {
          // 清理失败不影响其它文件
        }
      }
    }

    return ImportOutcome(added: added, failed: failed);
  }
}
