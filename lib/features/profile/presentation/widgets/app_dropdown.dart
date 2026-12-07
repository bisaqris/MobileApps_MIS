import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.hint,
    this.hintAsValue = false,
    this.enabled = true,
  });

  final T? value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T?> onChanged;
  final String? hint;

  final bool hintAsValue;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final canOpen = enabled && items.isNotEmpty;
    return InputDecorator(
      isEmpty: value == null,
      decoration: InputDecoration(enabled: canOpen),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.gray600),
          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: hintAsValue ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                ),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: canOpen ? onChanged : null,
        ),
      ),
    );
  }
}
