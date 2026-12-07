import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class MultiSelectField extends StatelessWidget {
  const MultiSelectField({
    super.key,
    required this.values,
    required this.options,
    required this.onChanged,
    this.hint = 'Pilih skill',
    this.dialogTitle = 'Pilih Skill',
  });

  final List<String> values;
  final List<String> options;
  final ValueChanged<List<String>> onChanged;
  final String hint;
  final String dialogTitle;

  Future<void> _open(BuildContext context) async {
    final all = {...options, ...values}.toList();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (_) => _SelectDialog(title: dialogTitle, options: all, initial: values),
    );
    if (result != null) onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _open(context),
      child: InputDecorator(
        isEmpty: values.isEmpty,
        decoration: const InputDecoration(
          suffixIcon: Icon(Icons.keyboard_arrow_down, color: AppColors.gray600),
        ),
        child: values.isEmpty
            ? Text(hint, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary))
            : Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [for (final v in values) _SkillChip(label: v)],
              ),
      ),
    );
  }
}

class _SkillChip extends StatelessWidget {
  const _SkillChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppColors.primary50, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.primary),
      ),
    );
  }
}

class _SelectDialog extends StatefulWidget {
  const _SelectDialog({required this.title, required this.options, required this.initial});

  final String title;
  final List<String> options;
  final List<String> initial;

  @override
  State<_SelectDialog> createState() => _SelectDialogState();
}

class _SelectDialogState extends State<_SelectDialog> {
  late final Set<String> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SizedBox(
        width: 360,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in widget.options)
              CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _selected.contains(option),
                title: Text(option),
                onChanged: (checked) => setState(() {
                  if (checked ?? false) {
                    _selected.add(option);
                  } else {
                    _selected.remove(option);
                  }
                }),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop([
            for (final o in widget.options)
              if (_selected.contains(o)) o,
          ]),
          child: const Text('Pilih'),
        ),
      ],
    );
  }
}
