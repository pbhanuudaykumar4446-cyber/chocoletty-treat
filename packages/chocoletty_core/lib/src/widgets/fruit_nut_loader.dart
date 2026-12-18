import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/chocoletty_theme.dart';

class FruitNutOption {
  const FruitNutOption({
    required this.name,
    required this.accent,
    required this.icon,
  });

  final String name;
  final Color accent;
  final IconData icon;
}

/// Ultra-fast (<1s) themed fruit & nut loader.
/// Cycles a different fruit/nut on each invocation and never shows the brand logo.
class FruitNutLoader {
  static int _callCounter = 0;

  static const List<FruitNutOption> items = [
    FruitNutOption(
      name: 'Pistachio Crunch',
      accent: Color(0xFF4F8A4B),
      icon: Icons.eco_rounded,
    ),
    FruitNutOption(
      name: 'Roasted Hazelnut',
      accent: Color(0xFF8B542F),
      icon: Icons.grain_rounded,
    ),
    FruitNutOption(
      name: 'Wild Raspberry',
      accent: Color(0xFFA33952),
      icon: Icons.spa_rounded,
    ),
    FruitNutOption(
      name: 'Toasted Almond',
      accent: Color(0xFFC68B45),
      icon: Icons.water_drop_rounded,
    ),
    FruitNutOption(
      name: 'Cacao Pod',
      accent: Color(0xFF4B281B),
      icon: Icons.energy_savings_leaf_rounded,
    ),
    FruitNutOption(
      name: 'Caramel Walnut',
      accent: Color(0xFFB56E2B),
      icon: Icons.filter_vintage_rounded,
    ),
  ];

  static Future<void> runQuick(
    BuildContext context, {
    Duration duration = const Duration(milliseconds: 550),
  }) async {
    final option = items[_callCounter % items.length];
    _callCounter++;

    final completer = Completer<void>();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: ChocolettyColors.cocoaDark.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (dialogContext, _, __) {
        Future.delayed(duration, () {
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
          if (!completer.isCompleted) completer.complete();
        });
        return Center(
          child: Material(
            color: Colors.transparent,
            child: _FruitNutSpinnerCard(option: option),
          ),
        );
      },
    );
    return completer.future;
  }
}

class _FruitNutSpinnerCard extends StatefulWidget {
  const _FruitNutSpinnerCard({required this.option});

  final FruitNutOption option;

  @override
  State<_FruitNutSpinnerCard> createState() => _FruitNutSpinnerCardState();
}

class _FruitNutSpinnerCardState extends State<_FruitNutSpinnerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(
        color: ChocolettyColors.creamCanvas,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ChocolettyColors.caramelGold, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(
            turns: _ctrl,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: widget.option.accent.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: widget.option.accent, width: 2),
              ),
              child: Icon(
                widget.option.icon,
                color: widget.option.accent,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.option.name,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: ChocolettyColors.cocoaDark,
            ),
          ),
        ],
      ),
    );
  }
}
