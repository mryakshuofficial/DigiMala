import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

class DigiMalaMark extends StatelessWidget {
  const DigiMalaMark({this.size = 76, this.progress = 1.0, super.key});

  final double size;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: 'DigiMala',
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: CustomPaint(
          painter: _DigiMalaMarkPainter(
            beadColor: scheme.primary,
            leafColor: scheme.onPrimaryContainer,
            accentColor: scheme.secondary,
            progress: progress.clamp(0.0, 1.0),
          ),
        ),
      ),
    );
  }
}

/// Lightweight morphing DigiMala logo: transitions smoothly from a central
/// Bindu (Guru bead) into the 12-bead Mala ring and blooming sacred Lotus.
class MorphingDigiMalaMark extends StatefulWidget {
  const MorphingDigiMalaMark({
    this.size = 96,
    this.duration = const Duration(milliseconds: 850),
    this.animate = true,
    super.key,
  });

  final double size;
  final Duration duration;
  final bool animate;

  @override
  State<MorphingDigiMalaMark> createState() => _MorphingDigiMalaMarkState();
}

class _MorphingDigiMalaMarkState extends State<MorphingDigiMalaMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    if (widget.animate) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant MorphingDigiMalaMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate && _controller.value != 1.0) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        return DigiMalaMark(size: widget.size, progress: _curve.value);
      },
    );
  }
}

class _DigiMalaMarkPainter extends CustomPainter {
  _DigiMalaMarkPainter({
    required this.beadColor,
    required this.leafColor,
    required this.accentColor,
    required this.progress,
  });

  final Color beadColor;
  final Color leafColor;
  final Color accentColor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringProgress = ((progress - 0.1) / 0.7).clamp(0.0, 1.0);
    final petalProgress = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);

    final targetRadius = size.width * 0.29;
    final currentRadius = lerpDouble(0, targetRadius, ringProgress)!;
    final rotationOffset = lerpDouble(-math.pi / 3, 0, ringProgress)!;

    // Subtle mala thread halo fading in as beads expand.
    if (ringProgress > 0.15) {
      final threadPaint = Paint()
        ..color = beadColor.withValues(alpha: 0.22 * ringProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, size.width * 0.015);
      canvas.drawCircle(center, currentRadius, threadPaint);
    }

    // 12 Mala beads morphing outward from the central Bindu.
    final beadPaint = Paint()..color = beadColor;
    final guruPaint = Paint()..color = accentColor;
    for (var index = 0; index < 12; index++) {
      final angle = (math.pi * 2 * index / 12) - math.pi / 2 + rotationOffset;
      final beadCenter = Offset(
        center.dx + math.cos(angle) * currentRadius,
        center.dy + math.sin(angle) * currentRadius,
      );
      final isGuru = index == 0;
      final beadSize =
          size.width *
          (isGuru ? 0.036 : 0.025) *
          lerpDouble(0.55, 1.0, ringProgress)!;
      canvas.drawCircle(beadCenter, beadSize, isGuru ? guruPaint : beadPaint);
    }

    // Central Bindu shrinks smoothly as the 3-petal lotus unfolds.
    if (petalProgress < 0.85) {
      final binduAlpha = (1.0 - (petalProgress / 0.85)).clamp(0.0, 1.0);
      final binduPaint = Paint()
        ..color = leafColor.withValues(alpha: binduAlpha);
      canvas.drawCircle(
        center,
        size.width * lerpDouble(0.11, 0.03, petalProgress)!,
        binduPaint,
      );
    }

    if (petalProgress > 0) {
      final leafPaint = Paint()
        ..color = leafColor.withValues(alpha: petalProgress.clamp(0.0, 1.0));
      final spread = lerpDouble(0.15, 1.0, petalProgress)!;
      final heightScale = lerpDouble(0.25, 1.0, petalProgress)!;

      final leftLeaf = Path()
        ..moveTo(center.dx, center.dy + size.height * 0.16 * heightScale)
        ..quadraticBezierTo(
          center.dx - size.width * 0.22 * spread,
          center.dy + size.height * 0.05 * heightScale,
          center.dx - size.width * 0.13 * spread,
          center.dy - size.height * 0.14 * heightScale,
        )
        ..quadraticBezierTo(
          center.dx - size.width * 0.03 * spread,
          center.dy + size.height * 0.01 * heightScale,
          center.dx,
          center.dy + size.height * 0.16 * heightScale,
        );
      final rightLeaf = Path()
        ..moveTo(center.dx, center.dy + size.height * 0.16 * heightScale)
        ..quadraticBezierTo(
          center.dx + size.width * 0.22 * spread,
          center.dy + size.height * 0.05 * heightScale,
          center.dx + size.width * 0.13 * spread,
          center.dy - size.height * 0.14 * heightScale,
        )
        ..quadraticBezierTo(
          center.dx + size.width * 0.03 * spread,
          center.dy + size.height * 0.01 * heightScale,
          center.dx,
          center.dy + size.height * 0.16 * heightScale,
        );
      final centerLeaf = Path()
        ..moveTo(center.dx, center.dy - size.height * 0.04 * heightScale)
        ..quadraticBezierTo(
          center.dx - size.width * 0.08 * spread,
          center.dy - size.height * 0.18 * heightScale,
          center.dx,
          center.dy - size.height * 0.28 * heightScale,
        )
        ..quadraticBezierTo(
          center.dx + size.width * 0.08 * spread,
          center.dy - size.height * 0.18 * heightScale,
          center.dx,
          center.dy - size.height * 0.04 * heightScale,
        );

      canvas.drawPath(leftLeaf, leafPaint);
      canvas.drawPath(rightLeaf, leafPaint);
      canvas.drawPath(centerLeaf, leafPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DigiMalaMarkPainter oldDelegate) {
    return oldDelegate.beadColor != beadColor ||
        oldDelegate.leafColor != leafColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.progress != progress;
  }
}
