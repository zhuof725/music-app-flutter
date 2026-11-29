import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/charts_service.dart';
import '../services/player_controller.dart';
import '../widgets/cover.dart';
import 'player_screen.dart';

/// 发现页:榜单列表(Apple Music 的"浏览"式排布)
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final ChartsService _charts = ChartsService();
  List<Playlist> _lists = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final lists = await _charts.load();
    if (!mounted) return;
    setState(() {
      _lists = lists;
      _loading = false;
    });
  }

  Future<void> _play(Playlist list, Song song) async {
    await PlayerController.instance
        .playSong(song, queue: list.songs, index: list.songs.indexOf(song));
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 200),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Text(
                '发现',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ),
            if (_loading)
              const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
            else
              for (final list in _lists) _ChartSection(list: list, onPlay: _play),
          ],
        ),
      ),
    );
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({required this.list, required this.onPlay});

  final Playlist list;
  final Future<void> Function(Playlist, Song) onPlay;

  @override
  Widget build(BuildContext context) {
    final songs = list.songs.take(4).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Cover(url: list.songs.first.coverUrl, size: 64, radius: 10),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        list.title,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        list.subtitle,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF8A8A8E)),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onPlay(list, list.songs.first),
                  child: const Text('播放'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < songs.length; i++)
            InkWell(
              onTap: () => onPlay(list, songs[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(fontSize: 14, color: Color(0xFFB0B0B5)),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        songs[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      songs[i].artist,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF8A8A8E)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
