import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AppleColors {
  static const primary = CupertinoColors.systemBlue;
  static const success = CupertinoColors.systemGreen;
  static const warning = CupertinoColors.systemOrange;
  static const danger = CupertinoColors.systemRed;
  static const purple = CupertinoColors.systemIndigo;

  static const groupedBg = CupertinoColors.systemGroupedBackground;
  static const cardBg = CupertinoColors.secondarySystemGroupedBackground;
  static const fill = CupertinoColors.tertiarySystemFill;
  static const separator = CupertinoColors.separator;
  static const label = CupertinoColors.label;
  static const secondaryLabel = CupertinoColors.secondaryLabel;
  static const tertiaryLabel = CupertinoColors.tertiaryLabel;
}

class AppleFormat {
  static final _money = NumberFormat('#,##0.00');

  static String money(num? value, {String currency = 'LKR'}) {
    final v = (value ?? 0).toDouble();
    return '$currency ${_money.format(v)}';
  }

  static String number(num? value) {
    return NumberFormat('#,##0.##').format(value ?? 0);
  }
}

class AppleCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  const AppleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.backgroundColor,
  });

  @override
  State<AppleCard> createState() => _AppleCardState();
}

class _AppleCardState extends State<AppleCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoDynamicColor.resolve(
      widget.backgroundColor ?? AppleColors.cardBg,
      context,
    );
    final borderColor = CupertinoDynamicColor.resolve(
      AppleColors.separator,
      context,
    ).withValues(alpha: 0.28);

    final box = Container(
      margin: widget.margin,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 0.5),
      ),
      child: widget.child,
    );

    if (widget.onTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: box,
      ),
    );
  }
}

class AppleDivider extends StatelessWidget {
  final double indent;

  const AppleDivider({super.key, this.indent = 16});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      margin: EdgeInsets.only(left: indent),
      color: CupertinoDynamicColor.resolve(
        AppleColors.separator,
        context,
      ).withValues(alpha: 0.4),
    );
  }
}

class ApplePill extends StatelessWidget {
  final String text;
  final Color color;

  const ApplePill({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final resolved = CupertinoDynamicColor.resolve(color, context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: resolved,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}

class AppleSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const AppleSectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: CupertinoDynamicColor.resolve(
                  AppleColors.secondaryLabel,
                  context,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class ApplePrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? color;
  final IconData? icon;

  const ApplePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoDynamicColor.resolve(
      color ?? AppleColors.primary,
      context,
    );
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: CupertinoButton(
        color: bg,
        borderRadius: BorderRadius.circular(13),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        onPressed: loading
            ? null
            : () {
                if (onPressed != null) {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              },
        child: loading
            ? const CupertinoActivityIndicator(color: CupertinoColors.white)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: CupertinoColors.white),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      color: CupertinoColors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class AppleStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  const AppleStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 9999,
  });

  @override
  Widget build(BuildContext context) {
    final fill = CupertinoDynamicColor.resolve(AppleColors.fill, context);
    final labelColor = CupertinoDynamicColor.resolve(
      AppleColors.label,
      context,
    );
    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(36, 36),
            onPressed: value > min
                ? () {
                    HapticFeedback.selectionClick();
                    onChanged(value - 1);
                  }
                : null,
            child: Icon(
              CupertinoIcons.minus,
              size: 18,
              color: value > min ? AppleColors.primary : AppleColors.tertiaryLabel,
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: labelColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: const Size(36, 36),
            onPressed: value < max
                ? () {
                    HapticFeedback.selectionClick();
                    onChanged(value + 1);
                  }
                : null,
            child: Icon(
              CupertinoIcons.plus,
              size: 18,
              color: value < max ? AppleColors.primary : AppleColors.tertiaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class AppleEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const AppleEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 46,
              color: CupertinoDynamicColor.resolve(
                AppleColors.tertiaryLabel,
                context,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: CupertinoDynamicColor.resolve(
                  AppleColors.secondaryLabel,
                  context,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAppleAlert(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showCupertinoDialog<void>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(message),
      ),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
