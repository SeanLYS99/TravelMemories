import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'pagination.dart';

/// Printed-page chrome shared by every paper page: paper background, mono
/// running head, centered folio at the foot, and the inset spine shadow.
/// The body is clipped — pagination guarantees fit, the clip only guards
/// transient editing states.
class BookPageScaffold extends StatelessWidget {
  const BookPageScaffold({
    super.key,
    required this.headLeft,
    required this.headRight,
    required this.folio,
    required this.child,
  });

  final String headLeft;
  final String headRight;
  final String folio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BookColors.paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BookLayout.margin,
                  BookLayout.headTop,
                  BookLayout.margin,
                  BookLayout.headGap,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(headLeft, style: BookStyles.head),
                    Text(headRight, style: BookStyles.head),
                  ],
                ),
              ),
              Expanded(
                child: ClipRect(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: BookLayout.margin),
                    child: child,
                  ),
                ),
              ),
              const SizedBox(height: BookLayout.footGap),
              Padding(
                padding: const EdgeInsets.only(bottom: BookLayout.footPad),
                child: Center(child: Text(folio, style: BookStyles.folio)),
              ),
            ],
          ),
          const SpineShade(),
        ],
      ),
    );
  }
}

/// Inset spine shadow, approximated with a left-edge gradient overlay.
class SpineShade extends StatelessWidget {
  const SpineShade({super.key, this.color, this.width = 18});
  final Color? color;
  final double width;

  @override
  Widget build(BuildContext context) {
    final shade = color ?? const Color(0xFF2B2A27).withValues(alpha: 0.08);
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: width,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [shade, shade.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
