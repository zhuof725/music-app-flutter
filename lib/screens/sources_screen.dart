import 'package:flutter/material.dart';

import '../services/lx_runtime.dart';
import '../services/source_store.dart';

class SourcesScreen extends StatefulWidget {
  const SourcesScreen({super.key});

  @override
  State<SourcesScreen> createState() => _SourcesScreenState();
}

class _SourcesScreenState extends State<SourcesScreen> {
  final SourceStore _store = SourceStore.instance;
  bool _busy = false;

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final error = await _store.importFromPicker();
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('导入失败:$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload() async {
    final code = await _store.activeCode();
    if (code == null) return;
    try {
      await LxRuntime.instance.loadSource(code);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('音源加载失败:$e')),
        );
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggle(SourceInfo info, bool enabled) async {
    await _store.setEnabled(info.id, enabled);
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final items = _store.items;
        final runtime = LxRuntime.instance;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: const Text('音源管理'),
            actions: [
              TextButton(
                onPressed: _busy ? null : _import,
                child: Text(_busy ? '导入中' : '导入 .js'),
              ),
            ],
          ),
          body: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F2F4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        runtime.isReady ? '音源已就绪' : '音源未就绪',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: runtime.isReady
                              ? const Color(0xFF1B8A4B)
                              : const Color(0xFFB03A2E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        runtime.isReady
                            ? '支持平台:${runtime.sources.keys.join(' / ')}'
                            : (runtime.lastError ?? '导入洛雪音源 .js 后在这里启用'),
                        style: const TextStyle(fontSize: 13, color: Color(0xFF6C6C70)),
                      ),
                    ],
                  ),
                ),
              ),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    '还没有音源。\n点右上角「导入 .js」选择洛雪音源文件。',
                    style: TextStyle(color: Color(0xFF8A8A8E), height: 1.6),
                  ),
                ),
              for (final info in items)
                SwitchListTile(
                  value: info.enabled,
                  onChanged: (v) => _toggle(info, v),
                  title: Text(info.name),
                  subtitle: Text(info.version.isEmpty ? info.file : '${info.version} · ${info.file}'),
                  secondary: const Icon(Icons.extension),
                ),
            ],
          ),
        );
      },
    );
  }
}
