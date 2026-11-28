import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/track.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import 'player_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final LibraryService _library = LibraryService();
  final PlayerService _playerService = PlayerService.instance;

  List<Track> _tracks = const [];
  bool _loading = true;
  bool _importing = false;
  String? _error;
  String? _nowPlaying;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tracks = await _library.load();
      if (!mounted) return;
      setState(() {
        _tracks = tracks;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '曲库读取失败,请重试';
      });
    }
  }

  Future<void> _importTracks() async {
    if (_importing || _loading) return;
    setState(() => _importing = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: true,
      );
      if (result == null || result.files.isEmpty) return;

      final picks = <PickedAudio>[];
      for (final file in result.files) {
        final path = file.path;
        if (path != null && path.isNotEmpty) {
          picks.add(PickedAudio(name: file.name, path: path));
        }
      }
      if (picks.isEmpty) {
        _toast('选中的文件无法读取');
        return;
      }

      final outcome = await _library.importFiles(picks);
      final merged = [...outcome.added, ..._tracks];
      await _library.save(merged);

      if (!mounted) return;
      setState(() => _tracks = merged);

      if (outcome.failed > 0) {
        _toast('已导入 ${outcome.added.length} 首,${outcome.failed} 首失败');
      }
    } catch (e) {
      _toast('导入失败:$e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openTrack(Track track) async {
    try {
      final path = await _library.pathFor(track);
      await _playerService.playFile(path, track.title);
      if (!mounted) return;
      setState(() => _nowPlaying = track.title);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
      );
    } catch (e) {
      _toast('播放失败:$e');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('本地音乐'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _loading ? null : _loadLibrary,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _importing || _loading ? null : _importTracks,
        icon: _importing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(_importing ? '导入中' : '导入歌曲'),
      ),
      body: _buildBody(),
      bottomNavigationBar: _nowPlaying == null
          ? null
          : _MiniPlayer(
              title: _nowPlaying!,
              playerService: _playerService,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
              ),
            ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _loadLibrary, child: const Text('重试')),
          ],
        ),
      );
    }
    if (_tracks.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            '还没有歌曲。\n点右下角「导入歌曲」,从系统文件里选择音频。',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: _tracks.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final track = _tracks[index];
        return ListTile(
          leading: const Icon(Icons.music_note),
          title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            track.fileName.split('.').last.toUpperCase(),
            style: const TextStyle(fontSize: 12),
          ),
          onTap: () => _openTrack(track),
        );
      },
    );
  }
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({
    required this.title,
    required this.playerService,
    required this.onTap,
  });

  final String title;
  final PlayerService playerService;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: InkWell(
        onTap: onTap,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.graphic_eq),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                StreamBuilder<PlayerState>(
                  stream: playerService.player.playerStateStream,
                  builder: (context, snapshot) {
                    final state = snapshot.data;
                    final playing = state?.playing == true &&
                        state?.processingState != ProcessingState.completed;
                    return IconButton(
                      tooltip: playing ? '暂停' : '播放',
                      onPressed: () => playerService.toggle(),
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
