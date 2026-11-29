import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../services/player_controller.dart';
import '../services/settings_store.dart';
import '../widgets/cover.dart';
import '../widgets/glass.dart';

/// 播放页:整屏封面做背景,底部弹层选音质。
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final PlayerController _controller = PlayerController.instance;
  double? _dragValue;

  String _format(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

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

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (song.coverUrl != null && song.coverUrl!.isNotEmpty)
                ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                  child: Image.network(
                    song.coverUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF2A0E12)),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      _buildTopBar(context, song.title),
                      const Spacer(),
                      Cover(url: song.coverUrl, size: 290, radius: 16),
                      const SizedBox(height: 30),
                      SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, color: Color(0xB3FFFFFF)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildProgress(context),
                      const SizedBox(height: 12),
                      _buildControls(),
                      const SizedBox(height: 26),
                      _buildVolume(),
                      const Spacer(),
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

  Widget _buildTopBar(BuildContext context, String title) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 30),
        ),
        const Spacer(),
        if (_controller.resolving)
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
          ),
        IconButton(
          onPressed: () => _showMore(context),
          icon: const Icon(Icons.more_horiz, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  Widget _buildProgress(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: _controller.positionStream,
      builder: (context, posSnap) {
        final position = posSnap.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: _controller.durationStream,
          builder: (context, durSnap) {
            final duration = durSnap.data ?? const Duration(seconds: 0);
            final max = duration.inMilliseconds.toDouble();
            final base = _dragValue ?? position.inMilliseconds.toDouble();
            final value = max <= 0 ? 0.0 : base.clamp(0.0, max).toDouble();

            return Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: Colors.white,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: Colors.white,
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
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
                    Text(_format(Duration(milliseconds: value.round())),
                        style: const TextStyle(fontSize: 12, color: Color(0x8AFFFFFF))),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _showQuality(context),
                      child: GlassBox(
                        radius: 12,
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
                    Text('-${_format(duration - Duration(milliseconds: value.round()))}',
                        style: const TextStyle(fontSize: 12, color: Color(0x8AFFFFFF))),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildControls() {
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
              iconSize: 44,
              onPressed: _controller.previous,
              icon: const Icon(Icons.skip_previous, color: Colors.white),
            ),
            const SizedBox(width: 26),
            SizedBox(
              width: 76,
              height: 76,
              child: loading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      ),
                    )
                  : IconButton(
                      iconSize: 64,
                      onPressed: _controller.toggle,
                      icon: Icon(
                        playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                        color: Colors.white,
                      ),
                    ),
            ),
            const SizedBox(width: 26),
            IconButton(
              iconSize: 44,
              onPressed: _controller.next,
              icon: const Icon(Icons.skip_next, color: Colors.white),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVolume() {
    return Row(
      children: [
        const Icon(Icons.volume_down, color: Color(0x8AFFFFFF), size: 20),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: Colors.white70,
              inactiveTrackColor: Colors.white24,
              thumbColor: Colors.white,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
            ),
            child: Slider(
              value: _controller.volume,
              onChanged: _controller.setVolume,
            ),
          ),
        ),
        const Icon(Icons.volume_up, color: Color(0x8AFFFFFF), size: 20),
      ],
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
            color: const Color(0xFF2C2326),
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
                    switch (option) {
                      'lossless' => '无损',
                      'high' => '高品质',
                      _ => '标准',
                    },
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

  void _showMore(BuildContext context) {
    final song = _controller.current;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF2C2326),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              onTap: () {
                Navigator.of(sheetContext).pop();
                if (song != null) SettingsStore.instance.toggleFavorite(song);
              },
              leading: const Icon(Icons.favorite_border, color: Colors.white70),
              title: Text(
                song != null && SettingsStore.instance.isFavorite(song) ? '取消收藏' : '收藏',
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
                if (song == null) return;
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
