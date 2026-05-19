import 'package:flutter/material.dart';

class LandmarkDot extends StatelessWidget {
  final String? label;
  final Color color;
  final bool showLabel;
  final bool isActive;
  final bool isDimmed;

  const LandmarkDot({
    super.key,
    this.label,
    required this.color,
    this.showLabel = true,
    this.isActive = false,
    this.isDimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final dotSize = isActive ? 16.0 : 12.0;
    final opacity = isDimmed ? 0.4 : 1.0;

    // Use a SizedBox with the dot size so positioning is always based on the dot center.
    // The label overflows below via Clip.none and doesn't affect layout size.
    return SizedBox(
      width: dotSize,
      height: dotSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The dot circle
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: color.withValues(alpha: opacity),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: opacity), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5 * opacity),
                  blurRadius: isActive ? 8 : 4,
                ),
                if (isActive)
                  BoxShadow(
                    color: color.withValues(alpha: 0.6),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
              ],
            ),
          ),
          // The label, positioned below the dot and centered horizontally.
          // Uses FractionalTranslation so it doesn't affect the SizedBox layout.
          if (showLabel && label != null)
            Positioned(
              top: dotSize + 4,
              left: dotSize / 2,
              child: FractionalTranslation(
                translation: const Offset(-0.5, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isActive
                        ? color.withValues(alpha: 0.9)
                        : Colors.black.withValues(alpha: 0.7 * opacity),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    label!,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: opacity),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
