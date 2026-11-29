import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/lx_runtime.dart';
import '../services/player_controller.dart';
import '../services/source_store.dart';
import '../widgets/mini_player.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'search_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _tab = 0;

  // 隐藏的 WebView:洛雪音源靠它执行
  late final WebViewController _lx = LxRuntime.instance.attach();

  @override
  void initState() {
    super.initState();
    _bootSource();
  }

  Future<void> _bootSource() async {
    final code = await SourceStore.instance.activeCode();
    if (code == null) return;
    try {
      await LxRuntime.instance.loadSource(code);
    } catch (e) {
      debugPrint('音源加载失败: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _openPlayer() async {
    if (PlayerController.instance.current == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(
            index: _tab,
            children: [
              HomeScreen(onSearchTap: () => setState(() => _tab = 3)),
              const _RadioPage(),
              const LibraryScreen(),
              const SearchScreen(),
            ],
          ),
          Positioned(
            left: 0,
            top: 0,
            width: 1,
            height: 1,
            child: IgnorePointer(child: WebViewWidget(controller: _lx)),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MiniPlayer(onOpen: _openPlayer),
                  FloatingTabBar(
                    index: _tab,
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadioPage extends StatelessWidget {
  const _RadioPage();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.podcasts, size: 48, color: Color(0xFFB0B0B5)),
            const SizedBox(height: 12),
            const Text('广播', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              '还没接电台数据源',
              style: TextStyle(fontSize: 13, color: Colors.black.withValues(alpha: 0.45)),
            ),
          ],
        ),
      ),
    );
  }
}
