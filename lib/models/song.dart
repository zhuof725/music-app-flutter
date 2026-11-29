/// 一首歌:可能来自本地文件,也可能来自在线音源。
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.coverUrl,
    this.duration,
    this.platform = 'local',
    this.songId = '',
    this.localPath,
    this.extra = const {},
  });

  /// 全局唯一键,收藏/最近播放里用它去重
  final String id;
  final String title;
  final String artist;
  final String album;
  final String? coverUrl;
  final Duration? duration;

  /// 音源平台:local / kw / kg / tx / wy / mg / qs
  final String platform;

  /// 平台内 ID(酷狗是 hash,其余多为 songmid/id)
  final String songId;

  /// 本地文件的绝对路径
  final String? localPath;

  /// 平台额外字段,原样透传给音源
  final Map<String, dynamic> extra;

  bool get isLocal => localPath != null;

  /// 交给洛雪音源的 musicInfo。音源取 hash ?? songmid ?? id,
  /// 三个都填成同一个值,兼容不同平台的取法。
  Map<String, dynamic> toMusicInfo() => {
        'name': title,
        'singer': artist,
        'songmid': songId,
        'hash': songId,
        'id': songId,
        'albumName': album,
        'interval': duration?.inSeconds.toString() ?? '',
        'img': coverUrl ?? '',
        ...extra,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'coverUrl': coverUrl,
        'duration': duration?.inMilliseconds,
        'platform': platform,
        'songId': songId,
        'localPath': localPath,
        'extra': extra,
      };

  static Song? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final title = raw['title'];
    if (id is! String || title is! String || title.isEmpty) return null;
    final ms = raw['duration'];
    final extra = raw['extra'];
    return Song(
      id: id,
      title: title,
      artist: raw['artist'] is String ? raw['artist'] as String : '',
      album: raw['album'] is String ? raw['album'] as String : '',
      coverUrl: raw['coverUrl'] as String?,
      duration: ms is int ? Duration(milliseconds: ms) : null,
      platform: raw['platform'] is String ? raw['platform'] as String : 'local',
      songId: raw['songId'] is String ? raw['songId'] as String : '',
      localPath: raw['localPath'] as String?,
      extra: extra is Map ? Map<String, dynamic>.from(extra) : const {},
    );
  }
}

class Playlist {
  const Playlist({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.songs,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<Song> songs;

  List<String> get covers => songs
      .map((s) => s.coverUrl)
      .whereType<String>()
      .where((u) => u.isNotEmpty)
      .take(4)
      .toList();
}
