import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../app/router/app_router.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../responsive/breakpoints.dart';
import '../theme/app_colors.dart';
import 'app_logo.dart';

class _MenuItem {
  const _MenuItem(this.label, this.icon, this.path, {this.allowedRoles});
  final String label;
  final IconData icon;
  final String path;

  final Set<UserRole>? allowedRoles;
}

class _MenuSection {
  const _MenuSection(this.title, this.items);
  final String? title;
  final List<_MenuItem> items;
}

const _allSections = <_MenuSection>[
  _MenuSection(null, [
    _MenuItem('Dashboard', Iconsax.home_2, AppRoutes.dashboard),
    _MenuItem(
      'Pengajuan Biaya',
      Iconsax.document_text,
      AppRoutes.approvals,
      allowedRoles: {UserRole.director},
    ),
  ]),
  _MenuSection('SALES', [
    _MenuItem(
      'Daftar Proyek',
      Iconsax.document,
      AppRoutes.projects,
      allowedRoles: {
        UserRole.director,
        UserRole.sales,
        UserRole.projectManager
      },
    ),
    _MenuItem(
      'Riwayat Proyek',
      Iconsax.chart_square,
      AppRoutes.history,
      allowedRoles: {
        UserRole.director,
        UserRole.sales,
        UserRole.projectManager
      },
    ),
  ]),
  _MenuSection('MANPOWER', [
    _MenuItem(
      'Data SDM',
      Iconsax.people,
      AppRoutes.manpower,
      allowedRoles: {
        UserRole.director,
        UserRole.projectManager,
        UserRole.production
      },
    ),
    _MenuItem(
      'Manajemen Keahlian',
      Iconsax.star,
      AppRoutes.skills,
      allowedRoles: {
        UserRole.director,
        UserRole.projectManager,
        UserRole.production
      },
    ),
    _MenuItem(
      'Data Jabatan',
      Iconsax.briefcase,
      AppRoutes.positions,
      allowedRoles: {
        UserRole.director,
        UserRole.projectManager,
        UserRole.production
      },
    ),
  ]),
  _MenuSection('CLIENT DATA', [
    _MenuItem(
      'Data Klien',
      Iconsax.profile_2user,
      AppRoutes.clients,
      allowedRoles: {UserRole.director, UserRole.sales},
    ),
    _MenuItem(
      'Data Perusahaan',
      Iconsax.buildings_2,
      AppRoutes.companies,
      allowedRoles: {UserRole.director, UserRole.sales},
    ),
  ]),
  _MenuSection('SETTING', [
    _MenuItem(
      'Kategori Biaya',
      Iconsax.tag,
      AppRoutes.categoryCost,
      allowedRoles: {UserRole.director, UserRole.finance},
    ),
    _MenuItem(
      'Pengaturan Invoice',
      Iconsax.receipt_item,
      AppRoutes.invoiceSetting,
      allowedRoles: {UserRole.director, UserRole.finance},
    ),
  ]),
];

List<_MenuSection> _filteredSections(UserRole? role) {
  if (role == null) return _allSections;

  return _allSections
      .map((section) {
        final filtered = section.items
            .where((item) =>
                item.allowedRoles == null || item.allowedRoles!.contains(role))
            .toList();
        if (filtered.isEmpty) return null;
        return _MenuSection(section.title, filtered);
      })
      .whereType<_MenuSection>()
      .toList();
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (context.isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 305,
              child: _Sidebar(location: location, user: user),
            ),
            const VerticalDivider(),
            Expanded(child: child),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(size: 28, borderRadius: 8),
            SizedBox(width: 10),
            Text('Makromedia', style: TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () => context.go(AppRoutes.profile),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary50,
                child: Text(
                  user?.initials ?? '??',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: _buildBottomNav(context, user),
    );
  }

  Widget _buildBottomNav(BuildContext context, User? user) {
    final role = user?.role;
    final primaryItems = <_MenuItem>[
      const _MenuItem('Dashboard', Iconsax.home_2, AppRoutes.dashboard),
      if (role == null ||
          role == UserRole.director ||
          role == UserRole.sales ||
          role == UserRole.projectManager)
        const _MenuItem('Daftar Proyek', Iconsax.document, AppRoutes.projects),
      if (role == null || role == UserRole.director)
        const _MenuItem(
            'Persetujuan', Iconsax.document_text, AppRoutes.approvals),
      if (role == null ||
          role == UserRole.director ||
          role == UserRole.projectManager ||
          role == UserRole.production)
        const _MenuItem('SDM', Iconsax.people, AppRoutes.manpower),
    ].take(4).toList();

    final primaryPaths = primaryItems.map((e) => e.path).toSet();
    var currentIndex = primaryItems.indexWhere(
      (item) => location == item.path || location.startsWith('${item.path}/'),
    );
    // Jika halaman aktif bukan salah satu tab utama, sorot tab "Menu" (index terakhir).
    if (currentIndex < 0) currentIndex = primaryItems.length;

    final destinations =
        <({IconData icon, String label, bool selected, VoidCallback onTap})>[
      for (var i = 0; i < primaryItems.length; i++)
        (
          icon: primaryItems[i].icon,
          label: primaryItems[i].label,
          selected: currentIndex == i,
          onTap: () => context.go(primaryItems[i].path),
        ),
      (
        icon: Iconsax.category,
        label: 'Menu',
        selected: currentIndex == primaryItems.length,
        onTap: () => _showMoreMenuSheet(context, user, primaryPaths),
      ),
    ];

    return NavigationBarTheme(
      data: const NavigationBarThemeData(
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ),
      child: Material(
        color: AppColors.white,
        elevation: 3,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final d in destinations)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: d.onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: d.selected
                                    ? AppColors.primary50
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                d.icon,
                                size: 22,
                                color: d.selected
                                    ? AppColors.primary
                                    : AppColors.gray500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              d.label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: d.selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: d.selected
                                    ? AppColors.primary
                                    : AppColors.gray500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMoreMenuSheet(
    BuildContext context,
    User? user,
    Set<String> primaryPaths,
  ) {
    final sections = _filteredSections(user?.role)
        .map((s) {
          final remaining = s.items
              .where((item) => !primaryPaths.contains(item.path))
              .toList();
          if (remaining.isEmpty) return null;
          return _MenuSection(s.title, remaining);
        })
        .whereType<_MenuSection>()
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.gray200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                for (final section in sections) ...[
                  if (section.title != null)
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 12, top: 8, bottom: 4),
                      child: Text(
                        section.title!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.gray400,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  for (final item in section.items)
                    ListTile(
                      leading: Icon(
                        item.icon,
                        color: location == item.path
                            ? AppColors.primary
                            : AppColors.gray600,
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          fontWeight: location == item.path
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: location == item.path
                              ? AppColors.primary
                              : AppColors.heading,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      selected: location == item.path,
                      selectedTileColor: AppColors.primary50,
                      onTap: () {
                        Navigator.pop(ctx);
                        context.go(item.path);
                      },
                    ),
                ],
                const Divider(),
                ListTile(
                  leading: const Icon(Iconsax.user, color: AppColors.gray600),
                  title: const Text('Profil'),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.go(AppRoutes.profile);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.location,
    required this.user,
  });

  final String location;
  final User? user;

  @override
  Widget build(BuildContext context) {
    final sections = _filteredSections(user?.role);

    return Container(
      color: AppColors.white,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              children: [
                Row(children: [
                  const AppLogo(size: 48),
                  const SizedBox(width: 12),
                  Text(
                    'Makromedia',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ]),
                const SizedBox(height: 24),
                for (final s in sections) ...[
                  if (s.title != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Text(
                        s.title!,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  for (final item in s.items)
                    _MenuTile(
                      item: item,
                      selected: location.startsWith(item.path),
                      onTap: () {
                        context.go(item.path);
                      },
                    ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          _UserTile(user: user),
        ],
      ),
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.user});

  final User? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (user == null) return const SizedBox.shrink();

    return InkWell(
      onTap: () {
        context.go(AppRoutes.profile);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primary,
              child: Text(
                user!.initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user!.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    user!.role.label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: () {
                ref.read(authProvider.notifier).logout();
              },
              icon: const Icon(
                Iconsax.logout,
                size: 18,
                color: AppColors.danger,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _MenuItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.white : AppColors.gray600;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Icon(item.icon, size: 22, color: fg),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  item.label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
