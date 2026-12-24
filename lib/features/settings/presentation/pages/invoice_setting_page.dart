import 'dart:convert';
import 'package:mis_app/core/utils/form_validation.dart';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../users/domain/entities/user.dart';
import '../../../users/presentation/providers/user_providers.dart';

final invoiceSettingProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final res = await dio.get<dynamic>(ApiEndpoints.invoiceSettings);
    final data = unwrapApiData(res.data);
    if (data is Map<String, dynamic>) return data;
    return {};
  } on DioException catch (e) {
    throw Exception(extractApiErrorMessage(
      e,
      fallback: 'Gagal memuat pengaturan invoice.',
    ));
  }
});

/// Role yang berwenang menandatangani invoice/quotation (sama dengan web FE).
const _allowedSignerRoles = {
  UserRole.director,
  UserRole.finance,
  UserRole.sales,
};

String _roleTitle(UserRole role) => switch (role) {
      UserRole.director => 'Direktur Utama',
      UserRole.finance => 'Finance Manager',
      UserRole.sales => 'Sales Manager',
      UserRole.projectManager => 'Manajer Proyek',
      UserRole.production => 'Head of Production',
    };

String _cleanSignerName(String name) =>
    name.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();

Uint8List? _decodeDataImage(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  final raw = value.trim();
  final comma = raw.indexOf(',');
  final base64Part =
      raw.startsWith('data:') && comma != -1 ? raw.substring(comma + 1) : raw;
  try {
    return base64Decode(base64Part);
  } catch (_) {
    return null;
  }
}

class InvoiceSettingPage extends ConsumerStatefulWidget {
  const InvoiceSettingPage({super.key});

  @override
  ConsumerState<InvoiceSettingPage> createState() => _InvoiceSettingPageState();
}

class _InvoiceSettingPageState extends ConsumerState<InvoiceSettingPage> {
  final _pphCtrl = TextEditingController();
  final _paymentInstructionCtrl = TextEditingController();
  final _signerNameCtrl = TextEditingController();
  final _signerPositionCtrl = TextEditingController();
  final _newTermCtrl = TextEditingController();

  List<String> _terms = <String>[];
  List<Map<String, dynamic>> _bankAccounts = <Map<String, dynamic>>[];
  String? _signerUserId;
  String? _signerSignatureUrl;

  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _pphCtrl.dispose();
    _paymentInstructionCtrl.dispose();
    _signerNameCtrl.dispose();
    _signerPositionCtrl.dispose();
    _newTermCtrl.dispose();
    super.dispose();
  }

  void _initFromData(Map<String, dynamic> data) {
    final pph = data['pphPercent'];
    _pphCtrl.text = pph == null
        ? '2'
        : (pph is num && pph % 1 == 0
            ? pph.toInt().toString()
            : pph.toString());
    _paymentInstructionCtrl.text =
        (data['paymentInstruction'] ?? '').toString();

    _bankAccounts = <Map<String, dynamic>>[];
    final rawAccounts = data['bankAccounts'];
    if (rawAccounts is List) {
      for (final acc in rawAccounts) {
        if (acc is Map) {
          final map = Map<String, dynamic>.from(acc);
          _bankAccounts.add({
            if (map['id'] != null) 'id': map['id'].toString(),
            'bankName': (map['bankName'] ?? '').toString(),
            'accountHolder': (map['accountHolder'] ?? '').toString(),
            'accountNumber': (map['accountNumber'] ?? '').toString(),
          });
        }
      }
    }

    _terms = <String>[];
    final rawTerms = data['termsOfCondition'];
    if (rawTerms is List) {
      for (final term in rawTerms) {
        final text = term?.toString().trim() ?? '';
        if (text.isNotEmpty) _terms.add(text);
      }
    }

    _signerUserId = data['signerUserId']?.toString();
    _signerNameCtrl.text =
        _cleanSignerName((data['signerName'] ?? '').toString());
    _signerPositionCtrl.text = (data['signerPosition'] ?? '').toString();
    _signerSignatureUrl = (data['signerSignatureUrl'] ?? '').toString();
    if (_signerSignatureUrl!.isEmpty) _signerSignatureUrl = null;

    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final asyncSetting = ref.watch(invoiceSettingProvider);
    final role = ref.watch(authProvider).user?.role;
    final canWrite = Access.canWriteInvoiceSetting(role);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(invoiceSettingProvider.future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengaturan Invoice',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            asyncSetting.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                e.toString().replaceFirst('Exception: ', ''),
                style: const TextStyle(color: AppColors.danger),
              ),
              data: (data) {
                if (!_initialized) _initFromData(data);
                return _buildCard(context, ref, canWrite: canWrite);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, WidgetRef ref,
      {required bool canWrite}) {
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
            _notice('Hanya Direktur yang dapat mengubah pengaturan invoice.'),
            const SizedBox(height: 16),
          ],
          _sectionTitle('Pajak & Instruksi Pembayaran',
              icon: Iconsax.calculator),
          const SizedBox(height: 12),
          TextField(
            controller: _pphCtrl,
            enabled: canWrite,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Persentase PPh (%)',
              helperText: '0 – 100',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _paymentInstructionCtrl,
            enabled: canWrite,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Instruksi Pembayaran',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle('Rekening Bank', icon: Iconsax.bank),
          const SizedBox(height: 8),
          if (_bankAccounts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Belum ada rekening bank.',
                  style: TextStyle(color: AppColors.gray500, fontSize: 13)),
            )
          else
            ..._bankAccounts.asMap().entries.map((entry) {
              final idx = entry.key;
              final acc = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Iconsax.bank, size: 20),
                  title: Text('${acc['bankName'] ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '${acc['accountNumber'] ?? '-'} · ${acc['accountHolder'] ?? '-'}'),
                  trailing: canWrite
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit rekening',
                              icon: const Icon(Iconsax.edit_2, size: 18),
                              onPressed: () =>
                                  _showBankForm(context, bankIndex: idx),
                            ),
                            IconButton(
                              tooltip: 'Hapus rekening',
                              icon: const Icon(Iconsax.trash,
                                  size: 18, color: AppColors.danger),
                              onPressed: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Hapus Rekening?'),
                                    content: Text(
                                        'Yakin ingin menghapus rekening ${acc['bankName'] ?? '-'} (${acc['accountNumber'] ?? '-'})?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                            backgroundColor:
                                                AppColors.danger),
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true && mounted) {
                                  setState(() => _bankAccounts.removeAt(idx));
                                }
                              },
                            ),
                          ],
                        )
                      : null,
                ),
              );
            }),
          if (canWrite) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _showBankForm(context),
              icon: const Icon(Iconsax.add, size: 18),
              label: const Text('Tambah Rekening'),
            ),
          ],
          const SizedBox(height: 24),
          _sectionTitle('Syarat & Ketentuan', icon: Iconsax.document_text),
          const SizedBox(height: 8),
          if (_terms.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Belum ada syarat & ketentuan.',
                  style: TextStyle(color: AppColors.gray500, fontSize: 13)),
            )
          else
            ..._terms.asMap().entries.map((entry) {
              final idx = entry.key;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Text('${idx + 1}.',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                title: Text(entry.value),
                trailing: canWrite
                    ? IconButton(
                        tooltip: 'Hapus item',
                        icon: const Icon(Iconsax.trash,
                            size: 18, color: AppColors.danger),
                        onPressed: () => setState(() => _terms.removeAt(idx)),
                      )
                    : null,
              );
            }),
          if (canWrite) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newTermCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Tambah item syarat & ketentuan'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () {
                    final text = _newTermCtrl.text.trim();
                    if (text.isEmpty) return;
                    setState(() {
                      _terms.add(text);
                      _newTermCtrl.clear();
                    });
                  },
                  icon: const Icon(Iconsax.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          _sectionTitle('Penandatangan', icon: Iconsax.pen_tool),
          const SizedBox(height: 12),
          if (canWrite)
            _SignerPicker(
              selectedUserId: _signerUserId,
              onSelected: (user) {
                setState(() {
                  _signerUserId = user?.id;
                  if (user == null) {
                    _signerNameCtrl.clear();
                    _signerPositionCtrl.clear();
                  } else {
                    _signerNameCtrl.text = _cleanSignerName(user.name);
                    _signerPositionCtrl.text = _roleTitle(user.role);
                  }
                });
              },
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _signerNameCtrl,
            enabled: canWrite,
            decoration: const InputDecoration(labelText: 'Nama Penandatangan'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _signerPositionCtrl,
            enabled: canWrite,
            decoration: const InputDecoration(labelText: 'Jabatan'),
          ),
          const SizedBox(height: 12),
          Text('Tanda Tangan', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          _buildSignaturePreview(context, canWrite),
          if (canWrite) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : () => _save(context, ref),
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Iconsax.save_2, size: 18),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan Pengaturan'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSignaturePreview(BuildContext context, bool canWrite) {
    final bytes = _decodeDataImage(_signerSignatureUrl);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        children: [
          Container(
            width: 140,
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: AppColors.gray100,
            ),
            alignment: Alignment.center,
            child: bytes != null
                ? Image.memory(bytes, fit: BoxFit.contain)
                : const Text('Belum ada tanda tangan',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.gray500)),
          ),
          if (canWrite) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickSignature,
                    icon: const Icon(Iconsax.gallery_add, size: 18),
                    label: const Text('Unggah Tanda Tangan'),
                  ),
                  if (_signerSignatureUrl != null)
                    TextButton.icon(
                      onPressed: () =>
                          setState(() => _signerSignatureUrl = null),
                      icon: const Icon(Iconsax.trash, size: 16),
                      label: const Text('Hapus'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickSignature() async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (xFile == null) return;
      final bytes = await xFile.readAsBytes();
      const maxBytes = 10 * 1024 * 1024;
      if (bytes.length > maxBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Ukuran tanda tangan maksimal 10 MB.'),
            backgroundColor: AppColors.danger,
          ));
        }
        return;
      }
      final mime = xFile.mimeType ?? 'image/png';
      if (!mime.startsWith('image/')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('File harus berupa gambar.'),
            backgroundColor: AppColors.danger,
          ));
        }
        return;
      }
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      if (mounted) setState(() => _signerSignatureUrl = dataUrl);
    } catch (e) {
      debugPrint('Gagal membaca gambar tanda tangan: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Gagal membaca gambar tanda tangan. Coba file lain.'),
          backgroundColor: AppColors.danger,
        ));
      }
    }
  }

  Future<void> _showBankForm(BuildContext context, {int? bankIndex}) async {
    final isEdit = bankIndex != null;
    final existing = isEdit ? _bankAccounts[bankIndex] : null;
    final bankCtrl =
        TextEditingController(text: (existing?['bankName'] ?? '').toString());
    final noCtrl = TextEditingController(
        text: (existing?['accountNumber'] ?? '').toString());
    final holderCtrl = TextEditingController(
        text: (existing?['accountHolder'] ?? '').toString());
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          top: 24,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isEdit ? 'Edit Rekening Bank' : 'Tambah Rekening Bank',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: bankCtrl,
                decoration: const InputDecoration(labelText: 'Nama Bank'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: noCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'No. Rekening'),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.isEmpty) return 'Wajib diisi';
                  if (digits.length < 6 || digits.length > 20) {
                    return 'No. rekening 6-20 digit';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: holderCtrl,
                decoration: const InputDecoration(labelText: 'Atas Nama'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) {
                    showValidationToast(ctx, kValidationToastMessage);
                    return;
                  }
                  final entry = <String, dynamic>{
                    if (existing?['id'] != null) 'id': existing!['id'],
                    'bankName': bankCtrl.text.trim(),
                    'accountNumber': noCtrl.text.trim(),
                    'accountHolder': holderCtrl.text.trim(),
                  };
                  Navigator.pop(ctx, true);
                  // Caller mengganti list memakai entry yang sudah divalidasi.
                  _pendingBankEntry = entry;
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved != true) return;
    final entry = _pendingBankEntry;
    _pendingBankEntry = null;
    if (entry == null) return;
    setState(() {
      if (isEdit) {
        _bankAccounts[bankIndex] = entry;
      } else {
        _bankAccounts.add(entry);
      }
    });
  }

  Map<String, dynamic>? _pendingBankEntry;

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final pph = num.tryParse(_pphCtrl.text.trim()) ?? 2;
    if (pph < 0 || pph > 100) {
      showValidationToast(context, 'Persentase PPh harus antara 0 sampai 100.');
      return;
    }

    final payload = <String, dynamic>{
      'pphPercent': pph,
      'termsOfCondition': _terms,
      'paymentInstruction': _paymentInstructionCtrl.text.trim(),
      'bankAccounts': _bankAccounts,
      'signerName': _signerNameCtrl.text.trim(),
      'signerPosition': _signerPositionCtrl.text.trim(),
      'signerSignatureUrl': _signerSignatureUrl ?? '',
      if (_signerUserId != null && _signerUserId!.isNotEmpty)
        'signerUserId': _signerUserId,
    };

    setState(() => _saving = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.patch<dynamic>(ApiEndpoints.invoiceSettings, data: payload);
      ref.invalidate(invoiceSettingProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Pengaturan invoice berhasil disimpan!')),
        );
      }
    } on DioException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(extractApiErrorMessage(
            e,
            fallback: 'Gagal menyimpan pengaturan invoice.',
          )),
          backgroundColor: AppColors.danger,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _notice(String text) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary50,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12)),
      );

  Widget _sectionTitle(String title, {required IconData icon}) => Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
        ],
      );
}

class _SignerPicker extends ConsumerWidget {
  const _SignerPicker({
    required this.selectedUserId,
    required this.onSelected,
  });

  final String? selectedUserId;
  final void Function(UserAccount?) onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersProvider);
    return usersAsync.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text(
        'Gagal memuat daftar penandatangan: ${e.toString().replaceFirst('Exception: ', '')}',
        style: const TextStyle(color: AppColors.danger, fontSize: 12),
      ),
      data: (users) {
        final signers =
            users.where((u) => _allowedSignerRoles.contains(u.role)).toList();
        final current = signers.cast<UserAccount?>().firstWhere(
              (u) => u?.id == selectedUserId,
              orElse: () => null,
            );
        return DropdownButtonFormField<UserAccount?>(
          initialValue: current,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Pilih Penandatangan (Direktur/Finance/Sales)',
          ),
          items: [
            const DropdownMenuItem<UserAccount?>(
              value: null,
              child: Text('— Tidak dipilih —',
                  overflow: TextOverflow.ellipsis),
            ),
            for (final u in signers)
              DropdownMenuItem<UserAccount?>(
                value: u,
                child: Text(
                  '${u.name} (${_roleTitle(u.role)})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (u) {
            onSelected(u);
            if (u != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                    'Nama (${_cleanSignerName(u.name)}) dan jabatan (${_roleTitle(u.role)}) diterapkan.'),
              ));
            }
          },
        );
      },
    );
  }
}
