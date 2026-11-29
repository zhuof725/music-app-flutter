import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/song.dart';

/// 在线搜索。洛雪音源只负责"给我播放地址",不提供搜索,
/// 所以搜索走酷狗的公开接口,拿到 hash 后交给音源换直链。
class SearchService {
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile',
  };

  Future<List<Song>> search(String keyword, {int limit = 30}) async {
    final text = keyword.trim();
    if (text.isEmpty) return const [];

    final uri = Uri.parse(
      'http://mobilecdn.kugou.com/api/v3/search/song'
      '?format=json&keyword=${Uri.encodeQueryComponent(text)}'
      '&page=1&pagesize=$limit',
    );

    try {
      final response =
          await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return const [];

      final body = jsonDecode(utf8.decode(response.bodyBytes));
      final data = body is Map ? body['data'] : null;
      final infos = data is Map ? data['info'] : null;
      if (infos is! List) return const [];

      final songs = <Song>[];
      for (final raw in infos) {
        final song = _toSong(raw);
        if (song != null) songs.add(song);
      }
      return songs;
    } catch (_) {
      return const [];
    }
  }

  Song? _toSong(Object? raw) {
    if (raw is! Map) return null;
    final hash = raw['hash'];
    final name = raw['songname'];
    if (hash is! String || hash.isEmpty || name is! String || name.isEmpty) {
      return null;
    }
    final singer = raw['singername'];
    final albumId = raw['album_id'];
    final duration = raw['duration'];
    final albumName = raw['album_name'];

    return Song(
      id: 'kg:$hash',
      title: _unescape(name),
      artist: singer is String ? _unescape(singer) : '',
      album: albumName is String ? _unescape(albumName) : '',
      duration: duration is int && duration > 0
          ? Duration(seconds: duration)
          : null,
      platform: 'kg',
      songId: hash,
      extra: albumId == null ? const {} : {'album_id': '$albumId'},
    );
  }

  /// 酷狗返回的标题里带 <em> 高亮和 HTML 实体
  String _unescape(String value) => value
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}
