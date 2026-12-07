import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/profile_region.dart';
import 'app_dropdown.dart';
import 'labeled_field.dart';

class RegionDropdown extends StatelessWidget {
  const RegionDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.selectedName,
    required this.parentHint,
    required this.onChanged,
    required this.onRetry,
  });

  final String label;

  final AsyncValue<List<Region>>? options;
  final Region? selected;

  final String? selectedName;
  final String parentHint;
  final ValueChanged<Region?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final opts = options;
    final Widget field;

    if (opts == null) {
      field = AppDropdown<Region>(
        value: null,
        items: const [],
        itemLabel: (r) => r.name,
        onChanged: onChanged,
        hint: selectedName ?? parentHint,
        hintAsValue: selectedName != null,
        enabled: false,
      );
    } else if (opts.hasError && !opts.hasValue) {
      field = InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onRetry,
        child: InputDecorator(
          decoration: const InputDecoration(
            suffixIcon: Icon(Icons.refresh, size: 20, color: AppColors.danger),
          ),
          child: Text(
            selectedName ?? 'Gagal memuat. Ketuk untuk coba lagi',
            style: TextStyle(
              fontSize: 14,
              color: selectedName != null ? AppColors.textPrimary : AppColors.danger,
            ),
          ),
        ),
      );
    } else if (!opts.hasValue) {
      field = AppDropdown<Region>(
        value: null,
        items: const [],
        itemLabel: (r) => r.name,
        onChanged: onChanged,
        hint: selectedName ?? 'Memuat...',
        hintAsValue: selectedName != null,
        enabled: false,
      );
    } else {
      field = AppDropdown<Region>(
        value: selected,
        items: opts.value ?? const [],
        itemLabel: (r) => r.name,
        onChanged: onChanged,
        hint: selected == null && selectedName != null ? selectedName : 'Pilih ${label.toLowerCase()}',
        hintAsValue: selected == null && selectedName != null,
      );
    }
    return LabeledField(label: label, child: field);
  }
}
