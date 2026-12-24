import 'package:flutter/material.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/format_input.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/entities/payment.dart';
import '../providers/payment_providers.dart';

/// Format tanggal untuk tampilan UI: dd/MM/yyyy.
String _formatIdDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Format tanggal untuk payload API: yyyy-MM-dd.
String _toIsoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Halaman manajemen pembayaran pada satu proyek (dari project detail atau list).
///
/// Role akses (selaras PaymentsController):
///   SALES / FINANCE / DIREKTUR  -> lihat & catat pembayaran baru
class PaymentListPage extends ConsumerWidget {
  const PaymentListPage({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final canRecord = canRecordPayment(role);
    final pad = context.pagePadding;

    final paymentsAsync = ref.watch(paymentsByProjectProvider(projectId));
    final summaryAsync = ref.watch(paymentSummaryProvider(projectId));

    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(title: const Text('Pembayaran Proyek')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(paymentsByProjectProvider(projectId));
          ref.invalidate(paymentSummaryProvider(projectId));
          await ref.read(paymentsByProjectProvider(projectId).future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ringkasan Pembayaran',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              summaryAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(
                  e.toString().replaceFirst('Exception: ', ''),
                  style: const TextStyle(color: AppColors.danger),
                ),
                data: (summary) => _SummaryCard(summary: summary),
              ),
              const SizedBox(height: 24),
              if (canRecord) ...[
                _RecordButton(
                  projectId: projectId,
                  ref: ref,
                ),
                const SizedBox(height: 24),
              ],
              Text('Riwayat Pembayaran',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              paymentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text(
                  e.toString().replaceFirst('Exception: ', ''),
                  style: const TextStyle(color: AppColors.danger),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(48),
                        child: Text('Belum ada pembayaran.'),
                      ),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final p = items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const Icon(
                            Iconsax.money,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            Formatters.rupiah(p.amount.toInt()),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  '${p.paidAt ?? '-'} • ${p.paymentMethod ?? '-'}'),
                              if (p.note != null && p.note!.isNotEmpty)
                                Text(p.note!),
                              if (p.bankTo != null || p.bankAccount != null)
                                Text(
                                    '${p.bankTo ?? '-'} ${p.bankAccount ?? ''}'),
                            ],
                          ),
                          trailing: Text(
                            p.createdBy?['name'] ?? '-',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});
  final PaymentSummary summary;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Ringkasan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 12),
              _Row('Nilai Kontrak', Formatters.rupiah(summary.contractValue)),
              _Row('Total Terbayar', Formatters.rupiah(summary.totalPaid)),
              _Row('Sisa Tagihan', Formatters.rupiah(summary.restOfBill),
                  bold: true, color: AppColors.primary),
            ],
          ),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false, this.color});
  final String label;
  final String value;
  final bool bold;
  final Color? color;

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
              value,
              style: TextStyle(
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  color: color),
            ),
          ],
        ),
      );
}

class _RecordButton extends ConsumerWidget {
  const _RecordButton({required this.projectId, required this.ref});
  final String projectId;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FilledButton.icon(
      onPressed: () => _showForm(context, ref),
      icon: const Icon(Iconsax.add, size: 18),
      label: const Text('Catat Pembayaran'),
    );
  }

  Future<void> _showForm(BuildContext context, WidgetRef ref) async {
    final amountCtrl = TextEditingController();
    final methodCtrl = TextEditingController(text: 'TRANSFER');
    final bankToCtrl = TextEditingController();
    final bankAccCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime? selectedPaidDate;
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
                  const Text('Catat Pembayaran',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [ThousandsNumberFormatter()],
                    decoration: const InputDecoration(labelText: 'Jumlah (Rp)'),
                    validator: (v) {
                      final n = parseFormattedNumber((v ?? '').trim());
                      if (n == null || n <= 0) return 'Wajib diisi & > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: methodCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Metode Pembayaran'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bankToCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Bank Tujuan (opsional)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bankAccCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Rekening (opsional)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    readOnly: true,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedPaidDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && ctx.mounted) {
                        setState(() => selectedPaidDate = picked);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Tanggal Bayar (opsional)',
                      hintText: selectedPaidDate == null
                          ? 'Pilih tanggal (opsional)'
                          : _formatIdDate(selectedPaidDate!),
                      suffixIcon: selectedPaidDate == null
                          ? null
                          : IconButton(
                              tooltip: 'Bersihkan tanggal',
                              icon: const Icon(Iconsax.close_circle),
                              onPressed: () =>
                                  setState(() => selectedPaidDate = null),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Catatan (opsional)'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      final ok = await ref
                          .read(paymentControllerProvider.notifier)
                          .createPayment(
                            projectId,
                            amount: parseFormattedNumber(amountCtrl.text.trim())?.toDouble() ?? 0,
                            paymentMethod: methodCtrl.text.trim().isEmpty
                                ? null
                                : methodCtrl.text.trim(),
                            bankTo: bankToCtrl.text.trim().isEmpty
                                ? null
                                : bankToCtrl.text.trim(),
                            bankAccount: bankAccCtrl.text.trim().isEmpty
                                ? null
                                : bankAccCtrl.text.trim(),
                            note: noteCtrl.text.trim().isEmpty
                                ? null
                                : noteCtrl.text.trim(),
                            paidAt: selectedPaidDate == null
                                ? null
                                : _toIsoDate(selectedPaidDate!),
                          );
                      if (!ctx.mounted) return;
                      if (ok) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(
                          content: Text('Pembayaran dicatat.'),
                        ));
                      } else {
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text(
                              'Gagal mencatat pembayaran. ${ref.read(paymentControllerProvider.notifier).errorMessage}'),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
                    child: const Text('Simpan'),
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
