import 'package:flutter/material.dart';

import '../models/chocolate_models.dart';
import '../theme/chocoletty_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class CocoaSwatchBadge extends StatelessWidget {
  const CocoaSwatchBadge({
    super.key,
    required this.cocoaBase,
    this.compact = false,
  });

  final CocoaBase cocoaBase;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: cocoaBase.color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${cocoaBase.cocoaPercent}% Cacao',
        style: TextStyle(
          color: cocoaBase == CocoaBase.whiteVanilla
              ? ChocolettyColors.cocoaDark
              : Colors.white,
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class MetricSummaryCard extends StatelessWidget {
  const MetricSummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accentColor = ChocolettyColors.cocoaDark,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: accentColor),
                ),
                const Spacer(),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ChocolettyColors.mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ChocolettyColors.cocoaDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: ChocolettyColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductionPipelineBar extends StatelessWidget {
  const ProductionPipelineBar({
    super.key,
    required this.currentStage,
  });

  final ProductionStage currentStage;

  @override
  Widget build(BuildContext context) {
    const stages = ProductionStage.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(stages.length, (i) {
            final stage = stages[i];
            final isCompleted = i < currentStage.index;
            final isCurrent = i == currentStage.index;
            final barColor = isCompleted
                ? ChocolettyColors.mintVerified
                : isCurrent
                    ? ChocolettyColors.caramelGold
                    : const Color(0xFFE5D7C8);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == stages.length - 1 ? 0 : 4),
                child: Column(
                  children: [
                    Container(
                      height: 7,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stage.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w500,
                        color: isCurrent
                            ? ChocolettyColors.cocoaDark
                            : ChocolettyColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class OrderTrackingTimeline extends StatelessWidget {
  const OrderTrackingTimeline({
    super.key,
    required this.currentStage,
  });

  final OrderStage currentStage;

  @override
  Widget build(BuildContext context) {
    const stages = OrderStage.values;
    return Column(
      children: List.generate(stages.length, (i) {
        final stage = stages[i];
        final done = i <= currentStage.index;
        final isCurrent = i == currentStage.index;
        final dotColor = done
            ? (isCurrent
                ? ChocolettyColors.caramelGold
                : ChocolettyColors.mintVerified)
            : const Color(0xFFD9C9B8);

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: done ? dotColor : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dotColor,
                      width: 2,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                      : null,
                ),
                if (i != stages.length - 1)
                  Container(
                    width: 2,
                    height: 26,
                    color: i < currentStage.index
                        ? ChocolettyColors.mintVerified
                        : const Color(0xFFE6D9CA),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stage.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w600,
                        color: done
                            ? ChocolettyColors.cocoaDark
                            : ChocolettyColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stage.customerMessage,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ChocolettyColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
