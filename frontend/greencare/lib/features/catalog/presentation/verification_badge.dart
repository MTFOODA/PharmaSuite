import 'package:greencare/app/pharma_icon.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// حالة المصدر لا تمنح أهلية بيع؛ لا ترفع الواجهة منتجاً إلى موثق دون مراجعة خادمية.
class VerificationBadge extends StatelessWidget {
  const VerificationBadge({required this.status, super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final (label, icon) = switch (status) {
      'verified' => (s.verified, Icons.verified_outlined),
      'pending' => (s.pendingPharmacistReview, Icons.pending_actions_outlined),
      'rejected' => (s.verificationRejected, Icons.block_outlined),
      'restricted' => (s.verificationRestricted, Icons.lock_outline),
      _ => (s.unverified, Icons.help_outline),
    };
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: status == 'verified'
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PharmaIcon(icon, size: 16),
            const SizedBox(width: 6),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}
