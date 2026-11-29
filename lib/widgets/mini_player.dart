import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import '../services/player_controller.dart';
import '../services/settings_store.dart';
import 'cover.dart';
import 'glass.dart';

/// 悬浮迷你播放条:封面 + 标题 + 上一首/播放/下一首
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final controller = PlayerController.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([controller, SettingsStore.instance]),
      builder: (context, _) {
        final song = controller.current;
        if (song == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: GlassBox(
            radius: 28,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Cover(url: song.coverUrl, size: 42, radius: 8),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111114),
                            ),
                          ),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6C6C70),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: controller.previous,
                      icon: const Icon(Icons.skip_previous),
                      color: const Color(0xFF111114),
                      iconSize: 24,
                    ),
                    StreamBuilder<PlayerState>(
                      stream: controller.stateStream,
                      builder: (context, snapshot) {
                        final state = snapshot.data;
                        final playing = state?.playing == true &&
                            state?.processingState != ProcessingState.completed;
                        return IconButton(
                          onPressed: controller.toggle,
                          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                          color: const Color(0xFF111114),
                          iconSize: 28,
                        );
                      },
                    ),
                    IconButton(
                      onPressed: controller.next,
                      icon: const Icon(Icons.skip_next),
                      color: const Color(0xFF111114),
                      iconSize: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 悬浮底栏:三个标签 + 独立的搜索圆钮
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onSearch,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onSearch;

  static const _items = [
    (Icons.home_filled, Icons.home_outlined, '首页'),
    (Icons.explore, Icons.explore_outlined, '发现'),
    (Icons.library_music, Icons.library_music_outlined, '媒体库'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: GlassBox(
              radius: 33,
              child: SizedBox(
                height: 66,
                child: Row(
                  children: List.generate(_items.length, (i) {
                    final selected = i == index;
                    final item = _items[i];
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? item.$1 : item.$2,
                              size: 24,
                              color: selected
                                  ? const Color(0xFFE5484D)
                                  : const Color(0xFF1C1C1E),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.$3,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                color: selected
                                    ? const Color(0xFFE5484D)
                                    : const Color(0xFF1C1C1E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onSearch,
            child: GlassBox(
              radius: 33,
              child: const SizedBox(
                width: 66,
                height: 66,
                child: Icon(Icons.search, size: 26, color: Color(0xFF1C1C1E)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 列表里的一首歌
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    this.onTap,
    this.trailing,
    this.showCover = true,
  });

  final Song song;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (showCover) ...[
              Cover(url: song.coverUrl, size: 52, radius: 8),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111114),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF8A8A8E)),
                  ),
                ],
              ),
            ),
            if (song.duration != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  formatDuration(song.duration!),
                  style: const TextStyle(fontSize: 13, color: Color(0xFF8A8A8E)),
                ),
              ),
            trailing ?? const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

String formatDuration(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
