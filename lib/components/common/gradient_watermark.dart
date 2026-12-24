import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GradientWatermark extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color? color;

  /// When > 0, the text is scaled to fit within
  /// `availableWidth * maxWidthFraction` (e.g. 0.75 = 75% of width).
  /// `fontSize` becomes the maximum size before scaling down.
  final double maxWidthFraction;

  const GradientWatermark({
    super.key,
    required this.text,
    this.fontSize = 85,
    this.color,
    this.maxWidthFraction = 0,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? Theme.of(context).colorScheme.primary;

    final textWidget = Text(
      text,
      style: GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        height: 0.8,
        letterSpacing: -3,
        color: baseColor,
      ),
    );

    final child = maxWidthFraction > 0
        ? LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth * maxWidthFraction;
              return Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: FittedBox(
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.centerLeft,
                    child: textWidget,
                  ),
                ),
              );
            },
          )
        : textWidget;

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
      child: child,
    );
  }
}
