import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:mis_app/core/theme/app_colors.dart';
import 'package:mis_app/core/utils/format_input.dart';
import 'package:mis_app/features/clients/presentation/providers/client_providers.dart';
import 'package:mis_app/features/projects/domain/entities/project.dart';
import 'package:mis_app/features/projects/presentation/providers/project_providers.dart';
import 'package:mis_app/features/projects/presentation/utils/project_date_rules.dart';
import 'package:mis_app/core/utils/form_validation.dart';

class ProjectFormSheet extends ConsumerStatefulWidget {
  const ProjectFormSheet({super.key, this.project});

  // Jika null = mode tambah, jika ada data = mode edit
  final Project? project;

  static Future<void> show(BuildContext context, {Project? project}) {
    return showModalBottomSheet(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ProjectFormSheet(project: project));
  }

  @override
  ConsumerState<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends ConsumerState<ProjectFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _contractCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _clientTypeCtrl;
  late final TextEditingController _partnershipCtrl;

  String? _selectedClientId;
  String _selectedClientName = '';
  String? _selectedPmId;
  String _selectedPmName = '';

  late ProjectCategory _category;
  DateTime? _eventDate;
  DateTime? _startDate;
  DateTime? _endDate;
  late ProjectStatus _status;

  /// Proyek final (COMPLETED/CANCELLED) hanya boleh diubah statusnya.
  late bool _wasLocked;

  /// Error validasi relasi tanggal (ditampilkan di form).
  String? _dateError;

  bool get _isNew => widget.project == null;

  DateTime get _todayOnly {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  List<String> _dateErrors() => validateProjectDateRules(
        eventDate: _eventDate,
        startDate: _startDate,
        endDate: _endDate,
        isNew: _isNew,
      );

  String? _dateErrorText() {
    final e = _dateErrors();
    return e.isEmpty ? null : e.join(' ');
  }

  void _setEvent(DateTime? d) => setState(() {
        _eventDate = d;
        _dateError = _dateErrorText();
      });

  void _setStart(DateTime? d) => setState(() {
        _startDate = d;
        _dateError = _dateErrorText();
      });

  void _setEnd(DateTime? d) => setState(() {
        _endDate = d;
        _dateError = _dateErrorText();
      });

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _wasLocked = p?.isLocked ?? false;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _selectedClientId = (p?.clientId.isNotEmpty ?? false) ? p!.clientId : null;
    _selectedClientName = p?.clientName ?? '';
    _selectedPmId = p?.projectManagerId;
    _selectedPmName = p?.manager ?? '';
    _contractCtrl = TextEditingController(
        text: p != null ? formatInputNumber(p.contractValue) : '');
    _venueCtrl = TextEditingController(text: p?.venue ?? '');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _clientTypeCtrl = TextEditingController(text: p?.clientType ?? '');
    _partnershipCtrl = TextEditingController(text: p?.partnershipModel ?? '');
    _category = p?.category ?? ProjectCategory.event;
    _eventDate = p?.eventDate;
    _startDate = p?.startDate;
    _endDate = p?.endDate;
    _status = p?.status ?? ProjectStatus.draft;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contractCtrl.dispose();
    _venueCtrl.dispose();
    _descCtrl.dispose();
    _clientTypeCtrl.dispose();
    _partnershipCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime? current,
    required ValueChanged<DateTime?> onPicked,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final effectiveFirst = firstDate ?? DateTime(2000);
    final effectiveLast = lastDate ?? DateTime(2100);
    final base = current ?? DateTime.now();
    // Clamp initialDate ke dalam rentang agar showDatePicker tidak melempar
    // assertion, terutama saat Edit dengan data lama yang melanggar constraint.
    final initial = clampDateToRange(
      DateTime(base.year, base.month, base.day),
      effectiveFirst,
      effectiveLast,
    );
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: effectiveFirst,
      lastDate: effectiveLast,
    );
    if (!mounted) return;
    if (picked != null) onPicked(picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      showValidationToast(context, kValidationToastMessage);
      return;
    }

    // Validasi relasi tanggal (Mulai <= Deadline <= Event; mode baru:
    // tidak boleh masa lalu). Dibalas ulang saat submit.
    final dateErrors = _wasLocked ? <String>[] : _dateErrors();
    if (dateErrors.isNotEmpty) {
      setState(() => _dateError = dateErrors.join(' '));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(dateErrors.join('\n')),
        backgroundColor: AppColors.danger,
      ));
      return;
    }

    final contractVal =
        parseFormattedNumber(_contractCtrl.text)?.toInt() ?? 0;

    final existing = widget.project;
    final project = existing == null
        ? Project(
            id: '',
            name: _nameCtrl.text.trim(),
            category: _category,
            clientId: _selectedClientId ?? '',
            clientName: _selectedClientName,
            manager: _selectedPmName,
            projectManagerId: _selectedPmId,
            contractValue: contractVal,
            eventDate: _eventDate,
            startDate: _startDate,
            endDate: _endDate,
            venue:
                _venueCtrl.text.trim().isEmpty ? null : _venueCtrl.text.trim(),
            description:
                _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            clientType: _clientTypeCtrl.text.trim().isEmpty
                ? null
                : _clientTypeCtrl.text.trim(),
            partnershipModel: _partnershipCtrl.text.trim().isEmpty
                ? null
                : _partnershipCtrl.text.trim(),
            status: _status,
          )
        : Project(
            id: existing.id,
            name: _nameCtrl.text.trim(),
            category: _category,
            clientId: _selectedClientId ?? existing.clientId,
            clientName: _selectedClientName,
            manager: _selectedPmName,
            projectManagerId: _selectedPmId,
            contractValue: contractVal,
            eventDate: _eventDate,
            startDate: _startDate,
            endDate: _endDate,
            venue:
                _venueCtrl.text.trim().isEmpty ? null : _venueCtrl.text.trim(),
            description:
                _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            clientType: _clientTypeCtrl.text.trim().isEmpty
                ? null
                : _clientTypeCtrl.text.trim(),
            partnershipModel: _partnershipCtrl.text.trim().isEmpty
                ? null
                : _partnershipCtrl.text.trim(),
            brief: existing.brief,
            status: _status,
          );

    final controller = ref.read(projectControllerProvider.notifier);
    final isEdit = widget.project != null;
    final success = isEdit
        ? await controller.updateProject(project, statusOnly: _wasLocked)
        : await controller.createProject(project);

    if (mounted) {
      if (success) {
        Navigator.of(context, rootNavigator: true).pop();

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(isEdit
                ? 'Proyek berhasil diubah!'
                : 'Proyek berhasil ditambah!')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan proyek: ${controller.errorMessage}'),
          backgroundColor: AppColors.danger,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(projectControllerProvider).isLoading;
    final isEdit = widget.project != null;
    final fieldsDisabled = _wasLocked;

    return Container(
      padding: EdgeInsets.only(
          top: 24,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.gray200,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isEdit ? 'Edit Project' : 'Tambah Proyek Baru',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (_wasLocked) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Proyek berstatus ${'COMPLETED/CANCELLED'} terkunci. '
                      'Hanya status proyek yang dapat diubah. Ubah kembali ke '
                      'ACTIVE agar field lain dapat diedit.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameCtrl,
                  enabled: !fieldsDisabled,
                  decoration: const InputDecoration(
                      labelText: 'Nama Proyek',
                      prefixIcon: Icon(Iconsax.document_text)),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nama proyek wajib diisi'
                      : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ProjectCategory>(
                  isExpanded: true,
                    initialValue: _category,
                    decoration: const InputDecoration(
                        labelText: 'Kategori',
                        prefixIcon: Icon(Iconsax.category)),
                    items: ProjectCategory.values
                        .map((c) =>
                            DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: fieldsDisabled
                        ? null
                        : (v) => setState(() => _category = v ?? _category)),
                const SizedBox(height: 16),
                _buildClientDropdown(fieldsDisabled),
                const SizedBox(height: 16),
                _buildPmDropdown(fieldsDisabled),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contractCtrl,
                  enabled: !fieldsDisabled,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ThousandsNumberFormatter()],
                  decoration: const InputDecoration(
                      labelText: 'Nilai Kontrak (Rp)',
                      prefixIcon: Icon(Iconsax.money),
                      hintText: 'Contoh: 25.000.000'),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Nilai kontrak wajib diisi'
                      : null,
                ),
                const SizedBox(height: 8),
                _DateTile(
                  label: 'Tanggal Event (opsional)',
                  value: _eventDate,
                  enabled: !fieldsDisabled,
                  onPick: () => _pickDate(
                    current: _eventDate,
                    onPicked: _setEvent,
                    // Mode baru: tidak boleh sebelum hari ini (seperti FE new).
                    firstDate: _isNew ? _todayOnly : null,
                  ),
                  onClear: () => _setEvent(null),
                ),
                _DateTile(
                  label: 'Tanggal Mulai (opsional)',
                  value: _startDate,
                  enabled: !fieldsDisabled,
                  onPick: () => _pickDate(
                    current: _startDate,
                    onPicked: _setStart,
                    firstDate: _isNew ? _todayOnly : null,
                  ),
                  onClear: () => _setStart(null),
                ),
                _DateTile(
                  label: 'Deadline (opsional)',
                  value: _endDate,
                  enabled: !fieldsDisabled,
                  onPick: () => _pickDate(
                    current: _endDate,
                    onPicked: _setEnd,
                    // firstDate mengikuti Tanggal Mulai (seperti FE deadline min).
                    // Mode baru tanpa Tanggal Mulai: cukup hari ini.
                    firstDate: _startDate ?? (_isNew ? _todayOnly : null),
                  ),
                  onClear: () => _setEnd(null),
                ),
                if (_dateError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      _dateError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _venueCtrl,
                  enabled: !fieldsDisabled,
                  decoration: const InputDecoration(
                      labelText: 'Lokasi Acara (opsional)',
                      prefixIcon: Icon(Iconsax.location)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _clientTypeCtrl,
                  enabled: !fieldsDisabled,
                  decoration: const InputDecoration(
                      labelText: 'Tipe Klien (opsional)',
                      prefixIcon: Icon(Iconsax.building_4)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _partnershipCtrl,
                  enabled: !fieldsDisabled,
                  decoration: const InputDecoration(
                      labelText: 'Model Kemitraan (opsional)',
                      prefixIcon: Icon(Iconsax.people)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descCtrl,
                  enabled: !fieldsDisabled,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Deskripsi (opsional)',
                      prefixIcon: Icon(Iconsax.note_text),
                      alignLabelWithHint: true),
                ),
                const SizedBox(height: 20),
                const Text('Status Proyek',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final status in ProjectStatus.values)
                      ChoiceChip(
                        label: Text(_statusLabel(status)),
                        selected: _status == status,
                        onSelected: (_) => setState(() => _status = status),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                FilledButton(
                    onPressed: isLoading ? null : _submit,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16)),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(
                            isEdit ? 'Update Project' : 'Create Project',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          )),
              ],
            ),
          )),
    );
  }

  String _statusLabel(ProjectStatus s) {
    switch (s) {
      case ProjectStatus.draft:
        return 'Baru (Draft)';
      case ProjectStatus.active:
        return 'Sedang Berlangsung';
      case ProjectStatus.onHold:
        return 'Ditunda (On Hold)';
      case ProjectStatus.completed:
        return 'Selesai';
      case ProjectStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  Widget _buildClientDropdown(bool disabled) {
    return ref.watch(clientsProvider).when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => const Text('Gagal memuat data klien. Coba lagi.'),
          data: (clients) {
            final validIds = clients.map((c) => c.id).toSet();
            final currentVal =
                validIds.contains(_selectedClientId) ? _selectedClientId : null;
            return DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: currentVal,
              decoration: const InputDecoration(
                labelText: 'Client',
                prefixIcon: Icon(Iconsax.buildings),
              ),
              items: clients
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.companyName != null
                            ? '${c.name} (${c.companyName})'
                            : c.name),
                      ))
                  .toList(),
              validator: (v) =>
                  v == null || v.isEmpty ? 'Client wajib dipilih' : null,
              onChanged: disabled
                  ? null
                  : (v) {
                      final picked =
                          clients.where((c) => c.id == v).firstOrNull;
                      setState(() {
                        _selectedClientId = v;
                        _selectedClientName = picked?.name ?? '';
                      });
                    },
            );
          },
        );
  }

  Widget _buildPmDropdown(bool disabled) {
    return ref.watch(projectManagersProvider).when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) =>
              const Text('Gagal memuat data Project Manager. Coba lagi.'),
          data: (managers) {
            final validIds = managers.map((m) => '${m['id']}').toSet();
            final currentVal =
                validIds.contains(_selectedPmId) ? _selectedPmId : null;
            return DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: currentVal,
              decoration: const InputDecoration(
                labelText: 'Manajer Proyek',
                prefixIcon: Icon(Iconsax.user),
              ),
              items: managers
                  .map((m) => DropdownMenuItem(
                        value: '${m['id']}',
                        child: Text('${m['name'] ?? '-'}'),
                      ))
                  .toList(),
              onChanged: disabled
                  ? null
                  : (v) {
                      final picked =
                          managers.where((m) => '${m['id']}' == v).firstOrNull;
                      setState(() {
                        _selectedPmId = v;
                        _selectedPmName = '${picked?['name'] ?? ''}';
                      });
                    },
            );
          },
        );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? value;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: enabled,
        leading: const Icon(Iconsax.calendar_1, color: AppColors.primary),
        title: Text(label, style: const TextStyle(fontSize: 13)),
        subtitle: Text(
          value == null
              ? 'Belum dipilih'
              : DateFormat('dd/MM/yyyy').format(value!),
          style: TextStyle(
            fontWeight: value == null ? FontWeight.normal : FontWeight.bold,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != null && enabled)
              IconButton(
                tooltip: 'Hapus tanggal',
                onPressed: onClear,
                icon: const Icon(Iconsax.close_circle, size: 18),
              ),
            const Icon(Icons.arrow_forward_ios, size: 14),
          ],
        ),
        onTap: enabled ? onPick : null,
      ),
    );
  }
}
