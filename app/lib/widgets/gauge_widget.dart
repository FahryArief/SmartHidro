import 'dart:math';
import 'package:flutter/material.dart';
import '../config/theme.dart';

class GaugeWidget extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final double optimalMin;
  final double optimalMax;
  final String title;
  final String unit;
  final String status;
  final IconData icon;

  const GaugeWidget({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.optimalMin,
    required this.optimalMax,
    required this.title,
    required this.unit,
    required this.status,
    required this.icon,
  });

  @override
  State<GaugeWidget> createState() => _GaugeWidgetState();
}

class _GaugeWidgetState extends State<GaugeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _previousValue = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: widget.value).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(GaugeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
      _animation = Tween<double>(begin: _previousValue, end: widget.value)
          .animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getStatusColor() {
    if (widget.value >= widget.optimalMin && widget.value <= widget.optimalMax) {
      return AppColors.accentGreen;
    } else if (widget.value < widget.optimalMin * 0.7 ||
        widget.value > widget.optimalMax * 1.4) {
      return AppColors.accentRed;
    } else {
      return AppColors.accentYellow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderPrimary),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              Icon(widget.icon, size: 14, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 8),

          // Gauge
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return SizedBox(
                width: 180,
                height: 110,
                child: CustomPaint(
                  painter: GaugePainter(
                    value: _animation.value,
                    min: widget.min,
                    max: widget.max,
                    optimalMin: widget.optimalMin,
                    optimalMax: widget.optimalMax,
                    color: statusColor,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 4),

          // Value
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: widget.value.toStringAsFixed(
                    widget.unit == '%' ? 0 : 1,
                  ),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.unit.isNotEmpty)
                  TextSpan(
                    text: widget.unit,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),

          // Status
          Text(
            widget.status,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: statusColor,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class GaugePainter extends CustomPainter {
  final double value;
  final double min;
  final double max;
  final double optimalMin;
  final double optimalMax;
  final Color color;

  GaugePainter({
    required this.value,
    required this.min,
    required this.max,
    required this.optimalMin,
    required this.optimalMax,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 5);
    final radius = size.width / 2 - 15;
    const lineWidth = 12.0;
    const startAngle = pi;
    const sweepAngle = pi;

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Optimal range highlight
    final optMinAngle = ((optimalMin - min) / (max - min)) * pi;
    final optMaxAngle = ((optimalMax - min) / (max - min)) * pi;

    final optPaint = Paint()
      ..color = AppColors.accentGreen.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth + 8;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle + optMinAngle,
      optMaxAngle - optMinAngle,
      false,
      optPaint,
    );

    // Value arc
    final valueRatio = ((value - min) / (max - min)).clamp(0.0, 1.0);
    final valueSweep = valueRatio * pi;

    final valuePaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: startAngle,
        endAngle: startAngle + pi,
        colors: [
          color.withValues(alpha: 0.25),
          color,
          color,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      valueSweep,
      false,
      valuePaint,
    );

    // Glow
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth + 10
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      valueSweep,
      false,
      glowPaint,
    );

    // Needle dot
    final needleAngle = startAngle + valueSweep;
    final needleX = center.dx + radius * cos(needleAngle);
    final needleY = center.dy + radius * sin(needleAngle);

    canvas.drawCircle(
      Offset(needleX, needleY),
      6,
      Paint()..color = color.withValues(alpha: 0.3),
    );
    canvas.drawCircle(
      Offset(needleX, needleY),
      3,
      Paint()..color = Colors.white,
    );

    // Scale marks
    for (int i = 0; i <= 10; i++) {
      final angle = startAngle + (i / 10) * pi;
      final innerR = radius - lineWidth / 2 - 6;
      final outerR = radius - lineWidth / 2 - 2;

      canvas.drawLine(
        Offset(center.dx + innerR * cos(angle), center.dy + innerR * sin(angle)),
        Offset(center.dx + outerR * cos(angle), center.dy + outerR * sin(angle)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) {
    return oldDelegate.value != value || oldDelegate.color != color;
  }
}
