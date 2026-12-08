import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';

final invoiceSettingProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>('/settings/invoice');
  final data = res.data;
  if (data is Map<String, dynamic>) {
    return (data['data'] as Map<String, dynamic>?) ?? data;
  }
  return {};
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
            error: (e, _) => Text('Gagal memuat pengaturan invoice: $e'),
            data: (data) {
              if (!_initialized) {
                _bankNameCtrl.text = '${data['bankName'] ?? ''}';
                _accountNoCtrl.text = '${data['bankAccountNo'] ?? ''}';
                _accountNameCtrl.text = '${data['bankAccountName'] ?? ''}';
                _pphCtrl.text = '${data['pphPercentage'] ?? '2'}';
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
                    TextField(
                      controller: _bankNameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Bank'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _accountNoCtrl,
                      decoration:
                          const InputDecoration(labelText: 'No. Rekening'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _accountNameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Atas Nama'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pphCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Persentase PPh (%)'),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() => _saving = true);
                              try {
                                final dio = ref.read(dioProvider);
                                await dio.patch('/settings/invoice', data: {
                                  'bankName': _bankNameCtrl.text.trim(),
                                  'bankAccountNo': _accountNoCtrl.text.trim(),
                                  'bankAccountName':
                                      _accountNameCtrl.text.trim(),
                                  'pphPercentage':
                                      num.tryParse(_pphCtrl.text.trim()) ?? 2,
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Pengaturan invoice berhasil disimpan!'),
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
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
