import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _toastEntry;
Timer? _toastTimer;

/// Shows a floating validation message above the current sheet/dialog.
///
/// The toast is inserted directly into the root [Overlay] (the same overlay
/// that hosts dialogs and modal bottom sheets), so it is always visible on
/// top of modals — including sheets opened with `useRootNavigator: true`.
void showValidationToast(BuildContext context, String message) {
  final overlay =
      Overlay.maybeOf(context, rootOverlay: true) ?? Overlay.maybeOf(context);
  if (overlay == null) return;

  _dismissToast();
  final entry = OverlayEntry(
    builder: (toastContext) => Positioned(
      left: 16,
      right: 16,
      bottom: MediaQuery.of(toastContext).viewInsets.bottom + 24,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(toastContext).colorScheme.error,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  _toastEntry = entry;
  overlay.insert(entry);
  _toastTimer = Timer(const Duration(seconds: 4), () {
    if (identical(_toastEntry, entry)) {
      _dismissToast();
    } else if (entry.mounted) {
      entry.remove();
    }
  });
}

void _dismissToast() {
  _toastTimer?.cancel();
  _toastTimer = null;
  final entry = _toastEntry;
  _toastEntry = null;
  if (entry?.mounted ?? false) {
    entry!.remove();
  }
}

/// Default message shown when a form's required fields are empty or invalid.
const String kValidationToastMessage =
    'Mohon lengkapi isian wajib dan perbaiki data yang tidak valid.';

/// Returns a validation message when value is not within 0..100.
String? percentValidator(String? value, {String field = 'Nilai'}) {
  final parsed = double.tryParse((value ?? '').replaceAll(',', '.').trim());
  if (parsed == null) return '$field harus berupa angka.';
  if (parsed < 0 || parsed > 100) return '$field harus antara 0 sampai 100.';
  return null;
}

/// Validates an absolute http/https URL with a non-empty host.
String? urlValidator(String? value, {String field = 'URL'}) {
  final raw = (value ?? '').trim();
  if (raw.isEmpty) return '$field wajib diisi';
  final uri = Uri.tryParse(raw);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return '$field harus berupa URL http/https yang valid (misal https://contoh.com).';
  }
  return null;
}
