import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/models/drink_log.dart';
import '../../../data/models/summary.dart';
import '../../../shared/format.dart';
import '../../../shared/widgets/surface_card.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key, required this.summary, required this.logs});

  final Summary summary;
  final List<DrinkLog> logs;

  @override
  Widget build(BuildContext context) {
    final percent = (summary.progress * 100).round();
    final remaining = math.max(0, summary.dailyGoalMl - summary.totalEffectiveMl);
    final reached = remaining == 0 && summary.dailyGoalMl > 0;
    final lastAt = logs.isEmpty
        ? null
        : logs.map((l) => l.loggedAt).reduce((a, b) => a.isAfter(b) ? a : b).toLocal();

    return SurfaceCard(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFF1FAFD)],
      ),
      child: Column(children: [
        SectionTitle(
          '상쾌한 수분 밸런스',
          icon: Icons.water_drop,
          trailing: PillLabel(reached ? '목표 달성' : '수분 충전 중', icon: Icons.auto_awesome),
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(end: summary.progress.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, level, _) => _HydrationDrop(
            level: level,
            percent: percent,
            totalMl: summary.totalEffectiveMl,
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Text('일일 목표 ${formatMl(summary.dailyGoalMl)}',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const Spacer(),
          Text(
            reached ? '오늘 목표 달성!' : '${formatMl(remaining)} 남음',
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primaryDeep),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _StatTile(icon: Icons.flag_outlined, label: '남은 수분', value: formatMl(remaining)),
          const SizedBox(width: 8),
          _StatTile(icon: Icons.local_cafe_outlined, label: '마신 횟수', value: '${logs.length}잔'),
          const SizedBox(width: 8),
          _StatTile(icon: Icons.schedule, label: '마지막 기록', value: lastAt == null ? '-' : formatTime(lastAt)),
        ]),
      ]),
    );
  }
}

class _HydrationDrop extends StatelessWidget {
  const _HydrationDrop({required this.level, required this.percent, required this.totalMl});

  final double level;
  final int percent;
  final int totalMl;

  @override
  Widget build(BuildContext context) {
    final onWater = level > 0.42;
    final textColor = onWater ? Colors.white : AppColors.primaryDeep;
    return SizedBox(
      width: 168,
      height: 248,
      child: Stack(alignment: Alignment.center, children: [
        Positioned.fill(child: CustomPaint(painter: _DropPainter(level))),
        Positioned(
          top: 132,
          child: Column(children: [
            Text('오늘 마신 양', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: textColor)),
            const SizedBox(height: 2),
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Text(
                formatNumber(totalMl),
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: textColor, letterSpacing: -1.2),
              ),
              const SizedBox(width: 2),
              Text('ml', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textColor)),
            ]),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: onWater ? Colors.white.withValues(alpha: 0.25) : AppColors.primaryTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$percent%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textColor)),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// 앱 로고의 dropPath보다 폭을 줄이고 꼭지를 길게 뺀 게이지 전용 물방울.
Path _slimDropPath(Size size) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.5, 0)
    ..cubicTo(w * 0.56, h * 0.16, w, h * 0.42, w, h * 0.67)
    ..cubicTo(w, h * 0.88, w * 0.78, h, w * 0.5, h)
    ..cubicTo(w * 0.22, h, 0, h * 0.88, 0, h * 0.67)
    ..cubicTo(0, h * 0.42, w * 0.44, h * 0.16, w * 0.5, 0)
    ..close();
}

class _DropPainter extends CustomPainter {
  _DropPainter(this.level);

  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    final drop = _slimDropPath(size);
    canvas.drawPath(
      drop,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4FBFE), Color(0xFFDDF2FA)],
        ).createShader(Offset.zero & size),
    );

    if (level > 0) {
      canvas.save();
      canvas.clipPath(drop);
      final top = size.height * (1 - level);
      final amplitude = level >= 1 ? 0.0 : 6.0;
      final wave = Path()..moveTo(0, top);
      for (var x = 0.0; x <= size.width; x += 4) {
        wave.lineTo(x, top + math.sin(x / size.width * 2 * math.pi) * amplitude);
      }
      wave
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        wave,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4CC6F2), AppColors.primary, Color(0xFF0B86B5)],
          ).createShader(Offset(0, top) & Size(size.width, size.height - top)),
      );
      final bubble = Paint()..color = Colors.white.withValues(alpha: 0.7);
      canvas.drawCircle(Offset(size.width * 0.3, size.height * 0.9), 3.5, bubble);
      canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.86), 5, bubble);
      canvas.restore();
    }

    canvas.drawPath(
      drop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.primaryLight.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _DropPainter oldDelegate) => oldDelegate.level != level;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(color: AppColors.surfaceLow, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: AppColors.primaryTint,
              child: Icon(icon, size: 17, color: AppColors.primaryDeep),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            FittedBox(
              child: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      );
}
