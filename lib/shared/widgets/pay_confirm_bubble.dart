import 'package:flutter/material.dart';

class PayConfirmBubble extends StatelessWidget {
  final bool active;
  final double size;

  const PayConfirmBubble({super.key, this.active = false, this.size = 58});

  static const LinearGradient _amazonGreenGradient = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [Color(0xFF07B826), Color(0xFF4EE659)],
  );

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size);
    final border = Border.all(
      color: active ? Colors.white : Colors.black.withValues(alpha: 0.3),
      width: 3,
    );
    final bubble = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(border: border, borderRadius: borderRadius),
    );

    if (!active) return bubble;

    return ShaderMask(
      shaderCallback: _amazonGreenGradient.createShader,
      blendMode: BlendMode.srcIn,
      child: bubble,
    );
  }
}
