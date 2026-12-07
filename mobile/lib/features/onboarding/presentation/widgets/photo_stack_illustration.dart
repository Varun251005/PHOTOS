import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';

/// Vector illustration of stacked colorful photo frames with a smiling sun,
/// rolling green hills, sparkle accents, and a green verification checkmark.
class PhotoStackIllustration extends StatelessWidget {
  const PhotoStackIllustration({
    super.key,
    this.size = 210,
    this.onYellowBackground = false,
  });

  final double size;
  final bool onYellowBackground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PhotoStackPainter(
          onYellowBackground: onYellowBackground,
        ),
      ),
    );
  }
}

class _PhotoStackPainter extends CustomPainter {
  const _PhotoStackPainter({required this.onYellowBackground});

  final bool onYellowBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle ground shadow beneath the photo stack.
    final shadowPaint = Paint()
      ..color = onYellowBackground
          ? const Color(0x286D4E00)
          : const Color(0x16806000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.035);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.87),
        width: w * 0.62,
        height: h * 0.075,
      ),
      shadowPaint,
    );

    // 1. Back-left tilted blue frame.
    _drawTiltedCard(
      canvas: canvas,
      center: Offset(w * 0.43, h * 0.45),
      width: w * 0.50,
      height: h * 0.62,
      angle: -0.21,
      borderRadius: w * 0.09,
      outerColor: AppColors.stackBlueBorder,
      innerColor: AppColors.stackBlueFill,
      inset: w * 0.036,
    );

    // 2. Back-right tilted pale-green frame.
    _drawTiltedCard(
      canvas: canvas,
      center: Offset(w * 0.60, h * 0.47),
      width: w * 0.50,
      height: h * 0.62,
      angle: 0.21,
      borderRadius: w * 0.09,
      outerColor: AppColors.stackGreenBorder,
      innerColor: AppColors.stackGreenFill,
      inset: w * 0.036,
    );

    // 3. Front main yellow photo frame with smiling sun & green hills.
    _drawFrontPhotoFrame(canvas, w, h);

    // 4. Sparkle decorations.
    _drawFourPointSparkle(
      canvas: canvas,
      center: Offset(w * 0.19, h * 0.31),
      radius: w * 0.042,
      color: onYellowBackground
          ? const Color(0xFFFFF3A8)
          : AppColors.primaryYellow,
    );
    _drawFourPointSparkle(
      canvas: canvas,
      center: Offset(w * 0.84, h * 0.52),
      radius: w * 0.036,
      color: AppColors.stackBlueBorder,
    );

    // 5. Green circular verification checkmark badge.
    _drawCheckmarkBadge(
      canvas: canvas,
      center: Offset(w * 0.73, h * 0.72),
      radius: w * 0.115,
    );
  }

  void _drawTiltedCard({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required double angle,
    required double borderRadius,
    required Color outerColor,
    required Color innerColor,
    required double inset,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final outerRect = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: height,
    );
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(borderRadius),
    );
    canvas.drawRRect(outerRRect, Paint()..color = outerColor);

    final innerRect = outerRect.deflate(inset);
    final innerRRect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(math.max(4, borderRadius - inset * 0.6)),
    );
    canvas.drawRRect(innerRRect, Paint()..color = innerColor);

    canvas.restore();
  }

  void _drawFrontPhotoFrame(Canvas canvas, double w, double h) {
    canvas.save();
    canvas.translate(w * 0.50, h * 0.50);
    canvas.rotate(-0.02);

    final frameWidth = w * 0.55;
    final frameHeight = h * 0.64;
    final frameRect = Rect.fromCenter(
      center: Offset.zero,
      width: frameWidth,
      height: frameHeight,
    );
    final frameRadius = w * 0.09;
    final frameRRect = RRect.fromRectAndRadius(
      frameRect,
      Radius.circular(frameRadius),
    );

    // Subtle elevation shadow behind the front frame.
    canvas.drawRRect(
      frameRRect.shift(Offset(0, h * 0.014)),
      Paint()
        ..color = onYellowBackground
            ? const Color(0x285E4200)
            : const Color(0x1E6B5000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.024),
    );

    // Bottom subtle darker gold lip for depth.
    canvas.drawRRect(
      frameRRect.shift(Offset(0, h * 0.008)),
      Paint()..color = AppColors.stackYellowBezel,
    );

    // Main yellow frame body.
    canvas.drawRRect(
      frameRRect,
      Paint()..color = AppColors.primaryYellow,
    );

    // Delicate inner highlight rim when rendered on yellow splash background.
    if (onYellowBackground) {
      canvas.drawRRect(
        frameRRect,
        Paint()
          ..color = const Color(0xFFFFDF5E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.009,
      );
    }

    // Inner photo viewport.
    final sidePadding = frameWidth * 0.095;
    final topPadding = frameHeight * 0.085;
    final bottomPadding = frameHeight * 0.14;
    final photoRect = Rect.fromLTRB(
      frameRect.left + sidePadding,
      frameRect.top + topPadding,
      frameRect.right - sidePadding,
      frameRect.bottom - bottomPadding,
    );
    final photoRRect = RRect.fromRectAndRadius(
      photoRect,
      Radius.circular(frameRadius * 0.58),
    );

    canvas.save();
    canvas.clipRRect(photoRRect);

    // Cream sky background.
    canvas.drawRect(photoRect, Paint()..color = AppColors.stackSkyCream);

    // Smiling sun in the sky.
    final sunCenter = Offset(
      photoRect.center.dx,
      photoRect.top + photoRect.height * 0.34,
    );
    final sunRadius = photoRect.width * 0.155;
    _drawSmilingSun(canvas, sunCenter, sunRadius);

    // Back lighter green hill.
    final backHill = Path()
      ..moveTo(photoRect.left, photoRect.bottom)
      ..lineTo(photoRect.left, photoRect.top + photoRect.height * 0.72)
      ..quadraticBezierTo(
        photoRect.left + photoRect.width * 0.25,
        photoRect.top + photoRect.height * 0.58,
        photoRect.left + photoRect.width * 0.55,
        photoRect.top + photoRect.height * 0.68,
      )
      ..quadraticBezierTo(
        photoRect.left + photoRect.width * 0.80,
        photoRect.top + photoRect.height * 0.76,
        photoRect.right,
        photoRect.top + photoRect.height * 0.60,
      )
      ..lineTo(photoRect.right, photoRect.bottom)
      ..close();
    canvas.drawPath(backHill, Paint()..color = AppColors.stackHillLight);

    // Front vibrant green hill.
    final frontHill = Path()
      ..moveTo(photoRect.left, photoRect.bottom)
      ..lineTo(photoRect.left, photoRect.top + photoRect.height * 0.79)
      ..quadraticBezierTo(
        photoRect.left + photoRect.width * 0.32,
        photoRect.top + photoRect.height * 0.63,
        photoRect.left + photoRect.width * 0.68,
        photoRect.top + photoRect.height * 0.78,
      )
      ..quadraticBezierTo(
        photoRect.left + photoRect.width * 0.86,
        photoRect.top + photoRect.height * 0.86,
        photoRect.right,
        photoRect.top + photoRect.height * 0.79,
      )
      ..lineTo(photoRect.right, photoRect.bottom)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = AppColors.stackHillDark);

    canvas.restore();

    // Small dark-gold dot centered on the bottom frame bezel.
    canvas.drawCircle(
      Offset(0, frameRect.bottom - bottomPadding * 0.48),
      w * 0.012,
      Paint()..color = const Color(0xFFB58500),
    );

    canvas.restore();
  }

  void _drawSmilingSun(Canvas canvas, Offset center, double radius) {
    final rayPaint = Paint()
      ..color = AppColors.primaryYellow
      ..strokeWidth = radius * 0.22
      ..strokeCap = StrokeCap.round;

    const rayCount = 8;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i * 2 * math.pi) / rayCount;
      final start = Offset(
        center.dx + math.cos(angle) * (radius * 1.28),
        center.dy + math.sin(angle) * (radius * 1.28),
      );
      final end = Offset(
        center.dx + math.cos(angle) * (radius * 1.62),
        center.dy + math.sin(angle) * (radius * 1.62),
      );
      canvas.drawLine(start, end, rayPaint);
    }

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.primaryYellow,
    );

    // Eyes and smile.
    final facePaint = Paint()
      ..color = const Color(0xFF473400)
      ..style = PaintingStyle.fill;
    final eyeOffsetX = radius * 0.32;
    final eyeOffsetY = -radius * 0.12;
    final eyeRadius = radius * 0.10;
    canvas.drawCircle(
      center + Offset(-eyeOffsetX, eyeOffsetY),
      eyeRadius,
      facePaint,
    );
    canvas.drawCircle(
      center + Offset(eyeOffsetX, eyeOffsetY),
      eyeRadius,
      facePaint,
    );

    final smilePaint = Paint()
      ..color = const Color(0xFF473400)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.11
      ..strokeCap = StrokeCap.round;
    final smileRect = Rect.fromCenter(
      center: center + Offset(0, radius * 0.08),
      width: radius * 0.68,
      height: radius * 0.52,
    );
    canvas.drawArc(smileRect, 0.2, math.pi - 0.4, false, smilePaint);
  }

  void _drawFourPointSparkle({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final inner = radius * 0.30;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner * 0.5,
        center.dy - inner * 0.5,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.5,
        center.dy + inner * 0.5,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.5,
        center.dy + inner * 0.5,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.5,
        center.dy - inner * 0.5,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawCheckmarkBadge({
    required Canvas canvas,
    required Offset center,
    required double radius,
  }) {
    // Soft badge shadow.
    canvas.drawCircle(
      center + Offset(0, radius * 0.12),
      radius * 1.05,
      Paint()
        ..color = const Color(0x26000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.25),
    );

    // White border ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.white,
    );

    // Green circle fill.
    final innerRadius = radius * 0.85;
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()..color = AppColors.successGreen,
    );

    // Crisp white checkmark.
    final checkPath = Path()
      ..moveTo(center.dx - innerRadius * 0.40, center.dy + innerRadius * 0.02)
      ..lineTo(center.dx - innerRadius * 0.10, center.dy + innerRadius * 0.32)
      ..lineTo(center.dx + innerRadius * 0.42, center.dy - innerRadius * 0.26);

    canvas.drawPath(
      checkPath,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerRadius * 0.24
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PhotoStackPainter oldDelegate) {
    return oldDelegate.onYellowBackground != onYellowBackground;
  }
}
