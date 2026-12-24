import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../../core/media/photo_picker.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/form_validation.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../domain/entities/profile_data.dart';
import '../../domain/entities/profile_options.dart';
import '../../domain/entities/profile_region.dart';
import '../../domain/repositories/profile_repository.dart';
import '../providers/profile_providers.dart';
import '../validators/profile_validators.dart';
import '../widgets/app_dropdown.dart';
import '../widgets/labeled_field.dart';
import '../widgets/multi_select_field.dart';
import '../widgets/profile_photo_editor.dart';
import '../widgets/region_dropdown.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileControllerProvider);
    final roleLabel = ref.watch(currentUserProvider)?.role.label;

    return SingleChildScrollView(
      padding: EdgeInsets.all(context.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
                  if (roleLabel != null) ...[
                    const SizedBox(height: 4),
                    Text('Profil $roleLabel', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  ],
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => _confirmLogout(context, ref),
                icon: const Icon(Iconsax.logout, size: 18),
                label: const Text('Keluar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          profile.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => _LoadError(onRetry: () => ref.invalidate(profileControllerProvider)),
            data: (data) => _ProfileForm(initial: data),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authProvider.notifier).logout();
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 48),
          const Text('Gagal memuat profil.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.initial});

  final ProfileData initial;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _dobText = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _country = TextEditingController();
  final _postalCode = TextEditingController();
  final _account = TextEditingController();
  final _accountHolder = TextEditingController();

  late ProfileData _initial;
  DateTime? _dob;
  String? _province;
  String? _city;
  String? _subdistrict;
  String? _village;
  List<String> _skills = const [];
  List<String> _skillIds = const [];
  String? _position;
  String? _positionId;
  String? _bank;
  Uint8List? _photo;

  bool _saving = false;
  bool _pickingPhoto = false;

  List<TextEditingController> get _controllers =>
      [_name, _phone, _email, _address, _country, _postalCode, _account, _accountHolder];

  @override
  void initState() {
    super.initState();
    _assign(widget.initial);
    for (final c in _controllers) {
      c.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    for (final c in [..._controllers, _dobText]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onChanged() => setState(() {});

  void _assign(ProfileData d) {
    _initial = d;
    _name.text = d.name;
    _email.text = d.email;
    _phone.text = d.phone;
    _address.text = d.detailAddress;
    _country.text = d.country ?? '';
    _postalCode.text = d.postalCode;
    _account.text = d.accountNumber;
    _accountHolder.text = d.accountHolder;
    _dob = d.dateOfBirth;
    _dobText.text = d.dateOfBirth == null ? '' : Formatters.date(d.dateOfBirth!);
    _province = d.province;
    _city = d.city;
    _subdistrict = d.subdistrict;
    _village = d.village;
    _skills = d.skills;
    _skillIds = d.skillIds;
    _position = d.position;
    _positionId = d.positionId;
    _bank = d.bankName;
    _photo = d.photo;
  }

  ProfileData _current() => ProfileData(
        name: _name.text.trim(),
        email: _email.text.trim(),
        dateOfBirth: _dob,
        phone: _phone.text.trim(),
        province: _province,
        city: _city,
        subdistrict: _subdistrict,
        village: _village,
        detailAddress: _address.text.trim(),
        country: _country.text.trim().isEmpty ? null : _country.text.trim(),
        postalCode: _postalCode.text.trim(),
        skills: _skills,
        skillIds: _skillIds,
        position: _position,
        positionId: _positionId,
        bankName: _bank,
        accountNumber: _account.text.trim(),
        accountHolder: _accountHolder.text.trim(),
        photo: _photo,
      );

  bool get _dirty => _current() != _initial;

  void _toast(String message, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.danger : null,
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _pickPhoto() async {
    setState(() => _pickingPhoto = true);
    try {
      final picked = await ref.read(photoPickerProvider).pickFromGallery();
      if (picked != null && mounted) {
        final saved = await ref.read(profileControllerProvider.notifier).uploadAvatar(picked.bytes, filename: picked.name);
        if (!mounted) return;
        setState(() {
          _photo = saved.photo;
          _initial = saved;
        });
        _toast('Foto profil berhasil diperbarui.');
      }
    } on PhotoPickException catch (e) {
      if (mounted) _toast(e.message, error: true);
    } catch (e) {
      if (mounted) _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _changePasswordDialog() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool obscureOld = true;
    bool obscureNew = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: const Text('Ganti Kata Sandi'),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: oldCtrl,
                obscureText: obscureOld,
                decoration: InputDecoration(
                  labelText: 'Kata sandi lama',
                  suffixIcon: IconButton(icon: Icon(obscureOld ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setS(() => obscureOld = !obscureOld)),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: newCtrl,
                obscureText: obscureNew,
                decoration: InputDecoration(
                  labelText: 'Kata sandi baru',
                  suffixIcon: IconButton(icon: Icon(obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setS(() => obscureNew = !obscureNew)),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Wajib diisi';
                  if (v.length < 8) return 'Minimal 8 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: confirmCtrl,
                obscureText: obscureNew,
                decoration: const InputDecoration(labelText: 'Konfirmasi kata sandi baru'),
                validator: (v) => v != newCtrl.text ? 'Password tidak sama' : null,
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                } else {
                  showValidationToast(ctx, kValidationToastMessage);
                }
              },
              child: const Text('Simpan')),
          ],
        );
      }),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(profileControllerProvider.notifier).changePassword(oldPassword: oldCtrl.text, newPassword: newCtrl.text);
      if (mounted) _toast('Kata sandi berhasil diubah.');
    } catch (e) {
      if (mounted) _toast(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final fallback = DateTime(2000);
    final initial = _dob ?? fallback;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _dob = picked;
        _dobText.text = Formatters.date(picked);
      });
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      showValidationToast(context, kValidationToastMessage);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final saved = await ref.read(profileControllerProvider.notifier).save(_current());
      if (!mounted) return;
      _assign(saved);
      setState(() {});
      _toast('Profil berhasil disimpan.');
    } on ProfileFailure catch (e) {
      if (mounted) _toast(e.message, error: true);
    } catch (_) {
      if (mounted) _toast('Gagal menyimpan profil. Coba lagi.', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Region? _find(List<Region>? list, String? name) {
    if (list == null || name == null) return null;
    final key = name.toLowerCase();
    for (final r in list) {
      if (r.name.toLowerCase() == key) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final options = ref.watch(profileOptionsProvider).valueOrNull ?? ProfileOptions.empty;

    final provinces = ref.watch(regionsProvider(RegionQuery.provinces));
    final provinceR = _find(provinces.valueOrNull, _province);

    final cityQuery = provinceR == null ? null : RegionQuery(RegionLevel.city, provinceR.id);
    final cities = cityQuery == null ? null : ref.watch(regionsProvider(cityQuery));
    final cityR = _find(cities?.valueOrNull, _city);

    final subQuery = cityR == null ? null : RegionQuery(RegionLevel.subdistrict, cityR.id);
    final subs = subQuery == null ? null : ref.watch(regionsProvider(subQuery));
    final subR = _find(subs?.valueOrNull, _subdistrict);

    final villageQuery = subR == null ? null : RegionQuery(RegionLevel.village, subR.id);
    final villages = villageQuery == null ? null : ref.watch(regionsProvider(villageQuery));
    final villageR = _find(villages?.valueOrNull, _village);

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= Breakpoints.tableToCards;
        final gap = wide ? 24.0 : 16.0;

        Widget pair(Widget a, Widget b) => wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: a), SizedBox(width: gap), Expanded(child: b)],
              )
            : Column(children: [a, SizedBox(height: gap), b]);

        final photoBlock = LabeledField(
          label: 'Profile Photo',
          child: Align(
            alignment: wide ? Alignment.centerLeft : Alignment.center,
            child: ProfilePhotoEditor(
              photo: _photo,
              initials: user?.initials ?? '?',
              size: wide ? 144 : 120,
              busy: _pickingPhoto,
              onEdit: _pickPhoto,
            ),
          ),
        );

        final nameField = LabeledField(
          label: 'Name',
          child: TextFormField(
            controller: _name,
            validator: ProfileValidators.name,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Nama lengkap'),
          ),
        );
        final dobField = LabeledField(
          label: 'Date of Birth',
          child: TextFormField(
            controller: _dobText,
            readOnly: true,
            onTap: _pickDate,
            decoration: const InputDecoration(
              hintText: 'Pilih tanggal lahir',
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
          ),
        );
        final phoneField = LabeledField(
          label: 'Phone Number',
          child: TextFormField(
            controller: _phone,
            validator: ProfileValidators.phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))],
            decoration: const InputDecoration(hintText: '08xxxxxxxxxx'),
          ),
        );
        final emailField = LabeledField(
          label: 'Email',
          child: TextFormField(
            controller: _email,
            validator: ProfileValidators.email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'nama@makromedia.com'),
          ),
        );

        final provinceField = RegionDropdown(
          label: 'Province',
          options: provinces,
          selected: provinceR,
          selectedName: _province,
          parentHint: 'Pilih province',
          onRetry: () => ref.invalidate(regionsProvider(RegionQuery.provinces)),
          onChanged: (r) => setState(() {
            _province = r?.name;
            _city = _subdistrict = _village = null;
          }),
        );
        final cityField = RegionDropdown(
          label: 'City',
          options: cities,
          selected: cityR,
          selectedName: _city,
          parentHint: 'Pilih province dulu',
          onRetry: () {
            if (cityQuery != null) ref.invalidate(regionsProvider(cityQuery));
          },
          onChanged: (r) => setState(() {
            _city = r?.name;
            _subdistrict = _village = null;
          }),
        );
        final subField = RegionDropdown(
          label: 'Subdistrict',
          options: subs,
          selected: subR,
          selectedName: _subdistrict,
          parentHint: 'Pilih city dulu',
          onRetry: () {
            if (subQuery != null) ref.invalidate(regionsProvider(subQuery));
          },
          onChanged: (r) => setState(() {
            _subdistrict = r?.name;
            _village = null;
          }),
        );
        final villageField = RegionDropdown(
          label: 'Village',
          options: villages,
          selected: villageR,
          selectedName: _village,
          parentHint: 'Pilih subdistrict dulu',
          onRetry: () {
            if (villageQuery != null) ref.invalidate(regionsProvider(villageQuery));
          },
          onChanged: (r) => setState(() => _village = r?.name),
        );

        final addressField = LabeledField(
          label: 'Detail Address',
          child: TextFormField(
            controller: _address,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(hintText: 'Nama jalan, nomor, RT/RW'),
          ),
        );
        final countryField = LabeledField(
          label: 'Country',
          child: TextFormField(
            controller: _country,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Indonesia'),
          ),
        );
        final postalCodeField = LabeledField(
          label: 'Postal Code',
          child: TextFormField(
            controller: _postalCode,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: 'Kode pos'),
          ),
        );

        final topSection = wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(children: [
                      nameField,
                      SizedBox(height: gap),
                      dobField,
                      SizedBox(height: gap),
                      phoneField,
                    ]),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(children: [
                      SizedBox(height: 176, child: photoBlock),
                      SizedBox(height: gap),
                      emailField,
                    ]),
                  ),
                ],
              )
            : Column(children: [
                photoBlock,
                SizedBox(height: gap),
                nameField,
                SizedBox(height: gap),
                dobField,
                SizedBox(height: gap),
                phoneField,
                SizedBox(height: gap),
                emailField,
              ]);

        List<String> withSelected(List<String> list, String? selected) =>
            selected == null || list.contains(selected) ? list : [...list, selected];

        final skillField = LabeledField(
          label: 'Skill',
          child: MultiSelectField(
            values: _skills,
            options: options.skills,
            onChanged: (v) => setState(() { _skills = v; _skillIds = const []; }),
          ),
        );
        final positionField = LabeledField(
          label: 'Position',
          child: AppDropdown<String>(
            value: _position,
            items: withSelected(options.positions, _position),
            itemLabel: (s) => s,
            hint: 'Pilih position',
            onChanged: (v) => setState(() => _position = v),
          ),
        );
        final bankField = LabeledField(
          label: 'Bank Account',
          child: AppDropdown<String>(
            value: _bank,
            items: withSelected(options.banks, _bank),
            itemLabel: (s) => s,
            hint: 'Pilih bank',
            onChanged: (v) => setState(() => _bank = v),
          ),
        );
        final accountField = LabeledField(
          label: 'Account Number',
          child: TextFormField(
            controller: _account,
            validator: (v) => ProfileValidators.accountNumber(v, bankSelected: _bank != null),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: 'Nomor rekening'),
          ),
        );
        final accountHolderField = LabeledField(
          label: 'Account Holder',
          child: TextFormField(
            controller: _accountHolder,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Nama pemilik rekening'),
          ),
        );

        final saveButton = FilledButton(
          onPressed: (_dirty && !_saving) ? _save : null,
          style: FilledButton.styleFrom(minimumSize: Size(wide ? 160 : double.infinity, 48)),
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.white),
                )
              : const Text('Simpan'),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionCard(
              wide: wide,
              child: Column(children: [
                topSection,
                SizedBox(height: gap),
                pair(provinceField, cityField),
                SizedBox(height: gap),
                pair(subField, villageField),
                SizedBox(height: gap),
                pair(countryField, postalCodeField),
                SizedBox(height: gap),
                addressField,
              ]),
            ),
            const SizedBox(height: 24),
            _SectionCard(
              wide: wide,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manpower Status and Banking Information',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 24),
                  pair(skillField, positionField),
                  SizedBox(height: gap),
                  pair(bankField, accountField),
                  SizedBox(height: gap),
                  accountHolderField,
                ],
              ),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: wide ? Alignment.centerRight : Alignment.center,
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: wide ? WrapAlignment.end : WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _changePasswordDialog,
                    icon: const Icon(Iconsax.lock, size: 18),
                    label: const Text('Ganti Kata Sandi'),
                  ),
                  saveButton,
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child, required this.wide});

  final Widget child;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(wide ? 32 : 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.stroke),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}
