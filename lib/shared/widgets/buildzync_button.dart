import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tactile Premium Action Button matching BuildZync Owner Prototype
class BuildZyncButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isSecondary;
  final bool isOutlined;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;

  const BuildZyncButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isSecondary = false,
    this.isOutlined = false,
    this.isLoading = false,
    this.icon,
    this.height = 48,
    this.width,
    this.padding,
    this.shrinkWrap = false,
  });

  @override
  State<BuildZyncButton> createState() => _BuildZyncButtonState();
}

class _BuildZyncButtonState extends State<BuildZyncButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    Color bgColor;
    Color fgColor;
    Border? border;

    if (widget.isOutlined) {
      bgColor = Colors.transparent;
      fgColor = isEnabled ? AppColors.navy : AppColors.textMuted;
      border = Border.all(
        color: isEnabled
            ? AppColors.cardBorder
            : AppColors.cardBorder.withValues(alpha: 0.5),
        width: 1.25,
      );
    } else if (widget.isSecondary) {
      bgColor = isEnabled ? AppColors.navy : AppColors.cardBorder;
      fgColor = Colors.white;
    } else {
      bgColor = isEnabled ? AppColors.primary : AppColors.cardBorder;
      fgColor = Colors.white;
    }

    return AnimatedScale(
      scale: _isPressed && isEnabled ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOutQuad,
      child: Container(
        height: widget.height,
        width: widget.width ?? (widget.shrinkWrap ? null : double.infinity),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(11),
          border: border,
          boxShadow: !widget.isOutlined && isEnabled
              ? [
                  BoxShadow(
                    color: bgColor.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: isEnabled ? widget.onPressed : null,
            onTapDown: isEnabled ? (_) => setState(() => _isPressed = true) : null,
            onTapUp: isEnabled ? (_) => setState(() => _isPressed = false) : null,
            onTapCancel: isEnabled ? () => setState(() => _isPressed = false) : null,
            child: Padding(
              padding: widget.padding ??
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Center(
                child: widget.isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.isOutlined ? AppColors.navy : Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize:
                            widget.shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(
                              widget.icon,
                              size: 18,
                              color: fgColor,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              widget.text,
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.fontSizeButton,
                                fontWeight: FontWeight.w600,
                                color: fgColor,
                                letterSpacing: 0.1,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
