import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/lx_runtime.dart';
import '../services/player_controller.dart';
import '../services/source_store.dart';
import '../widgets/mini_player.dart';
import 'discover_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'search_screen.dart';

/// 外壳:三个标签(首页/发现/媒体库) + 独立搜索页
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _tab = 0;
  bool _searchOpen = false;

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
            index: _searchOpen ? 3 : _tab,
            children: [
              HomeScreen(onSearchTap: () => setState(() => _searchOpen = true)),
              const DiscoverScreen(),
              const LibraryScreen(),
              SearchPage(onClose: () => setState(() => _searchOpen = false)),
            ],
          ),
          Positioned(
            left: 0,
            top: 0,
            width: 1,
            height: 1,
            child: IgnorePointer(child: WebViewWidget(controller: _lx)),
          ),
          if (!_searchOpen)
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
                      onSearch: () => setState(() => _searchOpen = true),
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
