import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class SourceInfo {
  const SourceInfo({
    required this.id,
    required this.name,
    required this.version,
    required this.file,
    required this.enabled,
  });

  final String id;
  final String name;
  final String version;
  final String file;
  final bool enabled;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'version': version,
        'file': file,
        'enabled': enabled,
      };

  static SourceInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final file = raw['file'];
    if (id is! String || file is! String) return null;
    return SourceInfo(
      id: id,
      name: raw['name'] is String ? raw['name'] as String : '未命名音源',
      version: raw['version'] is String ? raw['version'] as String : '',
      file: file,
      enabled: raw['enabled'] == true,
    );
  }

  SourceInfo copyWith({bool? enabled}) => SourceInfo(
        id: id,
        name: name,
        version: version,
        file: file,
        enabled: enabled ?? this.enabled,
      );
}

/// 洛雪音源文件管理:导入 .js、启用/停用、删除。
/// 同一时间只启用一个,避免多个脚本抢同一批 request 事件。
class SourceStore extends ChangeNotifier {
  SourceStore._();

  static final SourceStore instance = SourceStore._();

  final List<SourceInfo> _items = [];
  Directory? _dir;

  List<SourceInfo> get items => List.unmodifiable(_items);

  SourceInfo? get active {
    for (final item in _items) {
      if (item.enabled) return item;
    }
    return null;
  }

  Future<Directory> _ensureDir() async {
    final cached = _dir;
    if (cached != null && await cached.exists()) return cached;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}sources');
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    return dir;
  }

  File _index(Directory dir) =>
      File('${dir.path}${Platform.pathSeparator}sources.json');

  Future<void> load() async {
    try {
      final dir = await _ensureDir();
      final index = _index(dir);
      if (!await index.exists()) return;
      final raw = jsonDecode(await index.readAsString());
      if (raw is! List) return;
      _items
        ..clear()
        ..addAll(raw.map(SourceInfo.fromJson).whereType<SourceInfo>());
    } catch (_) {
      // 清单坏了就当没有音源
    }
  }

  Future<void> _saveIndex() async {
    final dir = await _ensureDir();
    await _index(dir).writeAsString(
      jsonEncode(_items.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }

  /// 选择并导入一个 .js 音源,返回提示文案
  Future<String?> importFromPicker() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['js'],
    );
    if (picked.isEmpty) return null;

    final path = picked.first.path;
    if (path == null || path.isEmpty) return '无法读取所选文件';

    final code = await File(path).readAsString();
    if (!code.contains('EVENT_NAMES') || !code.contains('musicUrl')) {
      return '这不是洛雪音源脚本';
    }

    final dir = await _ensureDir();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final fileName = '$id.js';
    await File('${dir.path}${Platform.pathSeparator}$fileName')
        .writeAsString(code, flush: true);

    _items.insert(
      0,
      SourceInfo(
        id: id,
        name: _meta(code, 'name') ?? '未命名音源',
        version: _meta(code, 'version') ?? '',
        file: fileName,
        // 导入即启用
        enabled: true,
      ),
    );
    _normalize();
    await _saveIndex();
    notifyListeners();
    return null;
  }

  Future<void> setEnabled(String id, bool enabled) async {
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      _items[i] = item.copyWith(enabled: item.id == id ? enabled : false);
    }
    await _saveIndex();
    notifyListeners();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((e) => e.id == id);
    await _saveIndex();
    notifyListeners();
  }

  /// 读取当前启用音源的脚本内容
  Future<String?> activeCode() async {
    final item = active;
    if (item == null) return null;
    final dir = await _ensureDir();
    final file = File('${dir.path}${Platform.pathSeparator}${item.file}');
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  void _normalize() {
    var seenEnabled = false;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.enabled) {
        if (seenEnabled) {
          _items[i] = item.copyWith(enabled: false);
        } else {
          seenEnabled = true;
        }
      }
    }
    if (!seenEnabled && _items.isNotEmpty) {
      _items[0] = _items[0].copyWith(enabled: true);
    }
  }

  String? _meta(String code, String key) {
    final match = RegExp('@$key\\s+([^\\r\\n*]+)').firstMatch(code);
    return match?.group(1)?.trim();
  }
}
