import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/song.dart';

/// 首页榜单。数据来自公开的网易云歌单接口,只做展示和发现;
/// 播放仍然走音源(用返回的 wy id)。
class ChartsService {
  static const Map<String, ({String title, String subtitle})> _charts = {
    '3778678': (title: '每日 30 首', subtitle: '热歌每天更新'),
    '3779629': (title: '新歌榜', subtitle: '最新上架'),
    '19723756': (title: '飙升榜', subtitle: '热度上升最快'),
  };

  static const _headers = {
    'Referer': 'https://music.163.com',
    'User-Agent':
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15',
  };

  Future<List<Playlist>> load() async {
    final lists = await Future.wait(
      _charts.entries.map((e) => _fetchOne(e.key, e.value.title, e.value.subtitle, 30)),
    );
    return lists.whereType<Playlist>().toList();
  }

  Future<Playlist?> _fetchOne(
    String id,
    String title,
    String subtitle,
    int limit,
  ) async {
    final uri = Uri.parse(
      'https://music.163.com/api/v3/playlist/detail?id=$id&n=$limit&s=8',
    );
    try {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;

      final body = jsonDecode(response.body);
      final playlist = body is Map ? body['playlist'] : null;
      final tracks = playlist is Map ? playlist['tracks'] : null;
      if (tracks is! List) return null;

      final songs = tracks
          .map(_toSong)
          .whereType<Song>()
          .take(limit)
          .toList(growable: false);
      if (songs.isEmpty) return null;

      return Playlist(
        id: id,
        title: title,
        subtitle: subtitle,
        songs: songs,
      );
    } catch (_) {
      return null;
    }
  }

  Song? _toSong(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! int || name is! String) return null;

    final artists = raw['ar'];
    final artist = artists is List && artists.isNotEmpty
        ? (artists.first is Map ? artists.first['name'] : null)
        : null;

    final album = raw['al'];
    final albumName = album is Map ? album['name'] : null;
    final picUrl = album is Map ? album['picUrl'] : null;
    final dt = raw['dt'];

    return Song(
      id: 'wy:$id',
      title: name,
      artist: artist is String ? artist : '',
      album: albumName is String ? albumName : '',
      coverUrl: picUrl is String && picUrl.isNotEmpty
          ? picUrl.replaceFirst('http://', 'https://')
          : null,
      duration: dt is int ? Duration(milliseconds: dt) : null,
      platform: 'wy',
      songId: '$id',
    );
  }
}
