import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/charts_service.dart';
import '../services/player_controller.dart';
import '../services/settings_store.dart';
import '../widgets/cover.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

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
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final lists = await _charts.load();
    if (!mounted) return;
    setState(() {
      _lists = lists;
      _loading = false;
      if (lists.isEmpty) _error = '榜单加载失败,下拉重试';
    });
  }

  Future<void> _playSong(Song song, List<Song> queue) async {
    final index = queue.indexOf(song);
    await PlayerController.instance.playSong(song, queue: queue, index: index);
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
          padding: const EdgeInsets.only(bottom: 190),
          children: [
            _buildTopBar(),
            const SizedBox(height: 18),
            if (_loading)
              const SizedBox(
                height: 208,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SizedBox(
                height: 208,
                child: Center(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFF8A8A8E)),
                  ),
                ),
              )
            else
              _buildCarousel(),
            const SizedBox(height: 26),
            if (_lists.isNotEmpty) ...[
              _SectionHeader(title: '为你选的歌', onMore: () {}),
              _buildPicks(),
              const SizedBox(height: 26),
              _SectionHeader(title: '精选歌单', onMore: () {}),
              _buildPlaylistGrid(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 4)),
              ],
            ),
            child: const Icon(Icons.music_note, color: Color(0xFF3DBE6B)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: widget.onSearchTap,
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F2F4),
                  borderRadius: BorderRadius.circular(23),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, color: Color(0xFF8A8A8E), size: 20),
                    SizedBox(width: 8),
                    Text('搜索', style: TextStyle(color: Color(0xFF8A8A8E), fontSize: 16)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarousel() {
    final width = MediaQuery.sizeOf(context).width * 0.64;
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _lists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _ChartCard(
          playlist: _lists[i],
          width: width,
          onTap: () => _playSong(_lists[i].songs.first, _lists[i].songs),
        ),
      ),
    );
  }

  Widget _buildPicks() {
    final songs = _lists.first.songs.take(4).toList();
    return Column(
      children: [
        for (final song in songs)
          SongTile(
            song: song,
            onTap: () => _playSong(song, _lists.first.songs),
            trailing: _FavoriteButton(song: song),
          ),
      ],
    );
  }

  Widget _buildPlaylistGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _lists.length && i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _playSong(_lists[i].songs.first, _lists[i].songs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Cover(
                        url: _lists[i].songs.first.coverUrl,
                        size: double.infinity,
                        radius: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _lists[i].title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111114),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _lists[i].subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF8A8A8E)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onMore});

  final String title;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 6),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111114),
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onMore,
            icon: const Icon(Icons.chevron_right, color: Color(0xFFB0B0B5)),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.playlist,
    required this.width,
    required this.onTap,
  });

  final Playlist playlist;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final covers = [...playlist.covers];
    while (covers.length < 4) {
      covers.add('');
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: width,
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: _Tile(url: covers[0])),
                        Expanded(child: _Tile(url: covers[1])),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: _Tile(url: covers[2])),
                        Expanded(child: _Tile(url: covers[3])),
                      ],
                    ),
                  ),
                ],
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x99000000), Color(0x33000000), Color(0xCC000000)],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Text(
                  playlist.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 60,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.songs.first.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xE6FFFFFF),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      playlist.songs.first.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Color(0xB3FFFFFF)),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.black, size: 22),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const ColoredBox(color: Color(0xFF2C2C2E));
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF2C2C2E)),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.song});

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
