import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// 1px separator.
class Hairline extends StatelessWidget {
  const Hairline({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: color ?? TlbColors.of(context).hairline);
  }
}

/// Plain tap target — no Material splash anywhere in this design.
class Tappable extends StatelessWidget {
  const Tappable({super.key, required this.onTap, this.onLongPress, required this.child});
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: child,
    );
  }
}

/// Primary button: ink background, paper text — never umber.
class InkButton extends StatelessWidget {
  const InkButton({super.key, required this.label, required this.onTap, this.expand = true});
  final String label;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    final button = Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 28),
      color: c.ink,
      alignment: Alignment.center,
      child: Text(
        label,
        style: TlbType.sans(size: 16, weight: FontWeight.w600, color: c.bg),
      ),
    );
    return Tappable(
      onTap: onTap,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Secondary button: 1px hairline border.
class HairlineButton extends StatelessWidget {
  const HairlineButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Tappable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: c.hairline)),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TlbType.sans(size: 16, weight: FontWeight.w500, color: c.ink),
        ),
      ),
    );
  }
}

/// Striped tile = photo placeholder. Real user photos render here.
class StripedTile extends StatelessWidget {
  const StripedTile({
    super.key,
    this.label,
    this.stripeWidth = 8,
    this.stripeA,
    this.stripeB,
    this.borderColor,
    this.labelStyle,
    this.showStripes = true,
  });

  final String? label;
  final double stripeWidth;
  final Color? stripeA;
  final Color? stripeB;
  final Color? borderColor;
  final TextStyle? labelStyle;
  final bool showStripes;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: borderColor ?? c.hairline)),
      child: CustomPaint(
        painter: showStripes
            ? _StripePainter(
                a: stripeA ?? c.surface,
                b: stripeB ?? c.bg,
                stripe: stripeWidth,
              )
            : null,
        child: Center(
          child: label == null
              ? null
              : Text(
                  label!,
                  style: labelStyle ?? TlbType.mono(size: 8, lsEm: 0, weight: FontWeight.w400, color: c.muted),
                  textAlign: TextAlign.center,
                ),
        ),
      ),
    );
  }
}

/// 45° repeating stripes, like `repeating-linear-gradient(45deg, a 0 w, b w 2w)`.
class _StripePainter extends CustomPainter {
  _StripePainter({required this.a, required this.b, required this.stripe});
  final Color a;
  final Color b;
  final double stripe;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(rect, Paint()..color = a);
    final paintB = Paint()..color = b;
    // Band width measured along the gradient axis; project onto x.
    final w = stripe * 1.41421356;
    final period = w * 2;
    for (var x = -size.height - period; x < size.width + size.height; x += period) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height, 0)
        ..lineTo(x + size.height + w, 0)
        ..lineTo(x + w, size.height)
        ..close();
      canvas.drawPath(path, paintB);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripePainter old) =>
      old.a != a || old.b != b || old.stripe != stripe;
}

/// The umber book-spine glyph (sign-in, spec header).
class SpineGlyph extends StatelessWidget {
  const SpineGlyph({super.key, this.width = 34, this.height = 46});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(2),
          right: Radius.circular(5),
        ),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(width: 3, color: Colors.black.withValues(alpha: 0.18)),
      ),
    );
  }
}

/// Stacked-pages glyph for the empty trip list.
class StackedPagesGlyph extends StatelessWidget {
  const StackedPagesGlyph({super.key, this.width = 74, this.height = 96});
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = TlbColors.of(context);
    Widget sheet({Color? fill, double inset = 0}) => Container(
          decoration: BoxDecoration(
            color: fill ?? c.surface,
            border: Border.all(color: c.hairline),
          ),
        );
    return SizedBox(
      width: width + 8,
      height: height + 8,
      child: Stack(
        children: [
          Positioned(left: 8, top: 8, width: width, height: height, child: sheet()),
          Positioned(left: 4, top: 4, width: width, height: height, child: sheet()),
          Positioned(
            left: 0,
            top: 0,
            width: width,
            height: height,
            child: Container(
              decoration: BoxDecoration(
                color: c.bg,
                border: Border.all(color: c.hairline),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(width: 4, color: c.surface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
