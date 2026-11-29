import 'package:flutter/material.dart';

/// 封面:没有图时用渐变色块 + 音符占位,避免整页都是灰块。
class Cover extends StatelessWidget {
  const Cover({
    super.key,
    required this.url,
    required this.size,
    this.radius = 10,
  });

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final image = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: image == null || image.isEmpty
            ? const _Placeholder()
            : Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _Placeholder(),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : const _Placeholder(),
              ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A3A3C), Color(0xFF1C1C1E)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.music_note,
          color: Colors.white.withValues(alpha: 0.55),
          size: 22,
        ),
      ),
    );
  }
}
