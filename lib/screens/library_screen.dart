import 'package:flutter/material.dart';

import '../models/song.dart';
import '../models/track.dart' show Track;
import '../services/library_service.dart';
import '../services/player_controller.dart';
import '../services/settings_store.dart';
import '../widgets/cover.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';
import 'sources_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 190),
        children: [
          _buildHeader(context),
          const SizedBox(height: 8),
          _Row(
            icon: Icons.queue_music,
            color: const Color(0xFFE5484D),
            label: '播放列表',
            onTap: () => _open(context, const _PlaylistPage()),
          ),
          _Row(
            icon: Icons.mic,
            color: const Color(0xFFE5484D),
            label: '艺人',
            onTap: () => _toast(context, '艺人页还没做'),
          ),
          _Row(
            icon: Icons.album,
            color: const Color(0xFFE5484D),
            label: '专辑',
            onTap: () => _toast(context, '专辑页还没做'),
          ),
          _Row(
            icon: Icons.music_note,
            color: const Color(0xFFE5484D),
            label: '歌曲',
            onTap: () => _open(context, const LocalSongsPage()),
          ),
          const SizedBox(height: 12),
          _Row(
            icon: Icons.extension,
            color: const Color(0xFF3A3A3C),
            label: '音源管理',
            onTap: () => _open(context, const SourcesScreen()),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          const Text(
            '资料库',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111114),
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          _CircleButton(icon: Icons.add, onTap: () => _toast(context, '新建播放列表还没做')),
          const SizedBox(width: 8),
          _CircleButton(icon: Icons.checklist, onTap: () => _toast(context, '排序还没做')),
          const SizedBox(width: 8),
          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFFB9C4E8),
            child: Text('想', style: TextStyle(fontSize: 14, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE2E2E6)),
        ),
        child: Icon(icon, size: 20, color: const Color(0xFF1C1C1E)),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: const TextStyle(fontSize: 17, color: Color(0xFF111114)),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Color(0xFFB0B0B5)),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 52),
          child: Divider(height: 1, color: Color(0xFFEDEDF0)),
        ),
      ],
    );
  }
}

/// 本地导入的歌曲
class LocalSongsPage extends StatefulWidget {
  const LocalSongsPage({super.key});

  @override
  State<LocalSongsPage> createState() => _LocalSongsPageState();
}

class _LocalSongsPageState extends State<LocalSongsPage> {
  final LibraryService _library = LibraryService();
  List<Track> _tracks = const [];
  bool _loading = true;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final tracks = await _library.load();
    if (!mounted) return;
    setState(() {
      _tracks = tracks;
      _loading = false;
    });
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    try {
      final files = await _library.pickAndImport();
      if (files > 0) await _load();
      if (mounted && files > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导入 $files 首')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入失败:$e')));
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _play(Track track) async {
    final path = await _library.pathFor(track);
    final songs = <Song>[];
    for (final t in _tracks) {
      songs.add(Song(
        id: 'local:${t.fileName}',
        title: t.title,
        artist: '本地文件',
        platform: 'local',
        localPath: t.fileName == track.fileName ? path : await _library.pathFor(t),
      ));
    }
    final song = songs.firstWhere((s) => s.id == 'local:${track.fileName}');
    await PlayerController.instance.playSong(song, queue: songs, index: songs.indexOf(song));
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('歌曲'),
        actions: [
          TextButton(
            onPressed: _importing ? null : _import,
            child: Text(_importing ? '导入中' : '导入'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tracks.isEmpty
              ? const Center(
                  child: Text('还没有本地歌曲,点右上角导入', style: TextStyle(color: Color(0xFF8A8A8E))),
                )
              : ListView.builder(
                  itemCount: _tracks.length,
                  itemBuilder: (context, i) {
                    final track = _tracks[i];
                    return ListTile(
                      leading: const Icon(Icons.music_note),
                      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(track.fileName.split('.').last.toUpperCase()),
                      onTap: () => _play(track),
                    );
                  },
                ),
    );
  }
}

/// 收藏 + 最近播放
class _PlaylistPage extends StatelessWidget {
  const _PlaylistPage();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Text('播放列表'),
          bottom: const TabBar(labelColor: Color(0xFF111114), tabs: [Tab(text: '收藏'), Tab(text: '最近播放')]),
        ),
        body: AnimatedBuilder(
          animation: SettingsStore.instance,
          builder: (context, _) {
            final store = SettingsStore.instance;
            return TabBarView(
              children: [
                _songList(store.favorites, '还没有收藏'),
                _songList(store.recent, '还没有播放记录'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _songList(List<Song> songs, String empty) {
    if (songs.isEmpty) {
      return Center(child: Text(empty, style: const TextStyle(color: Color(0xFF8A8A8E))));
    }
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, i) => SongTile(
        song: songs[i],
        onTap: () async {
          await PlayerController.instance.playSong(songs[i], queue: songs, index: i);
        },
      ),
    );
  }
}
