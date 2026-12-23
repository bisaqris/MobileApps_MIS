import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';

final invoiceSettingProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final res = await dio.get<dynamic>(ApiEndpoints.invoiceSettings);
    final data = res.data;
    if (data is Map<String, dynamic>) {
      return (data['data'] as Map<String, dynamic>?) ?? data;
    }
    return {};
  } on DioException catch (e) {
    throw Exception(extractApiErrorMessage(
      e,
      fallback: 'Gagal memuat pengaturan invoice.',
    ));
  }
});

class InvoiceSettingPage extends ConsumerStatefulWidget {
  const InvoiceSettingPage({super.key});

  @override
  ConsumerState<InvoiceSettingPage> createState() => _InvoiceSettingPageState();
}

class _InvoiceSettingPageState extends ConsumerState<InvoiceSettingPage> {
  final _bankNameCtrl = TextEditingController();
  final _accountNoCtrl = TextEditingController();
  final _accountNameCtrl = TextEditingController();
  final _pphCtrl = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _bankNameCtrl.dispose();
    _accountNoCtrl.dispose();
    _accountNameCtrl.dispose();
    _pphCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncSetting = ref.watch(invoiceSettingProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWriteInvoiceSetting(role);
    final pad = context.pagePadding;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invoice Setting',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          asyncSetting.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text(
              e.toString().replaceFirst('Exception: ', ''),
              style: const TextStyle(color: AppColors.danger),
            ),
            data: (data) {
              if (!_initialized) {
                final rawAccounts = data['bankAccounts'];
                final firstAccount = rawAccounts is List &&
                        rawAccounts.isNotEmpty &&
                        rawAccounts.first is Map
                    ? Map<String, dynamic>.from(rawAccounts.first as Map)
                    : const <String, dynamic>{};
                _bankNameCtrl.text = '${firstAccount['bankName'] ?? ''}';
                _accountNoCtrl.text = '${firstAccount['accountNumber'] ?? ''}';
                _accountNameCtrl.text =
                    '${firstAccount['accountHolder'] ?? ''}';
                final pph = data['pphPercent'];
                _pphCtrl.text = pph == null
                    ? '2'
                    : (pph is num && pph % 1 == 0
                        ? pph.toInt().toString()
                        : pph.toString());
                _initialized = true;
              }
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!canWrite) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Hanya Direktur yang dapat mengubah pengaturan invoice.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _bankNameCtrl,
                      enabled: canWrite,
                      decoration: const InputDecoration(labelText: 'Nama Bank'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _accountNoCtrl,
                      enabled: canWrite,
                      decoration:
                          const InputDecoration(labelText: 'No. Rekening'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _accountNameCtrl,
                      enabled: canWrite,
                      decoration: const InputDecoration(labelText: 'Atas Nama'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pphCtrl,
                      enabled: canWrite,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Persentase PPh (%)'),
                    ),
                    if (canWrite) ...[
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _saving
                            ? null
                            : () async {
                                final bankName = _bankNameCtrl.text.trim();
                                final accountNo = _accountNoCtrl.text.trim();
                                final accountName =
                                    _accountNameCtrl.text.trim();
                                final hasBankInput = bankName.isNotEmpty ||
                                    accountNo.isNotEmpty ||
                                    accountName.isNotEmpty;
                                if (hasBankInput &&
                                    (bankName.isEmpty ||
                                        accountNo.isEmpty ||
                                        accountName.isEmpty)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Lengkapi nama bank, no. rekening, dan atas nama.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final existing = ref
                                        .read(invoiceSettingProvider)
                                        .valueOrNull ??
                                    const <String, dynamic>{};
                                final existingAccounts =
                                    <Map<String, dynamic>>[];
                                final rawAccounts = existing['bankAccounts'];
                                if (rawAccounts is List) {
                                  for (final acc in rawAccounts) {
                                    if (acc is Map) {
                                      existingAccounts
                                          .add(Map<String, dynamic>.from(acc));
                                    }
                                  }
                                }

                                final payload = <String, dynamic>{
                                  'pphPercent':
                                      (num.tryParse(_pphCtrl.text.trim()) ?? 2)
                                          .clamp(0, 100),
                                };

                                if (hasBankInput ||
                                    existingAccounts.isNotEmpty) {
                                  final List<Map<String, dynamic>> accounts;
                                  if (hasBankInput) {
                                    accounts = [
                                      <String, dynamic>{
                                        if (existingAccounts.isNotEmpty &&
                                            existingAccounts.first['id'] !=
                                                null)
                                          'id': existingAccounts.first['id'],
                                        'bankName': bankName,
                                        'accountHolder': accountName,
                                        'accountNumber': accountNo,
                                      },
                                      ...existingAccounts.skip(1),
                                    ];
                                  } else {
                                    // Semua kolom bank dikosongkan: hapus rekening
                                    // utama, rekening lain tetap dipertahankan.
                                    accounts =
                                        existingAccounts.skip(1).toList();
                                  }
                                  payload['bankAccounts'] = accounts;
                                }

                                setState(() => _saving = true);
                                try {
                                  final dio = ref.read(dioProvider);
                                  await dio.patch(ApiEndpoints.invoiceSettings,
                                      data: payload);
                                  ref.invalidate(invoiceSettingProvider);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Pengaturan invoice berhasil disimpan!'),
                                      ),
                                    );
                                  }
                                } on DioException catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(extractApiErrorMessage(
                                          e,
                                          fallback:
                                              'Gagal menyimpan pengaturan invoice.',
                                        )),
                                      ),
                                    );
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Gagal menyimpan pengaturan invoice.'),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        child: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Simpan Pengaturan'),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
