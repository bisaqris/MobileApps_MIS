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
import '../../domain/entities/invoice.dart';
import '../providers/invoice_providers.dart';

/// Halaman manajemen Invoice (tagihan) lintas proyek.
///
/// Role akses (selaras InvoicesController):
///   FINANCE / DIREKTUR  -> lihat, buat, edit DRAFT, PAID / OVERDUE
///   DIREKTUR            -> APPROVED / REJECTED
class InvoiceListPage extends ConsumerWidget {
  const InvoiceListPage({super.key});

  static const _statuses = ['DRAFT', 'APPROVED', 'REJECTED', 'PAID', 'OVERDUE'];

  static BadgeTone _statusTone(String s) => switch (s.toUpperCase()) {
        'PAID' => BadgeTone.success,
        'APPROVED' => BadgeTone.success,
        'REJECTED' => BadgeTone.danger,
        'OVERDUE' => BadgeTone.warning,
        'DRAFT' => BadgeTone.neutral,
        _ => BadgeTone.progress,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final canWrite = canWriteInvoice(role);
    final pad = context.pagePadding;
    final async = ref.watch(invoicesProvider(null));

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(invoicesProvider(null).future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invoice',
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
              data: (result) => ResponsiveDataView<Invoice>(
                items: result.data,
                columns: _buildColumns(context, ref, canWrite: canWrite),
                emptyMessage: 'Belum ada data invoice.',
                footer: Text(
                  'Menampilkan ${result.data.length} dari ${result.total} invoice',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DataColumnDef<Invoice>> _buildColumns(BuildContext context, WidgetRef ref,
      {required bool canWrite}) =>
      [
        DataColumnDef(
          label: 'Nomor',
          flex: 2,
          isTitle: true,
          cell: (_, inv) => Text(inv.invoiceNumber,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        DataColumnDef(
          label: 'Status',
          flex: 1,
          cell: (_, inv) => StatusBadge(
            label: StatusLabels.document(inv.status),
            tone: _statusTone(inv.status),
          ),
        ),
        DataColumnDef(
          label: 'Total',
          flex: 1,
          cell: (_, inv) => Text(
            Formatters.rupiah(inv.amount.toInt()),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        DataColumnDef(
          label: 'Aksi',
          flex: 2,
          isAction: true,
          cell: (ctx, inv) => Wrap(
            spacing: 4,
            children: [
              IconButton(
                tooltip: 'Detail / Preview',
                icon: const Icon(Iconsax.eye, size: 20),
                onPressed: () => _showDetail(ctx, ref, inv),
              ),
              if (canWrite && inv.status.toUpperCase() == 'DRAFT')
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Iconsax.edit_2, size: 20),
                  onPressed: () => _showForm(ctx, ref, invoice: inv),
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
      onChanged: (v) => ref.read(invoiceSearchProvider.notifier).state = v,
      decoration: const InputDecoration(
        hintText: 'Cari nomor invoice atau proyek...',
        prefixIcon: Icon(Iconsax.search_normal, size: 18),
      ),
    );
    final statusChips = Wrap(
      spacing: 8,
      children: [
        FilterChip(
          label: const Text('Semua'),
          selected: ref.watch(invoiceStatusFilterProvider) == null,
          onSelected: (_) =>
              ref.read(invoiceStatusFilterProvider.notifier).state = null,
        ),
        for (final st in InvoiceListPage._statuses)
          FilterChip(
            label: Text(StatusLabels.document(st)),
            selected: ref.watch(invoiceStatusFilterProvider) == st,
            onSelected: (_) =>
                ref.read(invoiceStatusFilterProvider.notifier).state = st,
          ),
      ],
    );
    final add = FilledButton.icon(
      onPressed: canWrite ? onCreate : null,
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Buat Invoice'),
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
              children: [
                search,
                const SizedBox(height: 12),
                statusChips,
                if (canWrite) ...[const SizedBox(height: 12), add],
              ],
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

extension _InvoiceActions on InvoiceListPage {
  Future<void> _showDetail(BuildContext context, WidgetRef ref, Invoice inv) async {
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
                Text('Invoice ${inv.invoiceNumber}',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 8),
                StatusBadge(
                  label: StatusLabels.document(inv.status),
                  tone: InvoiceListPage._statusTone(inv.status),
                ),
                const SizedBox(height: 16),
                Consumer(builder: (context, ref, _) {
                  final previewAsync = ref.watch(invoicePreviewProvider(inv.id));
                  return previewAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gagal memuat pratinjau invoice. ${e.toString().replaceFirst('Exception: ', '')}',
                        style: const TextStyle(color: AppColors.danger),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(invoicePreviewProvider(inv.id)),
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
                        Text('Tanggal: ${preview['date'] ?? '-'}'),
                        if (preview['dueDate'] != null)
                          Text('Jatuh Tempo: ${preview['dueDate']}'),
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
                        _SummaryRow('Subtotal', summary['subtotal'] ?? inv.subtotal),
                        _SummaryRow('Diskon Nominal', summary['discountAmount'] ?? inv.discountAmount),
                        _SummaryRow('Pajak (PPh)', summary['taxPercent'] ?? inv.taxPercent),
                        _SummaryRow('Total', summary['amount'] ?? inv.amount, bold: true),
                        if (inv.downPayment > 0)
                          _SummaryRow('DP / Bayar Sebelumnya', inv.downPayment),
                        _SummaryRow('Sisa Tagihan',
                            summary['totalDue'] ??
                                (inv.amount - inv.downPayment)),
                        if (inv.notes != null && inv.notes!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text('Catatan: ${inv.notes}'),
                        ],
                        if (preview['paymentInstruction'] != null &&
                            preview['paymentInstruction'].toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Instruksi Pembayaran: ${preview['paymentInstruction']}'),
                        ],
                      ],
                    );
                  },
                );
                }),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref,
      {Invoice? invoice}) async {
    final isEdit = invoice != null;
    final projectsAsync = ref.read(projectsProvider);
    final numberCtrl =
        TextEditingController(text: invoice?.invoiceNumber ?? '');
    final notesCtrl = TextEditingController(text: invoice?.notes ?? '');
    final dueCtrl = TextEditingController(text: invoice?.dueDate ?? '');
    final instructionCtrl = TextEditingController(
        text: invoice?.paymentInstruction ?? '');
    final discAmtCtrl =
        TextEditingController(text: formatInputNumber(invoice?.discountAmount ?? 0));
    final taxPctCtrl =
        TextEditingController(text: ((invoice?.taxPercent ?? 0).toDouble() == (invoice?.taxPercent ?? 0).roundToDouble() ? (invoice?.taxPercent ?? 0).toInt().toString() : (invoice?.taxPercent ?? 0).toString()));
    final taxAmtCtrl =
        TextEditingController(text: formatInputNumber(invoice?.taxAmount ?? 0));
    final dpCtrl =
        TextEditingController(text: formatInputNumber(invoice?.downPayment ?? 0));
    final termLabelCtrl =
        TextEditingController(text: invoice?.paymentTermLabel ?? '');
    String? selectedProjectId = invoice?.projectId;
    String? selectedQuotationId = invoice?.quotationId;
    final tcs = <String>[...invoice?.termsOfCondition ?? []];
    final tcCtrl = TextEditingController();
    final items = <_ItemDraft>[
      if (invoice != null)
        for (final i in invoice.items)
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
                  Text(isEdit ? 'Edit Invoice' : 'Buat Invoice',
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
                        const InputDecoration(labelText: 'Nomor Invoice'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: dueCtrl,
                    keyboardType: TextInputType.datetime,
                    decoration:
                        const InputDecoration(labelText: 'Jatuh Tempo (YYYY-MM-DD)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: instructionCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Instruksi Pembayaran'),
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
                    controller: taxPctCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Pajak / PPn (%)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? null : percentValidator(v, field: 'Pajak / PPn'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: taxAmtCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsNumberFormatter()],
                    decoration: const InputDecoration(labelText: 'Pajak Nominal (Rp)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: dpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsNumberFormatter()],
                    decoration:
                        const InputDecoration(labelText: 'Uang Muka (DP)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: termLabelCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Label Termin (opsional)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Catatan'),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Syarat & Ketentuan',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      ...tcs.asMap().entries.map((e) => Row(
                        children: [
                          Expanded(child: Text(e.value)),
                          IconButton(
                            icon: const Icon(Iconsax.close_circle, size: 18),
                            color: AppColors.danger,
                            onPressed: () => setState(() => tcs.removeAt(e.key)),
                          ),
                        ],
                      )),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: tcCtrl,
                              decoration: const InputDecoration(
                                  hintText: 'Ketik syarat, lalu klik +'),
                              onFieldSubmitted: (v) {
                                if (v.trim().isNotEmpty) {
                                  setState(() => tcs.add(v.trim()));
                                  tcCtrl.clear();
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Iconsax.add, size: 18),
                            onPressed: () {
                              final v = tcCtrl.text.trim();
                              if (v.isEmpty) return;
                              setState(() => tcs.add(v));
                              tcCtrl.clear();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Item Invoice',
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
                        if (selectedQuotationId != null && selectedQuotationId.isNotEmpty)
                          'quotationId': selectedQuotationId,
                        'invoiceNumber': numberCtrl.text.trim(),
                        if (dueCtrl.text.trim().isNotEmpty)
                          'dueDate': dueCtrl.text.trim(),
                        if (instructionCtrl.text.trim().isNotEmpty)
                          'paymentInstruction': instructionCtrl.text.trim(),
                        if (notesCtrl.text.trim().isNotEmpty)
                          'notes': notesCtrl.text.trim(),
                        'discountAmount':
                            parseFormattedNumber(discAmtCtrl.text.trim()) ?? 0,
                        'taxPercent':
                            parsePlainNumber(taxPctCtrl.text.trim()) ?? 0,
                        'taxAmount': parseFormattedNumber(taxAmtCtrl.text.trim()) ?? 0,
                        'downPayment':
                            parseFormattedNumber(dpCtrl.text.trim()) ?? 0,
                        if (termLabelCtrl.text.trim().isNotEmpty)
                          'paymentTermLabel': termLabelCtrl.text.trim(),
                        if (tcs.isNotEmpty) 'termsOfCondition': tcs,
                        'items': items.map((e) => e.toJson()).toList(),
                      };
                      final ctrl =
                          ref.read(invoiceControllerProvider.notifier);
                      final ok = isEdit
                          ? await ctrl.updateInvoice(invoice.id, payload)
                          : await ctrl.createInvoice(
                              projectId: selectedProjectId!,
                              invoiceNumber: numberCtrl.text.trim(),
                              quotationId: selectedQuotationId,
                              dueDate: dueCtrl.text.trim(),
                              paymentInstruction:
                                  instructionCtrl.text.trim().isEmpty
                                      ? null
                                      : instructionCtrl.text.trim(),
                              notes: notesCtrl.text.trim().isEmpty
                                  ? null
                                  : notesCtrl.text.trim(),
                              items: items.map((e) => e.toJson()).toList(),
                              discountAmount:
                                  (parseFormattedNumber(discAmtCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              taxPercent:
                                  (parsePlainNumber(taxPctCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              taxAmount:
                                  (parseFormattedNumber(taxAmtCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              downPayment:
                                  (parseFormattedNumber(dpCtrl.text.trim()) ?? 0)
                                      .toInt(),
                              paymentTermLabel:
                                  termLabelCtrl.text.trim().isEmpty
                                      ? null
                                      : termLabelCtrl.text.trim(),
                              termsOfCondition: tcs,
                            );
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(isEdit
                              ? 'Invoice diperbarui.'
                              : 'Invoice dibuat.'),
                        ));
                      } else {
                        final imsg = ctrl.errorMessage.trim();
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(imsg.isEmpty
                              ? 'Gagal memproses invoice. Coba lagi.'
                              : 'Gagal memproses invoice. $imsg'),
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
