import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

/// The quiet floating header inside the book: "‹ Trips" left, sync label
/// right (Save on a brand-new book). It fades after a moment of stillness
/// and returns on any touch; the book decides visibility.
class FloatingHeader extends StatelessWidget {
  const FloatingHeader({
    super.key,
    required this.visible,
    required this.onPaper,
    required this.isNew,
    required this.sync,
    required this.onBack,
    required this.onSave,
  });

  final bool visible;

  /// Paper pages get muted ink; the cover gets cream.
  final bool onPaper;
  final bool isNew;
  final SyncState sync;
  final VoidCallback onBack;
  final VoidCallback onSave;

  String get _syncLabel => switch (sync) {
        SyncState.synced => '', // silence is success
        SyncState.saving => 'Saving…',
        SyncState.pending => 'Still saving — changes are safe on this device',
      };

  @override
  Widget build(BuildContext context) {
    final color = onPaper ? BookColors.mutedOnPaper : BookColors.paperAlpha(0.8);
    final saveColor = onPaper ? BookColors.text : BookColors.paper;

    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !visible,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Tappable(
              onTap: onBack,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  '‹ Trips',
                  style: TlbType.sans(size: 15, weight: FontWeight.w500, color: color),
                ),
              ),
            ),
            const Spacer(),
            if (isNew)
              Tappable(
                onTap: onSave,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Save',
                    style: TlbType.sans(size: 15, weight: FontWeight.w600, color: saveColor),
                  ),
                ),
              )
            else
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    _syncLabel,
                    textAlign: TextAlign.right,
                    style: TlbType.sans(size: 12, color: color),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
