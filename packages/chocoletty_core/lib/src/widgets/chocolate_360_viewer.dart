import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/chocolate_models.dart';
import '../theme/chocoletty_theme.dart';

/// Interactive 360-degree 3D viewer showcasing the actual product image or foil seal.
class Chocolate360Viewer extends StatefulWidget {
  const Chocolate360Viewer({
    super.key,
    required this.title,
    required this.cocoaBase,
    required this.sealType,
    this.imageAssetPath,
    this.customSealText = 'CHOCOLETTY SEAL',
  });

  final String title;
  final CocoaBase cocoaBase;
  final SealType sealType;
  final String? imageAssetPath;
  final String customSealText;

  @override
  State<Chocolate360Viewer> createState() => _Chocolate360ViewerState();
}

class _Chocolate360ViewerState extends State<Chocolate360Viewer>
    with SingleTickerProviderStateMixin {
  double _yawRadians = 0.35;
  double _pitchRadians = -0.15;
  bool _autoRotate = true;
  bool _showProductFace = true;
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..addListener(() {
        if (_autoRotate && mounted) {
          setState(() {
            _yawRadians = (_yawRadians + 0.018) % (math.pi * 2);
          });
        }
      });
    _spinController.repeat();
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  int get _angleDegrees =>
      (((_yawRadians * 180 / math.pi) % 360) + 360).round() % 360;

  @override
  Widget build(BuildContext context) {
    final normalizedCos = math.cos(_yawRadians);
    final showingFront = normalizedCos >= 0;
    final lightBase = widget.cocoaBase == CocoaBase.whiteVanilla;
    final faceTextColor =
        lightBase ? ChocolettyColors.cocoaDark : Colors.white;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF6EDE2), Color(0xFFEADACB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDEC8B1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ChocolettyColors.cocoaDark,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '360° 3D VIEW • $_angleDegrees°',
                  style: const TextStyle(
                    color: ChocolettyColors.goldHighlight,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              FilterChip(
                label: Text(_showProductFace ? 'Bar View' : 'Foil Seal'),
                selected: _showProductFace,
                onSelected: (v) => setState(() => _showProductFace = v),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: _autoRotate ? 'Pause Spin' : 'Auto Spin',
                onPressed: () => setState(() => _autoRotate = !_autoRotate),
                icon: Icon(
                  _autoRotate ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _autoRotate = false;
                _yawRadians += details.delta.dx * 0.015;
                _pitchRadians = (_pitchRadians - details.delta.dy * 0.008)
                    .clamp(-0.55, 0.55);
              });
            },
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: Center(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0014)
                    ..rotateX(_pitchRadians)
                    ..rotateY(_yawRadians),
                  child: Container(
                    width: 245,
                    height: 160,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: widget.cocoaBase.color,
                      boxShadow: [
                        BoxShadow(
                          color: ChocolettyColors.cocoaDark
                              .withValues(alpha: 0.30),
                          blurRadius: 24,
                          offset: Offset(math.sin(_yawRadians) * 14, 14),
                        ),
                      ],
                      border: Border.all(
                        color: ChocolettyColors.goldHighlight,
                        width: 2,
                      ),
                    ),
                    child: showingFront
                        ? _buildFrontFace(faceTextColor)
                        : Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(math.pi),
                            child: _buildBackFace(faceTextColor),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                size: 16,
                color: ChocolettyColors.mutedText,
              ),
              const SizedBox(width: 6),
              const Text(
                'Drag left/right or tilt to rotate 360°',
                style: TextStyle(
                  fontSize: 12,
                  color: ChocolettyColors.mutedText,
                ),
              ),
              const Spacer(),
              Text(
                widget.sealType.badgeText,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: ChocolettyColors.berrySeal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFrontFace(Color faceTextColor) {
    if (_showProductFace && widget.imageAssetPath != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.imageAssetPath!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildSealCard(),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              color: Colors.black.withValues(alpha: 0.55),
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return _buildSealCard();
  }

  Widget _buildSealCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFD69F52), Color(0xFF9F6823), Color(0xFFEAC27E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: ChocolettyColors.cocoaDark,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              widget.customSealText,
              style: const TextStyle(
                color: ChocolettyColors.goldHighlight,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const Spacer(),
          Text(
            widget.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ChocolettyColors.cocoaDark,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.cocoaBase.label} • ${widget.sealType.label}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ChocolettyColors.cocoaRich,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackFace(Color faceTextColor) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CHOCOLETTY TREAT • TAMPER SEAL',
            style: TextStyle(
              color: faceTextColor.withValues(alpha: 0.8),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          Text(
            'Tasting: ${widget.cocoaBase.tastingNote}',
            style: TextStyle(
              color: faceTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Freshness Lock: ${widget.sealType.freshnessDays} Days • Batch Tempered 31.5°C',
            style: TextStyle(
              color: faceTextColor.withValues(alpha: 0.85),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
