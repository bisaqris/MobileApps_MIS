import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/status_labels.dart';
import '../../../../core/utils/format_input.dart';
import '../../../../core/utils/form_validation.dart';
import '../../../../core/widgets/responsive_data_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../projects/presentation/providers/project_providers.dart';
import '../../domain/entities/quotation.dart';
import '../providers/quotation_providers.dart';

/// Halaman manajemen Quotation (penawaran) lintas proyek.
///
/// Role akses (selaras QuotationsController):
///   SALES / FINANCE / DIREKTUR  -> lihat, buat, edit DRAFT
///   DIREKTUR                    -> approve / reject (alur approval langsung v2)
class QuotationListPage extends ConsumerWidget {
  const QuotationListPage({super.key});

  static const _statuses = ['DRAFT', 'SENT', 'APPROVED', 'REJECTED'];

  static BadgeTone _statusTone(String s) => switch (s.toUpperCase()) {
        'APPROVED' => BadgeTone.success,
        'REJECTED' => BadgeTone.danger,
        'DRAFT' => BadgeTone.neutral,
        _ => BadgeTone.progress,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final canWrite = canWriteQuotation(role);
    final canDecide = canDecideQuotation(role);
    final pad = context.pagePadding;
    final async = ref.watch(quotationsProvider(null));

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(quotationsProvider(null).future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quotation',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 16),
            _Toolbar(canWrite: canWrite, onCreate: () => _showForm(context, ref)),
            const SizedBox(height: 16),
            async.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (result) => ResponsiveDataView<Quotation>(
                items: result.data,
                columns: _buildColumns(
                  context,
                  ref,
                  canWrite: canWrite,
                  canDecide: canDecide,
                ),
                emptyMessage: 'Belum ada data quotation.',
                footer: Text(
                  'Menampilkan ${result.data.length} dari ${result.total} quotation',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<Quotation>> _buildColumns(
    BuildContext context,
    WidgetRef ref, {
    required bool canWrite,
    required bool canDecide,
  }) =>
      [
        DataColumnDef(
          label: 'Nomor',
          flex: 2,
          isTitle: true,
          cell: (_, q) => Text(q.quotationNumber,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Status',
          flex: 1,
          cell: (_, q) => StatusBadge(
            label: StatusLabels.document(q.status),
            tone: _statusTone(q.status),
          ),
        ),
        DataColumnDef(
          label: 'Total',
          flex: 1,
          cell: (_, q) => Text(
            Formatters.rupiah(q.totalValue.toInt()),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        DataColumnDef(
          label: 'Aksi',
          flex: 2,
          isAction: true,
          cell: (ctx, q) => Wrap(
            spacing: 4,
            children: [
              IconButton(
                tooltip: 'Detail / Preview',
                icon: const Icon(Iconsax.eye, size: 20),
                onPressed: () => _showDetail(ctx, ref, q),
              ),
              if (canWrite && q.status.toUpperCase() == 'DRAFT')
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Iconsax.edit_2, size: 20),
                  onPressed: () => _showForm(ctx, ref, quotation: q),
                ),
              if (canDecide &&
                  {'DRAFT', 'SENT'}.contains(q.status.toUpperCase()))
                IconButton(
                  tooltip: 'Putuskan',
                  icon: const Icon(Iconsax.tick_circle, size: 20),
                  color: AppColors.primary,
                  onPressed: () => _showDecision(ctx, ref, q),
                ),
            ],
          ),
        ),
      ];
}


class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.canWrite, required this.onCreate});
  final bool canWrite;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = TextField(
      onChanged: (v) => ref.read(quotationSearchProvider.notifier).state = v,
      decoration: const InputDecoration(
        hintText: 'Cari nomor quotation atau proyek...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final statusChips = Wrap(
      spacing: 8,
      children: [
        FilterChip(
          label: const Text('Semua'),
          selected: ref.watch(quotationStatusFilterProvider) == null,
          onSelected: (_) =>
              ref.read(quotationStatusFilterProvider.notifier).state = null,
        ),
        for (final st in QuotationListPage._statuses)
          FilterChip(
            label: Text(StatusLabels.document(st)),
            selected: ref.watch(quotationStatusFilterProvider) == st,
            onSelected: (_) =>
                ref.read(quotationStatusFilterProvider.notifier).state = st,
          ),
      ],
    );
    final add = FilledButton.icon(
      onPressed: canWrite ? onCreate : null,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Buat Quotation'),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: context.isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [search, const SizedBox(height: 12), statusChips, if (canWrite) ...[const SizedBox(height: 12), add]],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: search),
                  if (canWrite) ...[const SizedBox(width: 12), add],
                ]),
                const SizedBox(height: 12),
                statusChips,
              ],
            ),
    );
  }
}

extension _QuotationActions on QuotationListPage {
  Future<void> _showDetail(BuildContext context, WidgetRef ref, Quotation q) async {
    final role = ref.read(authProvider).user?.role;
    final canWrite = canWriteQuotation(role);
    final canDecide = canDecideQuotation(role);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.only(
            top: 24,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Quotation ${q.quotationNumber}',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 8),
                StatusBadge(
                  label: StatusLabels.document(q.status),
                  tone: QuotationListPage._statusTone(q.status),
                ),
                const SizedBox(height: 16),
                Consumer(builder: (context, ref, _) {
                  final previewAsync = ref.watch(quotationPreviewProvider(q.id));
                  return previewAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gagal memuat pratinjau quotation. ${e.toString().replaceFirst('Exception: ', '')}',
                        style: const TextStyle(color: AppColors.danger),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(quotationPreviewProvider(q.id)),
                        icon: const Icon(Iconsax.refresh, size: 16),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                  data: (preview) {
                    final items = (preview['items'] as List? ?? []);
                    final issuer = (preview['issuer'] as Map?) ?? const {};
                    final billTo = (preview['billTo'] as Map?) ?? const {};
                    final project = (preview['project'] as Map?) ?? const {};
                    final summary = (preview['summary'] as Map?) ?? const {};
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Penerbit: ${issuer['name'] ?? '-'}'),
                        Text('Kepada: ${billTo['name'] ?? '-'}'),
                        Text('Proyek: ${project['name'] ?? '-'}'),
                        const Divider(height: 24),
                        const Text('Item',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        for (final it in items)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('${it['item'] ?? '-'}'),
                            subtitle: Text(
                                '${it['quantity'] ?? 1} x ${it['frequency'] ?? 1} @ ${Formatters.rupiah((it['unitPrice'] is num) ? (it['unitPrice'] as num).toInt() : (double.tryParse('${it['unitPrice'] ?? 0}')?.round() ?? 0))}'),
                            trailing: Text(Formatters.rupiah(
                                (it['subTotal'] is num) ? (it['subTotal'] as num).toInt() : (double.tryParse('${it['subTotal'] ?? 0}')?.round() ?? 0))),
                          ),
                        const Divider(height: 24),
                        _SummaryRow('Subtotal', summary['subtotal'] ?? q.subtotal),
                        _SummaryRow('Diskon %', summary['discountPercent'] ?? q.discountPercent),
                        _SummaryRow('Diskon Nominal', summary['discountAmount'] ?? q.discountAmount),
                        _SummaryRow('Pajak', summary['taxAmount'] ?? q.taxAmount),
                        _SummaryRow('Total', summary['totalValue'] ?? q.totalValue, bold: true),
                        if (q.notes != null && q.notes!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text('Catatan: ${q.notes}'),
                        ],
                        if (q.statusNote != null && q.statusNote!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Catatan status: ${q.statusNote}'),
                        ],
                      ],
                    );
                  },
                );
                }),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (canWrite && q.status.toUpperCase() == 'DRAFT')
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showForm(ctx, ref, quotation: q);
                          },
                          icon: const Icon(Iconsax.edit_2, size: 18),
                          label: const Text('Edit'),
                        ),
                      ),
                    if (canWrite && q.status.toUpperCase() == 'DRAFT') ...[
                      const SizedBox(width: 8),
                    ],
                    if (canDecide &&
                        {'DRAFT', 'SENT'}.contains(q.status.toUpperCase()))
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showDecision(ctx, ref, q);
                          },
                          icon: const Icon(Iconsax.tick_circle, size: 18),
                          label: const Text('Putuskan'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref,
      {Quotation? quotation}) async {
    final isEdit = quotation != null;
    final projectsAsync = ref.read(projectsProvider);
    final numberCtrl =
        TextEditingController(text: quotation?.quotationNumber ?? '');
    final notesCtrl = TextEditingController(text: quotation?.notes ?? '');
    final discPctCtrl =
        TextEditingController(text: ((quotation?.discountPercent ?? 0).toDouble() == (quotation?.discountPercent ?? 0).roundToDouble() ? (quotation?.discountPercent ?? 0).toInt().toString() : (quotation?.discountPercent ?? 0).toString()));
    final discAmtCtrl =
        TextEditingController(text: formatInputNumber(quotation?.discountAmount ?? 0));
    final taxAmtCtrl =
        TextEditingController(text: formatInputNumber(quotation?.taxAmount ?? 0));
    String? selectedProjectId = quotation?.projectId;
    final items = <_ItemDraft>[
      if (quotation != null)
        for (final i in quotation.items)
          _ItemDraft(
            item: i.item,
            description: i.description ?? '',
            unitPrice: i.unitPrice,
            quantity: i.quantity,
            frequency: i.frequency,
            period: i.period,
          ),
    ];
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.only(
            top: 24,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(isEdit ? 'Edit Quotation' : 'Buat Quotation',
                      style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  if (!isEdit)
                    projectsAsync.when(
                      loading: () => const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator()),
                      error: (e, _) => const Text('Gagal memuat data proyek. Coba lagi.'),
                      data: (projects) => DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedProjectId,
                        decoration:
                            const InputDecoration(labelText: 'Proyek'),
                        items: projects
                            .map((p) => DropdownMenuItem(
                                  value: p.id,
                                  child: Text(p.name),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => selectedProjectId = v),
                        validator: (v) => v == null ? 'Wajib pilih proyek' : null,
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: numberCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nomor Quotation'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: discPctCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Diskon (%)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? null : percentValidator(v, field: 'Diskon'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: discAmtCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsNumberFormatter()],
                    decoration:
                        const InputDecoration(labelText: 'Diskon Nominal (Rp)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: taxAmtCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsNumberFormatter()],
                    decoration:
                        const InputDecoration(labelText: 'Pajak / PPN (Rp)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Catatan'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Item Quotation',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      TextButton.icon(
                        onPressed: () => setState(() => items.add(_ItemDraft())),
                        icon: const Icon(Iconsax.add, size: 18),
                        label: const Text('Tambah Item'),
                      ),
                    ],
                  ),
                  for (var i = 0; i < items.length; i++) ...[
                    _ItemEditor(
                      index: i,
                      draft: items[i],
                      onChanged: () => setState(() {}),
                      onRemove: () => setState(() => items.removeAt(i)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      if (!isEdit && selectedProjectId == null) {
                        showValidationToast(ctx, 'Mohon pilih proyek terlebih dahulu.');
                        return;
                      }
                      if (items.isEmpty) {
                        showValidationToast(ctx, 'Tambahkan minimal satu item.');
                        return;
                      }
                      final payload = <String, dynamic>{
                        if (!isEdit) 'projectId': selectedProjectId,
                        'quotationNumber': numberCtrl.text.trim(),
                        'discountPercent':
                            parsePlainNumber(discPctCtrl.text.trim()) ?? 0,
                        'discountAmount':
                            parseFormattedNumber(discAmtCtrl.text.trim()) ?? 0,
                        'taxAmount': parseFormattedNumber(taxAmtCtrl.text.trim()) ?? 0,
                        'notes': notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                        'items': items.map((e) => e.toJson()).toList(),
                      };
                      final ctrl = ref.read(quotationControllerProvider.notifier);
                      final ok = isEdit
                          ? await ctrl.updateQuotation(quotation.id, payload)
                          : await ctrl.createQuotation(
                              projectId: selectedProjectId!,
                              quotationNumber: numberCtrl.text.trim(),
                              items: items.map((e) => e.toJson()).toList(),
                              discountPercent:
                                  (parsePlainNumber(discPctCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              discountAmount:
                                  (parseFormattedNumber(discAmtCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              taxAmount:
                                  (parseFormattedNumber(taxAmtCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                            );
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(isEdit
                              ? 'Quotation diperbarui.'
                              : 'Quotation dibuat.'),
                        ));
                      } else {
                        final qmsg = ctrl.errorMessage.trim();
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(qmsg.isEmpty
                              ? 'Gagal memproses quotation. Coba lagi.'
                              : 'Gagal memproses quotation. $qmsg'),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
                    child: Text(isEdit ? 'Update' : 'Simpan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDecision(BuildContext context, WidgetRef ref, Quotation q) async {
    final noteCtrl = TextEditingController();
    String status = 'APPROVED';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Putuskan Quotation ${q.quotationNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Setujui'),
                    selected: status == 'APPROVED',
                    onSelected: (_) => setState(() => status = 'APPROVED'),
                  ),
                  ChoiceChip(
                    label: const Text('Tolak'),
                    selected: status == 'REJECTED',
                    onSelected: (_) => setState(() => status = 'REJECTED'),
                  ),
                ],
              ),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final ctrl = ref.read(quotationControllerProvider.notifier);
    final success = await ctrl.updateStatus(
      q.id,
      status: status,
      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
    );
    if (!context.mounted) return;
    final msg = ctrl.errorMessage.trim();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(success
          ? 'Status quotation diperbarui.'
          : (msg.isEmpty ? 'Gagal memperbarui status quotation. Coba lagi.' : msg)),
      backgroundColor: success ? null : AppColors.danger,
    ));
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.bold = false});
  final String label;
  final dynamic value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
            Text(
                Formatters.rupiah(value is num
                    ? value.toInt()
                    : (double.tryParse('${value ?? 0}')?.round() ?? 0)),
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      );
}

class _ItemDraft {
  _ItemDraft({
    this.item = '',
    this.description = '',
    this.unitPrice = 0,
    this.quantity = 1,
    this.frequency = 1,
    this.period,
  });

  String item;
  String description;
  num unitPrice;
  int quantity;
  int frequency;
  String? period;

  Map<String, dynamic> toJson() => {
        'item': item.trim(),
        'unitPrice': unitPrice,
        'quantity': quantity,
        'frequency': frequency,
        if (description.isNotEmpty) 'description': description.trim(),
        if (period != null && period!.isNotEmpty) 'period': period,
      };
}

class _ItemEditor extends StatefulWidget {
  const _ItemEditor({
    required this.index,
    required this.draft,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _ItemDraft draft;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final TextEditingController _item =
      TextEditingController(text: widget.draft.item);
  late final TextEditingController _desc =
      TextEditingController(text: widget.draft.description);
  late final TextEditingController _price =
      TextEditingController(text: formatInputNumber(widget.draft.unitPrice));
  late final TextEditingController _qty =
      TextEditingController(text: '${widget.draft.quantity}');
  late final TextEditingController _freq =
      TextEditingController(text: '${widget.draft.frequency}');
  late final TextEditingController _period =
      TextEditingController(text: widget.draft.period ?? '');

  @override
  void initState() {
    super.initState();
    _item.addListener(() {
      widget.draft.item = _item.text;
      widget.onChanged();
    });
    _desc.addListener(() {
      widget.draft.description = _desc.text;
      widget.onChanged();
    });
    _price.addListener(() {
      widget.draft.unitPrice = parseFormattedNumber(_price.text) ?? 0;
      widget.onChanged();
    });
    _qty.addListener(() {
      widget.draft.quantity = int.tryParse(_qty.text) ?? 1;
      widget.onChanged();
    });
    _freq.addListener(() {
      widget.draft.frequency = int.tryParse(_freq.text) ?? 1;
      widget.onChanged();
    });
    _period.addListener(() {
      widget.draft.period = _period.text.isEmpty ? null : _period.text;
      widget.onChanged();
    });
  }

  @override
  void dispose() {
    _item.dispose();
    _desc.dispose();
    _price.dispose();
    _qty.dispose();
    _freq.dispose();
    _period.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Text('Item ${widget.index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Hapus item',
                    icon: const Icon(Iconsax.trash, size: 18),
                    color: AppColors.danger,
                    onPressed: widget.onRemove,
                  ),
                ],
              ),
              TextFormField(
                controller: _item,
                decoration: const InputDecoration(labelText: 'Nama Item'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _desc,
                decoration: const InputDecoration(labelText: 'Deskripsi'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [ThousandsNumberFormatter()],
                      decoration: const InputDecoration(labelText: 'Harga Satuan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _qty,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Qty'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _freq,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Frekuensi'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _period,
                      decoration: const InputDecoration(labelText: 'Periode'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
