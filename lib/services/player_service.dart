import 'package:just_audio/just_audio.dart';

/// 全局播放器:放在单例里,退出播放页后仍继续播。
class PlayerService {
  PlayerService._();

  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();

  String? currentTitle;

  Future<void> playFile(String path, String title) async {
    currentTitle = title;
    await player.setFilePath(path);
    // 不 await,让界面立即响应;错误通过 playerStateStream 暴露
    unawaited(player.play());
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
}

/// 明确表示"不等待"的辅助函数,避免 lint 噪音
void unawaited(Future<void> future) {
  future.catchError((Object _) {});
}
