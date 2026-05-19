import 'package:flutter/material.dart';
import '../config/theme.dart';

class PrimaryButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool enabled;
  final double fontSize;
  final double verticalPadding;
  final double iconSize;

  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.enabled = true,
    this.fontSize = 20,
    this.verticalPadding = 20,
    this.iconSize = 28,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final opacity = widget.enabled ? 1.0 : 0.5;

    return Opacity(
      opacity: opacity,
      child: GestureDetector(
        onTapDown: widget.enabled ? (_) => setState(() => _pressing = true) : null,
        onTapUp: widget.enabled
            ? (_) {
                setState(() => _pressing = false);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: () => setState(() => _pressing = false),
        child: AnimatedScale(
          scale: _pressing ? 0.98 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: widget.verticalPadding),
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      colors: [AppTheme.darkPrimary, AppTheme.darkPrimaryDark],
                    )
                  : null,
              color: isDark ? null : AppTheme.lightPrimary,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFFFDE047) : AppTheme.lightPrimaryDark,
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? AppTheme.darkPrimary.withValues(alpha: 0.3)
                      : AppTheme.lightPrimary.withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: isDark ? const Color(0xFF09090B) : Colors.white,
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: widget.fontSize,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFF09090B) : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
