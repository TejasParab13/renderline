import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GradientText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Color? color;
  final double maxWidthFraction;
  final double letterSpacing;
  final double height;
  final FontWeight fontWeight;

  const GradientText({
    super.key,
    required this.text,
    this.fontSize = 85,
    this.color,
    this.maxWidthFraction = 0,
    this.letterSpacing = -3,
    this.height = 0.8,
    this.fontWeight = FontWeight.w900,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? Theme.of(context).colorScheme.primary;

    final textWidget = Text(
      text,
      style: GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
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
          stops: [0.0, 0.5, 0.9],
          colors: [Colors.white, Color(0x80FFFFFF), Color(0x00FFFFFF)],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: child,
    );
  }
}
