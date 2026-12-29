import 'package:flutter/material.dart';
import 'localisation.dart';

/// Call from a blocked back gesture. Never interrupt a successful save.
Future<void> leaveDraft(BuildContext context, {required bool changed}) async {
  if (ModalRoute.of(context)?.isCurrent != true) return;
  if (changed) {
    FocusScope.of(context).unfocus();
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Tr('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialog).colorScheme.error),
            child: const Tr('Discard'),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(dialog, false),
            child: const Tr('Keep editing'),
          ),
        ],
      ),
    );
    if (discard != true || !context.mounted) return;
  }
  if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
}
