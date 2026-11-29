import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/player_controller.dart';
import '../services/search_service.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _input = TextEditingController();
  final SearchService _service = SearchService();

  List<Song> _results = const [];
  bool _loading = false;
  String? _error;
  String _lastQuery = '';

  static const _hot = [
    '周杰伦',
    '林俊杰',
    '陈奕迅',
    '邓紫棋',
    '告五人',
    '五月天',
    '华晨宇',
    '李荣浩',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _search(String keyword) async {
    final text = keyword.trim();
    if (text.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
      _lastQuery = text;
    });

    final songs = await _service.search(text);
    if (!mounted) return;
    setState(() {
      _results = songs;
      _loading = false;
      if (songs.isEmpty) _error = '没有找到结果,换个关键词试试';
    });
  }

  Future<void> _play(Song song) async {
    await PlayerController.instance.playSong(
      song,
      queue: _results,
      index: _results.indexOf(song),
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: widget.onClose,
                  child: const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(Icons.keyboard_arrow_down, size: 28),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F4),
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, size: 20, color: Color(0xFF8A8A8E)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _input,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _search,
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: '歌曲、歌手',
                              hintStyle: TextStyle(color: Color(0xFF8A8A8E)),
                            ),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        if (_input.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _input.clear();
                              setState(() {
                                _results = const [];
                                _error = null;
                              });
                            },
                            child: const Icon(Icons.close, size: 18, color: Color(0xFF8A8A8E)),
                          ),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => _search(_input.text),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 12),
                    child: Text(
                      '搜索',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111114),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Color(0xFF8A8A8E))),
      );
    }
    if (_results.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 190),
        children: [
          const Text(
            '热门搜索',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF111114)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final word in _hot)
                GestureDetector(
                  onTap: () {
                    _input.text = word;
                    _search(word);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F4),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(word, style: const TextStyle(fontSize: 14)),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 190),
      itemCount: _results.length,
      itemBuilder: (context, i) => SongTile(
        song: _results[i],
        onTap: () => _play(_results[i]),
      ),
    );
  }
}
