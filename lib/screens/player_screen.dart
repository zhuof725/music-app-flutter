import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../services/player_controller.dart';
import '../services/settings_store.dart';
import '../widgets/cover.dart';
import '../widgets/mini_player.dart' show formatDuration;
import '../widgets/glass.dart';

/// 播放页(参考 MeiloX):
/// 封面铺满做背景 → 大封面卡片 → 标题/艺人 + 收藏 → 进度 + 音质 →
/// 三个大播放键 → 评论/随机/队列 底行
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final PlayerController _controller = PlayerController.instance;
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, SettingsStore.instance]),
      builder: (context, _) {
        final song = _controller.current;
        if (song == null) {
          return const Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Text('还没有在播放的歌曲', style: TextStyle(color: Colors.white70)),
            ),
          );
        }

        final cover = song.coverUrl ?? '';
        return Scaffold(
          backgroundColor: Colors.black,
          extendBodyBehindAppBar: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (cover.isNotEmpty)
                ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 60, sigmaY: 60),
                  child: Image.network(
                    cover,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1B1B22)),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.85),
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      _topBar(context),
                      const SizedBox(height: 8),
                      Expanded(
                        flex: 6,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Cover(url: song.coverUrl, size: double.infinity, radius: 0),
                                  // 封面下半部压暗,标题叠在上面时读得清
                                  const DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Color(0x00000000), Color(0x73000000)],
                                        stops: [0.55, 1],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 18,
                                    right: 18,
                                    bottom: 16,
                                    child: Text(
                                      song.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1.15,
                                        shadows: [
                                          Shadow(color: Color(0x80000000), blurRadius: 12),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _titleRow(song),
                      const SizedBox(height: 16),
                      _progress(),
                      const SizedBox(height: 18),
                      _controls(),
                      const Spacer(),
                      _bottomActions(context),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: _controller.resolving
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                )
              : IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.expand_more, color: Colors.white, size: 28),
                ),
        ),
      ],
    );
  }

  Widget _titleRow(song) {
    final favorite = SettingsStore.instance.isFavorite(song);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, color: Color(0x99FFFFFF)),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => SettingsStore.instance.toggleFavorite(song),
          iconSize: 28,
          icon: Icon(
            favorite ? Icons.star_rounded : Icons.star_border_rounded,
            color: Colors.white,
          ),
        ),
        IconButton(
          onPressed: () => _showMore(context, song),
          iconSize: 26,
          icon: const Icon(Icons.more_horiz, color: Colors.white),
        ),
      ],
    );
  }

  Widget _progress() {
    return StreamBuilder<Duration>(
      stream: _controller.positionStream,
      builder: (context, posSnap) {
        final position = posSnap.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: _controller.durationStream,
          builder: (context, durSnap) {
            final duration = durSnap.data ?? Duration.zero;
            final max = duration.inMilliseconds.toDouble();
            final base = _dragValue ?? position.inMilliseconds.toDouble();
            final value = max <= 0 ? 0.0 : base.clamp(0.0, max).toDouble();

            return Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    activeTrackColor: Colors.white,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: Colors.white,
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: value,
                    max: max <= 0 ? 1.0 : max,
                    onChanged: max <= 0 ? null : (v) => setState(() => _dragValue = v),
                    onChangeEnd: max <= 0
                        ? null
                        : (v) async {
                            await _controller.seek(Duration(milliseconds: v.round()));
                            if (mounted) setState(() => _dragValue = null);
                          },
                  ),
                ),
                Row(
                  children: [
                    Text(
                      formatDuration(Duration(milliseconds: value.round())),
                      style: const TextStyle(fontSize: 13, color: Color(0xB3FFFFFF)),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _showQuality(context),
                      child: GlassBox(
                        radius: 14,
                        blur: 8,
                        tint: const Color(0x26FFFFFF),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.graphic_eq, size: 14, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(
                                SettingsStore.instance.qualityLabel,
                                style: const TextStyle(fontSize: 12, color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '-${formatDuration(duration - Duration(milliseconds: value.round()))}',
                      style: const TextStyle(fontSize: 13, color: Color(0xB3FFFFFF)),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _controls() {
    return StreamBuilder<PlayerState>(
      stream: _controller.stateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final completed = state?.processingState == ProcessingState.completed;
        final playing = state?.playing == true && !completed;
        final loading = state?.processingState == ProcessingState.loading ||
            state?.processingState == ProcessingState.buffering;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 52,
              onPressed: _controller.previous,
              icon: const Icon(Icons.skip_previous, color: Colors.white),
            ),
            const SizedBox(width: 30),
            SizedBox(
              width: 74,
              height: 74,
              child: loading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      ),
                    )
                  : IconButton(
                      iconSize: 70,
                      onPressed: _controller.toggle,
                      icon: Icon(
                        playing ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                      ),
                    ),
            ),
            const SizedBox(width: 30),
            IconButton(
              iconSize: 52,
              onPressed: _controller.next,
              icon: const Icon(Icons.skip_next, color: Colors.white),
            ),
          ],
        );
      },
    );
  }

  Widget _bottomActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          onPressed: () => _toast(context, '评论还没接'),
          icon: const Icon(Icons.chat_bubble_outline, color: Colors.white70),
        ),
        IconButton(
          onPressed: () => _toast(context, '随机播放还没接'),
          icon: const Icon(Icons.shuffle, color: Colors.white70),
        ),
        IconButton(
          onPressed: () => _showQueue(context),
          icon: const Icon(Icons.format_list_bulleted, color: Colors.white70),
        ),
      ],
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showQueue(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        padding: const EdgeInsets.symmetric(vertical: 12),
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('播放队列', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _controller.queue.length,
                itemBuilder: (context, i) {
                  final item = _controller.queue[i];
                  final current = i == _controller.index;
                  return ListTile(
                    dense: true,
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: current ? const Color(0xFFE5484D) : Colors.white,
                        fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(
                      item.artist,
                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _controller.playSong(item, index: i);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuality(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final store = SettingsStore.instance;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E22),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in SettingsStore.qualities)
                ListTile(
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _controller.applyQuality(option);
                  },
                  title: Text(
                    qualityName(option),
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  trailing: store.quality == option
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }

  void _showMore(BuildContext context, song) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              onTap: () {
                Navigator.of(sheetContext).pop();
                SettingsStore.instance.toggleFavorite(song);
              },
              leading: const Icon(Icons.star_border, color: Colors.white70),
              title: Text(
                SettingsStore.instance.isFavorite(song) ? '取消收藏' : '收藏',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            ListTile(
              onTap: () {
                Navigator.of(sheetContext).pop();
                _showQuality(context);
              },
              leading: const Icon(Icons.graphic_eq, color: Colors.white70),
              title: const Text('音质选择', style: TextStyle(color: Colors.white)),
              trailing: Text(
                SettingsStore.instance.qualityLabel,
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ),
            ListTile(
              onTap: () {
                Navigator.of(sheetContext).pop();
                showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('歌曲信息'),
                    content: Text(
                      '${song.title}\n${song.artist}\n'
                      '${song.album.isEmpty ? '未知专辑' : song.album}\n'
                      '平台:${song.platform}',
                    ),
                  ),
                );
              },
              leading: const Icon(Icons.info_outline, color: Colors.white70),
              title: const Text('歌曲信息', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

String qualityName(String option) => switch (option) {
      'lossless' => '无损',
      'high' => '高品质',
      _ => '标准',
    };
