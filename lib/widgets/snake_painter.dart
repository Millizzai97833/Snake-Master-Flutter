import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';

class SnakePainter extends CustomPainter {
  final List<Point<int>> snake;
  final Point<int> food;
  final SpecialFood? specialFood;
  final Set<Point<int>> obstacles;
  final List<FloatingPopup> popups;
  final Direction direction;
  final SnakeSkin skin;
  final ArenaTheme theme;
  final bool portalMode;
  final bool shieldActive;
  final int cols;
  final int rows;

  SnakePainter({
    required this.snake,
    required this.food,
    required this.specialFood,
    required this.obstacles,
    required this.popups,
    required this.direction,
    required this.skin,
    required this.theme,
    required this.portalMode,
    this.shieldActive = false,
    required this.cols,
    required this.rows,
  });

  static const List<Color> _prismPalette = [
    Color(0xFFF472B6),
    Color(0xFFC084FC),
    Color(0xFF38BDF8),
    Color(0xFF00E6A0),
    Color(0xFFFBBF24),
    Color(0xFFFB7185),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double cellW = size.width / cols;
    final double cellH = size.height / rows;
    final double minCell = min(cellW, cellH);

    // Subtle grid lines
    final Paint grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 0.5;

    for (int x = 1; x < cols; x++) {
      canvas.drawLine(
        Offset(x * cellW, 0),
        Offset(x * cellW, size.height),
        grid,
      );
    }

    for (int y = 1; y < rows; y++) {
      canvas.drawLine(
        Offset(0, y * cellH),
        Offset(size.width, y * cellH),
        grid,
      );
    }

    // Portal wrap-around dashed inner frame hint
    if (portalMode) {
      final Paint portalPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.35)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      const double dash = 8;
      const double gap = 6;
      for (double x = 4; x < size.width - 4; x += dash + gap) {
        canvas.drawLine(Offset(x, 2), Offset(min(x + dash, size.width - 4), 2), portalPaint);
        canvas.drawLine(
          Offset(x, size.height - 2),
          Offset(min(x + dash, size.width - 4), size.height - 2),
          portalPaint,
        );
      }
      for (double y = 4; y < size.height - 4; y += dash + gap) {
        canvas.drawLine(Offset(2, y), Offset(2, min(y + dash, size.height - 4)), portalPaint);
        canvas.drawLine(
          Offset(size.width - 2, y),
          Offset(size.width - 2, min(y + dash, size.height - 4)),
          portalPaint,
        );
      }
    }

    // Obstacle bricks for Campaign mode
    if (obstacles.isNotEmpty) {
      final Paint wallFill = Paint()..color = theme.wallColor;
      final Paint wallHighlight = Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      for (final Point<int> wall in obstacles) {
        final Rect rect = Rect.fromLTWH(
          wall.x * cellW + 1.2,
          wall.y * cellH + 1.2,
          cellW - 2.4,
          cellH - 2.4,
        );
        final RRect rrect = RRect.fromRectAndRadius(
          rect,
          const Radius.circular(3.5),
        );
        canvas.drawRRect(rrect, wallFill);
        canvas.drawRRect(rrect, wallHighlight);
      }
    }

    // Standard berry food with soft glow & leaf highlight
    final Offset foodCenter = Offset(
      (food.x + 0.5) * cellW,
      (food.y + 0.5) * cellH,
    );
    canvas.drawCircle(
      foodCenter,
      minCell * 0.52,
      Paint()..color = const Color(0xFFFF5252).withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      foodCenter,
      minCell * 0.36,
      Paint()..color = const Color(0xFFFF5252),
    );
    canvas.drawCircle(
      Offset(foodCenter.dx - minCell * 0.1, foodCenter.dy - minCell * 0.1),
      minCell * 0.1,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Special timed food item
    if (specialFood != null) {
      final SpecialFood sp = specialFood!;
      final Offset spCenter = Offset(
        (sp.position.x + 0.5) * cellW,
        (sp.position.y + 0.5) * cellH,
      );
      final Color spColor = sp.type.color;

      // Outer glow
      canvas.drawCircle(
        spCenter,
        minCell * 0.58,
        Paint()..color = spColor.withValues(alpha: 0.25),
      );

      // Decay arc around special item
      final int msLeft = sp.expiresAt.difference(DateTime.now()).inMilliseconds;
      final double fraction = (msLeft / 9000.0).clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: spCenter, radius: minCell * 0.46),
        -pi / 2,
        2 * pi * fraction,
        false,
        Paint()
          ..color = spColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      if (sp.type == FoodType.frostGem) {
        // Diamond shape
        final double r = minCell * 0.34;
        final Path path = Path()
          ..moveTo(spCenter.dx, spCenter.dy - r)
          ..lineTo(spCenter.dx + r, spCenter.dy)
          ..lineTo(spCenter.dx, spCenter.dy + r)
          ..lineTo(spCenter.dx - r, spCenter.dy)
          ..close();
        canvas.drawPath(path, Paint()..color = spColor);
      } else if (sp.type == FoodType.doubleStar) {
        // 4-point star
        final double outer = minCell * 0.38;
        final double inner = minCell * 0.16;
        final Path star = Path();
        for (int i = 0; i < 8; i++) {
          final double r = i.isEven ? outer : inner;
          final double angle = (i * pi / 4) - pi / 2;
          final double px = spCenter.dx + cos(angle) * r;
          final double py = spCenter.dy + sin(angle) * r;
          if (i == 0) {
            star.moveTo(px, py);
          } else {
            star.lineTo(px, py);
          }
        }
        star.close();
        canvas.drawPath(star, Paint()..color = spColor);
      } else {
        // Golden Apple / Time Orb circle with inner shine
        canvas.drawCircle(
          spCenter,
          minCell * 0.34,
          Paint()..color = spColor,
        );
        canvas.drawCircle(
          Offset(spCenter.dx - minCell * 0.08, spCenter.dy - minCell * 0.08),
          minCell * 0.09,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      }
    }

    // Snake segments (draw tail -> head)
    for (int i = snake.length - 1; i >= 0; i--) {
      final Point<int> point = snake[i];
      final bool isHead = i == 0;
      final bool isTail = i == snake.length - 1 && snake.length > 2;
      final double inset = isHead ? 0.6 : (isTail ? 2.2 : 1.1);

      final Rect rect = Rect.fromLTWH(
        point.x * cellW + inset,
        point.y * cellH + inset,
        max(2, cellW - inset * 2),
        max(2, cellH - inset * 2),
      );

      final Color segColor;
      if (skin.isPrism) {
        segColor = _prismPalette[i % _prismPalette.length];
      } else {
        segColor = isHead ? skin.headColor : skin.bodyColor;
      }

      final RRect segRRect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(isHead ? minCell * 0.32 : 4.5),
      );
      canvas.drawRRect(
        segRRect,
        Paint()..color = shieldActive ? segColor.withValues(alpha: 0.78) : segColor,
      );

      if (shieldActive) {
        canvas.drawRRect(
          segRRect,
          Paint()
            ..color = const Color(0xFF38BDF8).withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      if (isHead) {
        _drawSnakeEyesAndTongue(canvas, rect, minCell);
      }
    }

    // Floating score / powerup popups
    final DateTime now = DateTime.now();
    for (final FloatingPopup popup in popups) {
      final double ageSec =
          now.difference(popup.createdAt).inMilliseconds / 1000.0;
      if (ageSec > 1.0) continue;

      final double opacity = (1.0 - ageSec).clamp(0.0, 1.0);
      final double yOffset = ageSec * cellH * 1.4;
      final Offset pos = Offset(
        (popup.gridPos.x + 0.5) * cellW,
        (popup.gridPos.y + 0.2) * cellH - yOffset,
      );

      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: popup.text,
          style: TextStyle(
            color: popup.color.withValues(alpha: opacity),
            fontSize: max(10, minCell * 0.55),
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: opacity * 0.8),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final double drawX = (pos.dx - tp.width / 2).clamp(
        2.0,
        max(2.0, size.width - tp.width - 2),
      );
      final double drawY = pos.dy.clamp(2.0, max(2.0, size.height - tp.height));
      tp.paint(canvas, Offset(drawX, drawY));
    }
  }

  void _drawSnakeEyesAndTongue(Canvas canvas, Rect headRect, double minCell) {
    final Offset c = headRect.center;
    final double eyeR = max(1.8, minCell * 0.13);
    final double pupilR = max(1.0, eyeR * 0.55);

    Offset e1;
    Offset e2;
    Offset tongueStart;
    Offset tongueMid;
    Offset tongueLeft;
    Offset tongueRight;

    switch (direction) {
      case Direction.right:
        e1 = Offset(c.dx + headRect.width * 0.18, c.dy - headRect.height * 0.22);
        e2 = Offset(c.dx + headRect.width * 0.18, c.dy + headRect.height * 0.22);
        tongueStart = Offset(headRect.right, c.dy);
        tongueMid = Offset(headRect.right + minCell * 0.18, c.dy);
        tongueLeft = Offset(tongueMid.dx + minCell * 0.11, c.dy - minCell * 0.09);
        tongueRight = Offset(tongueMid.dx + minCell * 0.11, c.dy + minCell * 0.09);
      case Direction.left:
        e1 = Offset(c.dx - headRect.width * 0.18, c.dy - headRect.height * 0.22);
        e2 = Offset(c.dx - headRect.width * 0.18, c.dy + headRect.height * 0.22);
        tongueStart = Offset(headRect.left, c.dy);
        tongueMid = Offset(headRect.left - minCell * 0.18, c.dy);
        tongueLeft = Offset(tongueMid.dx - minCell * 0.11, c.dy - minCell * 0.09);
        tongueRight = Offset(tongueMid.dx - minCell * 0.11, c.dy + minCell * 0.09);
      case Direction.up:
        e1 = Offset(c.dx - headRect.width * 0.22, c.dy - headRect.height * 0.18);
        e2 = Offset(c.dx + headRect.width * 0.22, c.dy - headRect.height * 0.18);
        tongueStart = Offset(c.dx, headRect.top);
        tongueMid = Offset(c.dx, headRect.top - minCell * 0.18);
        tongueLeft = Offset(c.dx - minCell * 0.09, tongueMid.dy - minCell * 0.11);
        tongueRight = Offset(c.dx + minCell * 0.09, tongueMid.dy - minCell * 0.11);
      case Direction.down:
        e1 = Offset(c.dx - headRect.width * 0.22, c.dy + headRect.height * 0.18);
        e2 = Offset(c.dx + headRect.width * 0.22, c.dy + headRect.height * 0.18);
        tongueStart = Offset(c.dx, headRect.bottom);
        tongueMid = Offset(c.dx, headRect.bottom + minCell * 0.18);
        tongueLeft = Offset(c.dx - minCell * 0.09, tongueMid.dy + minCell * 0.11);
        tongueRight = Offset(c.dx + minCell * 0.09, tongueMid.dy + minCell * 0.11);
    }

    final Paint tonguePaint = Paint()
      ..color = const Color(0xFFFF3B30)
      ..strokeWidth = max(1.4, minCell * 0.08)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tongueStart, tongueMid, tonguePaint);
    canvas.drawLine(tongueMid, tongueLeft, tonguePaint);
    canvas.drawLine(tongueMid, tongueRight, tonguePaint);

    final Paint whitePaint = Paint()..color = Colors.white;
    final Paint pupilPaint = Paint()..color = const Color(0xFF07131A);
    canvas.drawCircle(e1, eyeR, whitePaint);
    canvas.drawCircle(e2, eyeR, whitePaint);
    canvas.drawCircle(e1, pupilR, pupilPaint);
    canvas.drawCircle(e2, pupilR, pupilPaint);
  }

  @override
  bool shouldRepaint(covariant SnakePainter oldDelegate) => true;
}

class StagePreviewPainter extends CustomPainter {
  final Set<Point<int>> obstacles;
  final Color accent;

  const StagePreviewPainter({
    required this.obstacles,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double cellW = size.width / CampaignStage.cols;
    final double cellH = size.height / CampaignStage.rows;

    final Paint wallPaint = Paint()..color = accent.withValues(alpha: 0.85);
    for (final Point<int> wall in obstacles) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            wall.x * cellW + 0.5,
            wall.y * cellH + 0.5,
            max(1, cellW - 1),
            max(1, cellH - 1),
          ),
          const Radius.circular(1.5),
        ),
        wallPaint,
      );
    }

    // Mini snake indicator at spawn
    final Paint snakePaint = Paint()..color = const Color(0xFF00E6A0);
    for (int x = 3; x <= 5; x++) {
      canvas.drawRect(
        Rect.fromLTWH(x * cellW + 0.5, 10 * cellH + 0.5, cellW - 1, cellH - 1),
        snakePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StagePreviewPainter oldDelegate) => false;
}
