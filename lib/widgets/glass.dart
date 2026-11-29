import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 液态玻璃容器。iOS 26 那种"会折射背后内容"的质感:
/// 模糊 + 高光边 + 轻微色散,由 liquid_glass_widgets 的 shader 实现。
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius = 24,
    this.blur = 12,
    this.tint = const Color(0x1FFFFFFF),
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return AdaptiveGlass(
      shape: LiquidRoundedRectangle(borderRadius: radius),
      settings: LiquidGlassSettings(
        blur: blur,
        thickness: 18,
        glassColor: tint,
        chromaticAberration: 0.02,
        lightIntensity: 0.55,
      ),
      child: child,
    );
  }
}
