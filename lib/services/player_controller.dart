import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import 'lx_runtime.dart';
import 'settings_store.dart';

/// 全局播放器。队列里的歌可能是本地文件,也可能是音源直链。
class PlayerController extends ChangeNotifier {
  PlayerController._();

  static final PlayerController instance = PlayerController._();

  final AudioPlayer player = AudioPlayer();

  List<Song> queue = const [];
  int index = -1;
  bool resolving = false;
  String? error;
  double volume = 1;

  Song? get current {
    if (index < 0 || index >= queue.length) return null;
    return queue[index];
  }

  Stream<Duration> get positionStream => player.positionStream;

  Stream<Duration?> get durationStream => player.durationStream;

  Stream<PlayerState> get stateStream => player.playerStateStream;

  Future<void> playSong(Song song, {List<Song>? queue, int? index}) async {
    if (queue != null && queue.isNotEmpty) {
      this.queue = queue;
      this.index = index ?? queue.indexOf(song);
    } else if (this.queue.isEmpty) {
      this.queue = [song];
      this.index = 0;
    } else if (index != null) {
      this.index = index;
    }

    await _load(song);
  }

  Future<void> _load(Song song, {Duration? startAt}) async {
    resolving = true;
    error = null;
    notifyListeners();

    try {
      if (song.isLocal) {
        await player.setFilePath(song.localPath!);
      } else {
        final url = await _resolve(song);
        await player.setUrl(url);
      }
      if (startAt != null) await player.seek(startAt);
      unawaited(player.play());
      unawaited(SettingsStore.instance.pushRecent(song));
    } catch (e) {
      error = _friendly(e);
    } finally {
      resolving = false;
      notifyListeners();
    }
  }

  Future<String> _resolve(Song song) async {
    final runtime = LxRuntime.instance;
    if (!runtime.isReady) {
      throw StateError('还没有可用的音源,请到「资料库 → 音源管理」导入');
    }
    return runtime.musicUrl(
      platform: song.platform,
      musicInfo: song.toMusicInfo(),
      quality: SettingsStore.instance.qualityCode,
    );
  }

  String _friendly(Object e) {
    final text = e.toString();
    if (text.contains('StateError')) {
      return text.replaceFirst(RegExp(r'^.*StateError:\s*'), '');
    }
    return text;
  }

  Future<void> toggle() async {
    if (player.processingState == ProcessingState.completed) {
      await player.seek(Duration.zero);
      await player.play();
      return;
    }
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> next() async {
    if (queue.isEmpty) return;
    final target = index + 1;
    if (target >= queue.length) return;
    index = target;
    await _load(queue[target]);
  }

  Future<void> previous() async {
    if (queue.isEmpty) return;
    final target = index - 1;
    if (target < 0) {
      await player.seek(Duration.zero);
      return;
    }
    index = target;
    await _load(queue[target]);
  }

  Future<void> seek(Duration position) => player.seek(position);

  Future<void> setVolume(double value) async {
    volume = value.clamp(0, 1);
    await player.setVolume(volume);
    notifyListeners();
  }

  /// 切换音质:对在线歌曲重新取地址,并回到原来的进度
  Future<void> applyQuality(String quality) async {
    await SettingsStore.instance.setQuality(quality);
    final song = current;
    if (song == null || song.isLocal) return;

    final position = player.position;
    final wasPlaying = player.playing;
    resolving = true;
    error = null;
    notifyListeners();

    try {
      await player.setUrl(await _resolve(song));
      await player.seek(position);
      if (wasPlaying) unawaited(player.play());
    } catch (e) {
      error = _friendly(e);
    } finally {
      resolving = false;
      notifyListeners();
    }
  }
}
