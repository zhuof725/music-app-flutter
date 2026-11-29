import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/charts_service.dart';
import '../services/player_controller.dart';
import '../services/settings_store.dart';
import '../widgets/cover.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

/// 首页:大标题 + 右上角胶囊 + 问候语 + 两张推荐大卡 + 横滑歌单
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSearchTap});

  final VoidCallback onSearchTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 6) return '夜深了';
    if (hour < 12) return '早上好';
    if (hour < 18) return '下午好';
    return '晚上好';
  }

  Future<void> _play(Song song, List<Song> queue) async {
    await PlayerController.instance
        .playSong(song, queue: queue, index: queue.indexOf(song));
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
            _header(),
            const SizedBox(height: 26),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _greeting,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111114),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
            else
              _featureCards(),
            const SizedBox(height: 30),
            if (_lists.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '推荐歌单',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 14),
              _playlistRow(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            '首页',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: Color(0xFF111114),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: widget.onSearchTap,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE6E6EA)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  const Icon(Icons.queue_music, size: 22, color: Color(0xFF1C1C1E)),
                  const SizedBox(width: 10),
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFB9C4E8),
                    child: Text('想', style: TextStyle(fontSize: 13, color: Colors.white)),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureCards() {
    if (_lists.isEmpty) {
      return const SizedBox(
        height: 300,
        child: Center(
          child: Text('榜单加载失败,下拉重试', style: TextStyle(color: Color(0xFF8A8A8E))),
        ),
      );
    }

    final cards = <_FeatureCardData>[
      _FeatureCardData(
        icon: Icons.calendar_today,
        label: '每日推荐',
        title: '今日限定好歌推荐',
        playlist: _lists.first,
      ),
      if (_lists.length > 1)
        _FeatureCardData(
          icon: Icons.favorite,
          label: '心动模式',
          title: '红心歌曲和相似推荐',
          playlist: _lists[1],
        ),
    ];

    final width = MediaQuery.sizeOf(context).width * 0.56;
    return SizedBox(
      height: 340,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final data = cards[i];
          return GestureDetector(
            onTap: () => _play(data.playlist.songs.first, data.playlist.songs),
            child: SizedBox(
              width: width,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Cover(url: data.playlist.songs.first.coverUrl, size: width, radius: 0),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x66000000), Color(0xF2000000)],
                          stops: [0.35, 0.62, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(data.icon, size: 15, color: Colors.white70),
                              const SizedBox(width: 6),
                              Text(
                                data.label,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xCCFFFFFF),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            data.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _playlistRow() {
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _lists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final list = _lists[i];
          return GestureDetector(
            onTap: () => _play(list.songs.first, list.songs),
            child: SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Cover(url: list.songs.first.coverUrl, size: 150, radius: 14),
                  const SizedBox(height: 8),
                  Text(
                    list.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111114),
                    ),
                  ),
                  Text(
                    '${list.songs.length} 首 · ${list.subtitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF8A8A8E)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FeatureCardData {
  const _FeatureCardData({
    required this.icon,
    required this.label,
    required this.title,
    required this.playlist,
  });

  final IconData icon;
  final String label;
  final String title;
  final Playlist playlist;
}

/// 收藏按钮,首页列表复用
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: SettingsStore.instance,
      builder: (context, _) {
        final liked = SettingsStore.instance.isFavorite(song);
        return IconButton(
          onPressed: () => SettingsStore.instance.toggleFavorite(song),
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? const Color(0xFFE5484D) : const Color(0xFFB0B0B5),
          ),
        );
      },
    );
  }
}

/// 供其它页面复用的歌曲行(带封面与时长)
class HomeSongTile extends StatelessWidget {
  const HomeSongTile({super.key, required this.song, this.onTap});

  final Song song;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SongTile(song: song, onTap: onTap, trailing: FavoriteButton(song: song));
  }
}
