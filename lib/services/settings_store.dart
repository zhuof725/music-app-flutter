import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/song.dart';

/// 用户偏好:音质、收藏、最近播放。落一个 JSON 文件,够用且没有额外依赖。
class SettingsStore extends ChangeNotifier {
  SettingsStore._();

  static final SettingsStore instance = SettingsStore._();

  static const List<String> qualities = ['lossless', 'high', 'standard'];

  String _quality = 'high';
  List<Song> _favorites = [];
  List<Song> _recent = [];
  File? _file;

  String get quality => _quality;

  List<Song> get favorites => List.unmodifiable(_favorites);

  List<Song> get recent => List.unmodifiable(_recent);

  String get qualityLabel => switch (_quality) {
        'lossless' => '无损',
        'high' => '高品质',
        _ => '标准',
      };

  /// 传给音源的码率标记
  String get qualityCode => switch (_quality) {
        'lossless' => 'flac',
        'high' => '320k',
        _ => '128k',
      };

  Future<void> load() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      _file = File('${docs.path}${Platform.pathSeparator}settings.json');
      if (!await _file!.exists()) return;
      final raw = jsonDecode(await _file!.readAsString());
      if (raw is! Map) return;

      final quality = raw['quality'];
      if (quality is String && qualities.contains(quality)) _quality = quality;
      _favorites = _readList(raw['favorites']);
      _recent = _readList(raw['recent']);
    } catch (_) {
      // 配置坏了就用默认值,不阻塞启动
    }
  }

  List<Song> _readList(Object? raw) {
    if (raw is! List) return [];
    return raw.map(Song.fromJson).whereType<Song>().toList();
  }

  Future<void> _save() async {
    final file = _file;
    if (file == null) return;
    try {
      await file.writeAsString(
        jsonEncode({
          'quality': _quality,
          'favorites': _favorites.map((s) => s.toJson()).toList(),
          'recent': _recent.map((s) => s.toJson()).toList(),
        }),
        flush: true,
      );
    } catch (_) {
      // 写失败不影响当前会话
    }
  }

  Future<void> setQuality(String value) async {
    if (!qualities.contains(value) || value == _quality) return;
    _quality = value;
    notifyListeners();
    await _save();
  }

  bool isFavorite(Song song) => _favorites.any((s) => s.id == song.id);

  Future<void> toggleFavorite(Song song) async {
    if (isFavorite(song)) {
      _favorites = _favorites.where((s) => s.id != song.id).toList();
    } else {
      _favorites = [song, ..._favorites].take(200).toList();
    }
    notifyListeners();
    await _save();
  }

  Future<void> pushRecent(Song song) async {
    _recent = [song, ..._recent.where((s) => s.id != song.id)].take(50).toList();
    notifyListeners();
    await _save();
  }
}
