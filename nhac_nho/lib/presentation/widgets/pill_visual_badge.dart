// Biểu tượng trực quan hình dạng & màu sắc viên thuốc (không cần ảnh ngoài), dễ nhận diện cho người lớn tuổi.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/medication_item.dart';

class PillVisualBadge extends StatelessWidget {
  const PillVisualBadge({
    super.key,
    required this.form,
    required this.pillColor,
    this.size = 44,
  });

  final MedicationForm form;
  final PillColor pillColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fill = Color(pillColor.colorValue);
    final outline = isDark
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFF2D2342).withValues(alpha: 0.65);
    final bgTint = pillColor == PillColor.white
        ? (isDark ? const Color(0xFF2D2A36) : const Color(0xFFF0EAE4))
        : fill.withValues(alpha: isDark ? 0.22 : 0.16);

    return Semantics(
      label: '${form.displayName}, ${pillColor.label}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgTint,
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(
            color: pillColor == PillColor.white
                ? outline.withValues(alpha: 0.35)
                : fill.withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
        padding: EdgeInsets.all(size * 0.18),
        child: CustomPaint(
          painter: _MedicationShapePainter(
            form: form,
            fillColor: fill,
            outlineColor: outline,
            isWhitePill: pillColor == PillColor.white,
          ),
        ),
      ),
    );
  }
}

class _MedicationShapePainter extends CustomPainter {
  const _MedicationShapePainter({
    required this.form,
    required this.fillColor,
    required this.outlineColor,
    required this.isWhitePill,
  });

  final MedicationForm form;
  final Color fillColor;
  final Color outlineColor;
  final bool isWhitePill;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.width * 0.085).clamp(1.4, 2.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final center = Offset(size.width / 2, size.height / 2);

    switch (form) {
      case MedicationForm.tablet:
        final radius = size.shortestSide * 0.42;
        canvas.drawCircle(center, radius, fillPaint);
        canvas.drawCircle(center, radius, strokePaint);
        // Rãnh bẻ thuốc chéo nhẹ
        final delta = radius * 0.58;
        canvas.drawLine(
          Offset(center.dx - delta, center.dy + delta * 0.45),
          Offset(center.dx + delta, center.dy - delta * 0.45),
          strokePaint,
        );

      case MedicationForm.capsule:
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-math.pi / 4);
        final w = size.width * 0.92;
        final h = size.height * 0.44;
        final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
        final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));

        // Nửa trái màu chính, nửa phải màu sáng tương phản
        canvas.save();
        canvas.clipRRect(rrect);
        canvas.drawRect(
          Rect.fromLTWH(-w / 2, -h / 2, w / 2, h),
          fillPaint,
        );
        final secondHalfPaint = Paint()
          ..color = isWhitePill ? const Color(0xFFE2E8F0) : Colors.white
          ..style = PaintingStyle.fill;
        canvas.drawRect(
          Rect.fromLTWH(0, -h / 2, w / 2, h),
          secondHalfPaint,
        );
        canvas.restore();

        canvas.drawRRect(rrect, strokePaint);
        canvas.drawLine(Offset(0, -h / 2), Offset(0, h / 2), strokePaint);
        canvas.restore();

      case MedicationForm.syrup:
        // Chai siro có nắp và nhãn
        final capRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * 0.34,
            size.height * 0.06,
            size.width * 0.32,
            size.height * 0.16,
          ),
          const Radius.circular(3),
        );
        final bodyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * 0.22,
            size.height * 0.26,
            size.width * 0.56,
            size.height * 0.68,
          ),
          Radius.circular(size.width * 0.14),
        );
        canvas.drawRRect(bodyRect, fillPaint);
        canvas.drawRRect(bodyRect, strokePaint);
        canvas.drawRRect(capRect, Paint()..color = outlineColor);
        final labelRect = Rect.fromLTWH(
          size.width * 0.32,
          size.height * 0.48,
          size.width * 0.36,
          size.height * 0.24,
        );
        canvas.drawRect(
          labelRect,
          Paint()..color = Colors.white.withValues(alpha: 0.85),
        );
        canvas.drawRect(labelRect, strokePaint..strokeWidth = 1.2);

      case MedicationForm.powder:
        // Gói bột có viền răng cưa/gấp phía trên
        final sachet = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * 0.14,
            size.height * 0.14,
            size.width * 0.72,
            size.height * 0.72,
          ),
          Radius.circular(size.width * 0.12),
        );
        canvas.drawRRect(sachet, fillPaint);
        canvas.drawRRect(sachet, strokePaint);
        canvas.drawLine(
          Offset(size.width * 0.18, size.height * 0.30),
          Offset(size.width * 0.82, size.height * 0.30),
          strokePaint,
        );
        // Dấu cộng nhỏ ở giữa gói
        final c = Offset(size.width * 0.5, size.height * 0.58);
        final arm = size.width * 0.11;
        canvas.drawLine(
          Offset(c.dx - arm, c.dy),
          Offset(c.dx + arm, c.dy),
          strokePaint,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - arm),
          Offset(c.dx, c.dy + arm),
          strokePaint,
        );

      case MedicationForm.drops:
        // Hình giọt nước / thuốc nhỏ mắt
        final path = Path()
          ..moveTo(size.width * 0.5, size.height * 0.10)
          ..quadraticBezierTo(
            size.width * 0.86,
            size.height * 0.54,
            size.width * 0.5,
            size.height * 0.88,
          )
          ..quadraticBezierTo(
            size.width * 0.14,
            size.height * 0.54,
            size.width * 0.5,
            size.height * 0.10,
          )
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);

      case MedicationForm.topical:
        // Tuýp kem bôi ngoài
        final tube = Path()
          ..moveTo(size.width * 0.22, size.height * 0.16)
          ..lineTo(size.width * 0.78, size.height * 0.16)
          ..lineTo(size.width * 0.66, size.height * 0.74)
          ..lineTo(size.width * 0.34, size.height * 0.74)
          ..close();
        canvas.drawPath(tube, fillPaint);
        canvas.drawPath(tube, strokePaint);
        final nozzle = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * 0.40,
            size.height * 0.74,
            size.width * 0.20,
            size.height * 0.16,
          ),
          const Radius.circular(3),
        );
        canvas.drawRRect(nozzle, Paint()..color = outlineColor);
    }
  }

  @override
  bool shouldRepaint(covariant _MedicationShapePainter oldDelegate) {
    return oldDelegate.form != form ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.outlineColor != outlineColor;
  }
}
