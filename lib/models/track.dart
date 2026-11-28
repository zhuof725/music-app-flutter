/// 一首本地曲目。只记录元数据,音频本体在文档目录的 audio/ 下。
class Track {
  const Track({
    required this.fileName,
    required this.title,
    required this.addedAt,
  });

  /// 磁盘文件名,同时作为唯一 id
  final String fileName;

  /// 展示标题
  final String title;

  /// 导入时间(毫秒),越大越新
  final int addedAt;

  String get id => fileName;

  Map<String, dynamic> toJson() => {
        'file': fileName,
        'title': title,
        'addedAt': addedAt,
      };

  static Track? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final file = raw['file'];
    if (file is! String || !isSafeFileName(file) || !hasAudioExtension(file)) {
      return null;
    }
    final title = raw['title'];
    final addedAt = raw['addedAt'];
    return Track(
      fileName: file,
      title: title is String && title.trim().isNotEmpty ? title : file,
      addedAt: addedAt is int ? addedAt : 0,
    );
  }
}

const Set<String> audioExtensions = {
  'mp3', 'm4a', 'm4b', 'aac', 'wav', 'flac',
  'ogg', 'opus', 'wma', 'aif', 'aiff', 'alac', 'caf', 'amr',
};

final RegExp _safeName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,80}$');
final RegExp _extPattern = RegExp(r'\.([A-Za-z0-9]{1,8})$');

/// 只允许安全字符,避免路径穿越和非法文件名
bool isSafeFileName(String name) => _safeName.hasMatch(name);

/// 取小写扩展名;不是受支持的音频类型则返回 null
String? extensionOf(String name) {
  final match = _extPattern.firstMatch(name);
  final ext = match?.group(1)?.toLowerCase();
  if (ext == null || !audioExtensions.contains(ext)) return null;
  return ext;
}

bool hasAudioExtension(String name) => extensionOf(name) != null;

/// 去掉扩展名作为标题
String titleFromFileName(String name) {
  final dot = name.lastIndexOf('.');
  final base = dot > 0 ? name.substring(0, dot) : name;
  final trimmed = base.trim();
  return trimmed.isEmpty ? '未命名音频' : trimmed;
}
