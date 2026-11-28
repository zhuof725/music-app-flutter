import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../services/player_service.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final PlayerService _service = PlayerService.instance;
  AudioPlayer get _player => _service.player;

  /// 拖动时用本地值,避免进度回跳
  double? _dragValue;

  String _format(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('正在播放')),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Icon(
              Icons.album,
              size: 140,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              _service.currentTitle ?? '未在播放',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Spacer(),
            _buildProgress(),
            const SizedBox(height: 24),
            _buildControls(),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return StreamBuilder<Duration>(
      stream: _player.positionStream,
      builder: (context, positionSnapshot) {
        final position = positionSnapshot.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: _player.durationStream,
          builder: (context, durationSnapshot) {
            final duration = durationSnapshot.data ?? Duration.zero;
            final max = duration.inMilliseconds.toDouble();
            final base = _dragValue ?? position.inMilliseconds.toDouble();
            final value = max <= 0 ? 0.0 : base.clamp(0.0, max).toDouble();

            return Column(
              children: [
                Slider(
                  value: value,
                  max: max <= 0 ? 1.0 : max,
                  onChanged: max <= 0
                      ? null
                      : (next) => setState(() => _dragValue = next),
                  onChangeEnd: max <= 0
                      ? null
                      : (next) async {
                          await _player.seek(Duration(milliseconds: next.round()));
                          if (mounted) setState(() => _dragValue = null);
                        },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_format(Duration(milliseconds: value.round()))),
                    Text(_format(duration)),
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
      stream: _player.playerStateStream,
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
              tooltip: '回到开头',
              iconSize: 36,
              onPressed: () => _player.seek(Duration.zero),
              icon: const Icon(Icons.replay),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 72,
              height: 72,
              child: FilledButton(
                onPressed: loading ? null : () => _service.toggle(),
                style: FilledButton.styleFrom(
                  shape: const CircleBorder(),
                  padding: EdgeInsets.zero,
                ),
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        playing ? Icons.pause : Icons.play_arrow,
                        size: 38,
                      ),
              ),
            ),
            const SizedBox(width: 24),
            const SizedBox(width: 48),
          ],
        );
      },
    );
  }
}
