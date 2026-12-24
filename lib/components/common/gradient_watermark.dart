import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GradientWatermark extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color? color;

  const GradientWatermark({
    super.key,
    required this.text,
    this.fontSize = 85,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? Theme.of(context).colorScheme.primary;

    return ShaderMask(
      shaderCallback: (Rect bounds) {
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.55, 1.0],
          colors: [Colors.white, Color(0x80FFFFFF), Color(0x00FFFFFF)],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 0.8,
          letterSpacing: -3,
          color: baseColor,
        ),
      ),
    );
  }
}
