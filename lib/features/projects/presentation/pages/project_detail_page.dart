import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:mis_app/app/router/app_router.dart';
import 'package:mis_app/core/theme/app_colors.dart';
import 'package:mis_app/core/utils/formatters.dart';
import 'package:mis_app/core/utils/status_labels.dart';
import 'package:mis_app/core/utils/format_input.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mis_app/core/utils/form_validation.dart';
import 'package:mis_app/core/widgets/status_badge.dart';
import 'package:mis_app/features/auth/domain/entities/user.dart';
import 'package:mis_app/features/users/domain/entities/user.dart';
import 'package:mis_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:mis_app/features/projects/domain/entities/project.dart';
import 'package:mis_app/features/projects/presentation/providers/project_detail_providers.dart';
import 'package:mis_app/features/projects/presentation/providers/project_providers.dart';
import 'package:mis_app/features/projects/presentation/utils/project_date_rules.dart';
import 'package:mis_app/features/payments/presentation/providers/payment_providers.dart';
import 'package:mis_app/features/projects/presentation/widget/project_form_sheet.dart';
import 'package:mis_app/features/users/presentation/providers/user_providers.dart';
import 'package:mis_app/features/production-costs/domain/entities/production_cost.dart';
import 'package:mis_app/features/production-costs/presentation/providers/production_cost_providers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:mis_app/core/auth/access.dart';

class ProjectDetailPage extends ConsumerWidget {
  const ProjectDetailPage({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(projectDetailProvider(projectId));

    return Scaffold(
      backgroundColor: AppColors.gray50,
      appBar: AppBar(
        title: const Text('Detail Proyek',
            style: TextStyle(fontWeight: FontWeight.bold)),
        leading: IconButton(
            onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back)),
        actions: [
          if (detailAsync.hasValue)
            IconButton(
                onPressed: () async {
                  await ProjectFormSheet.show(context,
                      project: detailAsync.value);
                  ref.invalidate(projectDetailProvider(projectId));
                },
                icon: const Icon(
                  Iconsax.edit_2,
                  size: 20,
                ))
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Iconsax.danger, color: AppColors.danger, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Gagal memuat detail proyek. Coba lagi.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(
                  height: 16,
                ),
                FilledButton(
                    onPressed: () =>
                        ref.refresh(projectDetailProvider(projectId)),
                    child: const Text('Coba lagi'))
              ],
            ),
          ),
        ),
        data: (project) => _ProjectDetailContent(project: project),
      ),
    );
  }
}

class _ProjectDetailContent extends ConsumerWidget {
  const _ProjectDetailContent({required this.project});

  final Project project;

  BadgeTone _getStatusTone(ProjectStatus status) {
    switch (status) {
      case ProjectStatus.draft:
        return BadgeTone.info;
      case ProjectStatus.active:
        return BadgeTone.progress;
      case ProjectStatus.onHold:
        return BadgeTone.neutral;
      case ProjectStatus.completed:
        return BadgeTone.success;
      case ProjectStatus.cancelled:
        return BadgeTone.danger;
    }
  }

  // Role-based access helpers
  bool _canWriteTask(dynamic role) => role is! UserRole
      ? false
      : [
          UserRole.director,
          UserRole.finance,
          UserRole.projectManager,
        ].contains(role);
  bool _canUpdateTaskProgress(dynamic role) => role is! UserRole
      ? false
      : [
          UserRole.director,
          UserRole.projectManager,
          UserRole.production,
        ].contains(role);
  bool _isFinancial(dynamic role) => role is! UserRole
      ? false
      : [
          UserRole.director,
          UserRole.finance,
          UserRole.sales,
        ].contains(role);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final isFinancial = _isFinancial(role);

    // Bangun daftar tab berdasarkan role
    final tabs = <Tab>[];
    final views = <Widget>[];

    // Tab 1: Project Info (selalu)
    tabs.add(const Tab(text: 'Project Info'));
    views.add(_OverviewTab(project: project));

    // Tab: Tim & Progress
    tabs.add(const Tab(text: 'Tim & Progress'));
    views.add(_TeamProgressTab(projectId: project.id, role: role));

    // Tab 2: Production Cost / Payment (financial role + PM)
    if (isFinancial || role == UserRole.projectManager) {
      tabs.add(const Tab(text: 'Biaya Produksi'));
      views.add(
          _PaymentAndCostTab(projectId: project.id, isFinancial: isFinancial));
    }
    // Jika bukan financial tapi PM, tampilkan ringkas saja
    if (role == UserRole.projectManager && !isFinancial) {
      tabs.add(const Tab(text: 'Biaya Produksi'));
      views.add(_ProductionCostSummaryTab(projectId: project.id));
    }

    // Tab 3: Production Task (bisa akses PM/Finance/Direktur/Produksi)
    if (_canWriteTask(role) || role == UserRole.production) {
      tabs.add(const Tab(text: 'Production Task'));
      views.add(_ProductionTaskTab(
        projectId: project.id,
        canUpdateProgress: _canUpdateTaskProgress(role),
        canWrite: _canWriteTask(role),
      ));
    } else {
      tabs.add(const Tab(text: 'Production Task'));
      views.add(_TaskSummaryTab(projectId: project.id, role: role));
    }

    // Tab Lampiran (semua role yang bisa akses proyek; tulis dibatasi)
    tabs.add(const Tab(text: 'Lampiran'));
    views.add(_AttachmentsTab(
      projectId: project.id,
      canWrite: Access.canWriteAttachment(role),
    ));

    return DefaultTabController(
      length: tabs.length,
      child: Column(
        children: [
          Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: AppColors.primary50,
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          project.category.label,
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      StatusBadge(
                        label: project.status.label,
                        tone: _getStatusTone(project.status),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  Text(
                    project.name,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.heading),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                        color: AppColors.gray50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary200)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Iconsax.money_2,
                                size: 20, color: AppColors.primary),
                            SizedBox(
                              width: 8,
                            ),
                            Text(
                              'Nilai Kontrak',
                              style: TextStyle(
                                  color: AppColors.primary, fontSize: 13),
                            ),
                          ],
                        ),
                        Text(
                          Formatters.rupiah(project.contractValue),
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary),
                        )
                      ],
                    ),
                  ),
                ],
              )),
          Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                    bottom: BorderSide(color: AppColors.stroke, width: 1))),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.gray500,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: tabs,
            ),
          ),
          Expanded(child: TabBarView(children: views))
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.project});

  final Project project;

  Widget _buildInfoRow(
      {required IconData icon, required String label, required String value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: AppColors.gray100,
                borderRadius: BorderRadius.circular(8)),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.gray600,
            ),
          ),
          const SizedBox(
            width: 14,
          ),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.gray500)),
              const SizedBox(
                height: 2,
              ),
              Text(
                value,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading),
              )
            ],
          ))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.stroke),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi Proyek',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading),
                ),
                const Divider(
                  height: 24,
                  thickness: 1,
                  color: AppColors.stroke,
                ),
                _buildInfoRow(
                    icon: Iconsax.buildings,
                    label: 'Client / Company',
                    value: project.clientName),
                _buildInfoRow(
                    icon: Iconsax.user,
                    label: 'Manajer Proyek',
                    value: project.manager),
                _buildInfoRow(
                    icon: Iconsax.calendar_1,
                    label: 'Tanggal Event',
                    value: project.eventDate != null
                        ? DateFormat('dd MMMM yyyy', 'id_ID')
                            .format(project.eventDate!)
                        : '-'),
                _buildInfoRow(
                    icon: Iconsax.location,
                    label: 'Lokasi Acara',
                    value: project.venue != null && project.venue!.isNotEmpty
                        ? project.venue!
                        : 'Lokasi belum ditentukan'),
              ],
            ),
          ),
        ),
        const SizedBox(
          height: 14,
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.stroke)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'General Brief / Deskripsi',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading),
                ),
                const Divider(
                  height: 24,
                  thickness: 1,
                  color: AppColors.stroke,
                ),
                Text(
                  project.description != null && project.description!.isNotEmpty
                      ? project.description!
                      : 'Belum ada brief atau catatan tambahan untuk proyek ini.',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.gray700, height: 1.5),
                )
              ],
            ),
          ),
        ),
        const SizedBox(
          height: 16,
        )
      ],
    );
  }
}

class _PaymentAndCostTab extends ConsumerWidget {
  const _PaymentAndCostTab({
    required this.projectId,
    required this.isFinancial,
  });

  final String projectId;
  final bool isFinancial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final costsAsync = ref.watch(projectCostsProvider(projectId));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Biaya Produksi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.heading,
              ),
            ),
            if (canWriteCost(ref.watch(authProvider).user?.role))
              TextButton.icon(
                onPressed: () => _showCostForm(context, ref, projectId),
                icon: const Icon(Iconsax.add, size: 16),
                label: const Text('Tambah'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        costsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              const Text('Gagal memuat biaya produksi. Coba lagi.'),
          data: (costs) {
            if (costs.isEmpty) {
              return const Text('Belum ada data biaya produksi.');
            }
            final role = ref.watch(authProvider).user?.role;
            return Column(
              children: [
                for (final c in costs)
                  _CostCard(cost: c, projectId: projectId, role: role),
              ],
            );
          },
        ),
        if (isFinancial) ...[
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quotation',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.quotations),
                child: const Text('Kelola'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ref.watch(projectQuotationsProvider(projectId)).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    const Text('Gagal memuat quotation. Coba lagi.'),
                data: (items) {
                  if (items.isEmpty) {
                    return const Text('Belum ada data quotation.');
                  }
                  return Column(
                    children: [
                      for (final q in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              '${q['quotationNumber'] ?? q['number'] ?? 'Quotation'}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                                StatusLabels.document(q['status']?.toString())),
                            trailing: Text(
                              Formatters.rupiah(
                                double.tryParse(
                                            '${q['totalValue'] ?? q['totalAmount'] ?? 0}')
                                        ?.toInt() ??
                                    0,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Invoice',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading,
                ),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.invoices),
                child: const Text('Kelola'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ref.watch(projectInvoicesProvider(projectId)).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => const Text('Gagal memuat invoice. Coba lagi.'),
                data: (items) {
                  if (items.isEmpty) {
                    return const Text('Belum ada data invoice.');
                  }
                  return Column(
                    children: [
                      for (final inv in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              '${inv['invoiceNumber'] ?? inv['number'] ?? 'Invoice'}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(StatusLabels.document(
                                inv['status']?.toString())),
                            trailing: Text(
                              Formatters.rupiah(
                                double.tryParse(
                                            '${inv['amount'] ?? inv['totalAmount'] ?? 0}')
                                        ?.toInt() ??
                                    0,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pembayaran',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading,
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.push(AppRoutes.projectPayments(projectId)),
                child: const Text('Kelola'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ref.watch(paymentSummaryProvider(projectId)).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) =>
                    const Text('Gagal memuat pembayaran. Coba lagi.'),
                data: (summary) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _PayRow('Nilai Kontrak',
                            Formatters.rupiah(summary.contractValue.toInt())),
                        _PayRow('Total Terbayar',
                            Formatters.rupiah(summary.totalPaid.toInt())),
                        _PayRow('Sisa Tagihan',
                            Formatters.rupiah(summary.restOfBill.toInt()),
                            bold: true),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _ProductionTaskTab extends ConsumerWidget {
  const _ProductionTaskTab({
    required this.projectId,
    this.canUpdateProgress = false,
    this.canWrite = false,
  });

  final String projectId;
  final bool canUpdateProgress;
  final bool canWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(projectTasksProvider(projectId));

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          const Center(child: Text('Gagal memuat tugas proyek. Coba lagi.')),
      data: (tasks) {
        return Column(
          children: [
            if (canWrite)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () => _showTaskForm(context, ref),
                    icon: const Icon(Iconsax.add, size: 18),
                    label: const Text('Tambah Tugas'),
                  ),
                ),
              ),
            Expanded(
              child: tasks.isEmpty
                  ? const Center(child: Text('Belum ada tugas produksi.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: tasks.length,
                      itemBuilder: (_, i) {
                        final t = tasks[i];
                        final assigneeRaw = t['assignee'] ?? t['assignedTo'];
                        final assignee = assigneeRaw is Map
                            ? Map<String, dynamic>.from(assigneeRaw)
                            : null;
                        final status = '${t['status'] ?? 'TODO'}'.toUpperCase();
                        final progress = (t['progress'] is num)
                            ? (t['progress'] as num).toInt()
                            : int.tryParse('${t['progress'] ?? 0}') ?? 0;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(
                              '${t['title'] ?? t['name'] ?? 'Tugas'}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'PIC: ${assignee?['name'] ?? t['assigneeName'] ?? '-'}'
                              ' • Progress: $progress%',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: status,
                                  tone: status == 'DONE'
                                      ? BadgeTone.success
                                      : status == 'IN_PROGRESS'
                                          ? BadgeTone.progress
                                          : BadgeTone.neutral,
                                ),
                                if (canUpdateProgress || canWrite)
                                  PopupMenuButton<String>(
                                    onSelected: (v) async {
                                      if (v == 'progress') {
                                        await _showProgressDialog(
                                            context, ref, t);
                                      } else if (v == 'edit') {
                                        await _showTaskForm(context, ref,
                                            task: t);
                                      } else if (v == 'delete') {
                                        await _confirmDelete(context, ref, t);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (canUpdateProgress)
                                        const PopupMenuItem(
                                            value: 'progress',
                                            child: Text('Perbarui Progres')),
                                      if (canWrite)
                                        const PopupMenuItem(
                                            value: 'edit', child: Text('Edit')),
                                      if (canWrite)
                                        const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Hapus')),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showTaskForm(BuildContext context, WidgetRef ref,
      {Map<String, dynamic>? task}) async {
    final isEdit = task != null;
    final titleCtrl =
        TextEditingController(text: '${task?['title'] ?? task?['name'] ?? ''}');
    final notesCtrl = TextEditingController(
        text: '${task?['notes'] ?? task?['description'] ?? ''}');
    final progressCtrl =
        TextEditingController(text: '${task?['progress'] ?? 0}');
    String status = '${task?['status'] ?? 'TODO'}'.toUpperCase();
    if (!const ['TODO', 'IN_PROGRESS', 'DONE'].contains(status)) {
      status = 'TODO';
    }
    String? assignedToId = (task?['assignee'] as Map?)?['id']?.toString() ??
        task?['assignedToId']?.toString();

    // Batas proyek untuk Batas Waktu task (mirroring AddTaskModal FE &
    // BE assertDueDateAfterProjectStart). Bila data belum terbaca, tidak ada kendala.
    final project = ref.read(projectDetailProvider(projectId)).valueOrNull;
    DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
    String isoDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    String idDate(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    DateTime? toDateOnly(DateTime? d) =>
        d == null ? null : dateOnly(d.toLocal());

    final startDateOnly = toDateOnly(project?.startDate);
    final endDateOnly = toDateOnly(project?.endDate);

    final existingDue = task?['dueDate'] != null
        ? DateTime.tryParse('${task?['dueDate']}')?.toLocal()
        : null;
    DateTime taskDueDate = existingDue != null
        ? dateOnly(existingDue)
        : dateOnly(startDateOnly ?? endDateOnly ?? DateTime.now());
    String? taskDueError;

    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              top: 24,
              left: 20,
              right: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(isEdit ? 'Edit Task' : 'Tambah Tugas',
                      style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Judul Tugas'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                          value: 'TODO', child: Text('Belum Dikerjakan')),
                      DropdownMenuItem(
                          value: 'IN_PROGRESS',
                          child: Text('Sedang Dikerjakan')),
                      DropdownMenuItem(value: 'DONE', child: Text('Selesai')),
                    ],
                    onChanged: (v) => setSheet(() => status = v ?? 'TODO'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: progressCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Progres (0-100)'),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0 || n > 100) {
                        return 'Progres harus antara 0 sampai 100.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Catatan (opsional)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    readOnly: true,
                    onTap: () async {
                      final first = startDateOnly ?? DateTime(2000);
                      final last = endDateOnly ?? DateTime(2100);
                      final safeLast = last.isBefore(first) ? first : last;
                      final initial = clampDateToRange(
                          dateOnly(taskDueDate), first, safeLast);
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: initial,
                        firstDate: first,
                        lastDate: safeLast,
                      );
                      if (!ctx.mounted || picked == null) return;
                      setSheet(() {
                        taskDueDate = picked;
                        final errs = validateTaskDueDateRules(
                          dueDate: picked,
                          projectStart: startDateOnly,
                          projectEnd: endDateOnly,
                        );
                        taskDueError = errs.isEmpty ? null : errs.join(' ');
                      });
                    },
                    decoration: InputDecoration(
                      labelText: 'Batas Waktu',
                      hintText: idDate(taskDueDate),
                      suffixIcon: const Icon(Icons.calendar_today),
                    ),
                  ),
                  if (taskDueError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        taskDueError!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Consumer(builder: (context, ref, _) {
                    final teamAsync = ref.watch(productionTeamProvider);
                    return teamAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Memuat daftar PIC...',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.gray500)),
                              SizedBox(height: 8),
                              LinearProgressIndicator(),
                            ],
                          ),
                        ),
                        error: (e, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DropdownButtonFormField<String?>(
                              initialValue: assignedToId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                  labelText: 'Penanggung Jawab (PIC) (opsional)',
                                  helperText:
                                      'Gagal memuat daftar PIC. Anda masih bisa menyimpan tanpa PIC.'),
                              items: [
                                const DropdownMenuItem<String?>(
                                    value: null, child: Text('- Tidak ada -')),
                                if (assignedToId != null &&
                                    assignedToId!.isNotEmpty)
                                  DropdownMenuItem<String?>(
                                      value: assignedToId,
                                      child: Text('PIC saat ini ($assignedToId)')),
                              ],
                              onChanged: (v) => setSheet(() => assignedToId = v),
                            ),
                            const SizedBox(height: 4),
                            TextButton.icon(
                              onPressed: () => ref.invalidate(productionTeamProvider),
                              icon: const Icon(Iconsax.refresh, size: 16),
                              label: const Text('Coba muat PIC lagi'),
                            ),
                          ],
                        ),
                        data: (team) => DropdownButtonFormField<String?>(
                          initialValue: assignedToId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Penanggung Jawab (PIC) (opsional)'),
                          items: [
                            const DropdownMenuItem<String?>(
                                value: null, child: Text('- Tidak ada -')),
                            ...team.map((u) => DropdownMenuItem<String?>(
                                value: u.id,
                                child: Text(u.name,
                                    overflow: TextOverflow.ellipsis))),
                            if (assignedToId != null &&
                                assignedToId!.isNotEmpty &&
                                !team.any((u) => u.id == assignedToId))
                              DropdownMenuItem<String?>(
                                  value: assignedToId,
                                  child: Text('PIC saat ini ($assignedToId)')),
                          ],
                          onChanged: (v) => setSheet(() => assignedToId = v),
                        ),
                      );
                  }),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) {
                        showValidationToast(ctx, kValidationToastMessage);
                        return;
                      }
                      final dueErrors = validateTaskDueDateRules(
                        dueDate: taskDueDate,
                        projectStart: startDateOnly,
                        projectEnd: endDateOnly,
                      );
                      if (dueErrors.isNotEmpty) {
                        setSheet(() => taskDueError = dueErrors.join(' '));
                        showValidationToast(ctx, dueErrors.join(' '));
                        return;
                      }
                      final payload = <String, dynamic>{
                        'title': titleCtrl.text.trim(),
                        'status': status,
                        'progress': int.tryParse(progressCtrl.text.trim()) ?? 0,
                        'notes': notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                        'dueDate': isoDate(taskDueDate),
                        if (assignedToId != null && assignedToId!.isNotEmpty)
                          'assignedToId': assignedToId,
                      };
                      try {
                        final ctrl = ref.read(taskControllerProvider);
                        if (isEdit) {
                          await ctrl.updateTask(
                              projectId, '${task['id']}', payload);
                        } else {
                          await ctrl.createTask(projectId, payload);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(isEdit
                                  ? 'Task diperbarui.'
                                  : 'Task ditambahkan.')));
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text('Terjadi kesalahan. Coba lagi.'),
                              backgroundColor: AppColors.danger));
                        }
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

  Future<void> _showProgressDialog(
      BuildContext context, WidgetRef ref, Map<String, dynamic> task) async {
    final ctrl = TextEditingController(text: '${task['progress'] ?? 0}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Perbarui Progres'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Progres (0-100)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                final n = int.tryParse(ctrl.text.trim());
                if (n == null || n < 0 || n > 100) {
                  showValidationToast(
                      ctx, 'Progres harus antara 0 sampai 100.');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final progress = int.tryParse(ctrl.text.trim());
    if (progress == null || progress < 0 || progress > 100) {
      if (context.mounted) {
        showValidationToast(context, 'Progres harus antara 0 sampai 100.');
      }
      return;
    }
    try {
      await ref
          .read(taskControllerProvider)
          .updateProgress(projectId, '${task['id']}', progress);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Progres diperbarui.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Terjadi kesalahan. Coba lagi.'),
            backgroundColor: AppColors.danger));
      }
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: Text('Hapus tugas "${task['title'] ?? task['name'] ?? '-'}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(taskControllerProvider)
          .deleteTask(projectId, '${task['id']}');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Tugas dihapus.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Terjadi kesalahan. Coba lagi.'),
            backgroundColor: AppColors.danger));
      }
    }
  }
}

class _ProductionCostSummaryTab extends ConsumerWidget {
  const _ProductionCostSummaryTab({required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final costsAsync = ref.watch(projectCostsProvider(projectId));
    return costsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => const Text('Gagal memuat biaya produksi. Coba lagi.'),
      data: (costs) {
        if (costs.isEmpty) {
          return const Center(
            child: Text('Belum ada data biaya produksi.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: costs.length,
          itemBuilder: (_, i) {
            final c = costs[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  '${c['category'] ?? '-'}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${c['description'] ?? '-'}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.rupiah(
                        double.tryParse('${c['amount'] ?? 0}')?.round() ?? 0,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      StatusLabels.document(
                        (c['status']?.toString() ?? '').trim().isEmpty
                            ? 'PENDING'
                            : c['status']?.toString(),
                      ),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.gray500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TaskSummaryTab extends ConsumerWidget {
  const _TaskSummaryTab({required this.projectId, required this.role});

  final String projectId;
  final UserRole? role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(projectTasksProvider(projectId));
    return tasksAsync.when(
      loading: () => const CircularProgressIndicator(),
      error: (e, _) => const Text('Gagal memuat tugas. Coba lagi.'),
      data: (tasks) {
        if (tasks.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Belum ada tugas.'),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tasks.length,
          itemBuilder: (_, i) {
            final t = tasks[i];
            final title = t['title'] ?? t['name'] ?? 'Tugas';
            final status = t['status'] ?? 'TODO';
            final assigneeRaw = t['assignee'] ?? t['assignedTo'];
            final assignee = assigneeRaw is Map
                ? Map<String, dynamic>.from(assigneeRaw)
                : null;
            final assigneeName = assignee?['name'] ?? t['assigneeName'] ?? '-';
            return ListTile(
              title: Text(title),
              subtitle: Text('PIC: $assigneeName'),
              trailing: StatusBadge(
                label: status,
                tone: status.toUpperCase() == 'DONE'
                    ? BadgeTone.success
                    : BadgeTone.progress,
              ),
            );
          },
        );
      },
    );
  }
}

class _AttachmentsTab extends ConsumerWidget {
  const _AttachmentsTab({required this.projectId, required this.canWrite});
  final String projectId;
  final bool canWrite;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _iconFor(String mime) {
    if (mime.contains('pdf')) return Iconsax.document;
    if (mime.contains('excel') ||
        mime.contains('spreadsheet') ||
        mime.contains('csv')) {
      return Iconsax.document_text;
    }
    if (mime.contains('word') || mime.contains('wordprocessing')) {
      return Iconsax.document_1;
    }
    return Iconsax.document_upload;
  }

  Future<void> _pickAndUpload(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'xls',
        'xlsx',
        'doc',
        'docx',
        'csv',
        'txt'
      ],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final f = result.files.single;
    final bytes = f.bytes;
    if (bytes == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal membaca file. Coba lagi.')));
      }
      return;
    }
    // infer mime from extension (backend validates too)
    final ext = (f.extension ?? '').toLowerCase();
    const mimeByExt = {
      'pdf': 'application/pdf',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'csv': 'text/csv',
      'txt': 'text/plain',
    };
    final mime = mimeByExt[ext] ?? 'application/octet-stream';
    try {
      await ref.read(attachmentControllerProvider).upload(projectId,
          fileBytes: bytes, fileName: f.name, mimeType: mime);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lampiran berhasil diunggah.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'), backgroundColor: AppColors.danger));
      }
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lampiran'),
        content: Text('Hapus "${item['fileName'] ?? 'lampiran'}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(attachmentControllerProvider)
          .delete(projectId, '${item['id']}');
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Lampiran dihapus.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e'), backgroundColor: AppColors.danger));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(projectAttachmentsProvider(projectId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          const Center(child: Text('Gagal memuat lampiran. Coba lagi.')),
      data: (items) {
        return Column(
          children: [
            if (canWrite)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: () => _pickAndUpload(context, ref),
                    icon: const Icon(Iconsax.document_upload, size: 18),
                    label: const Text('Unggah Lampiran'),
                  ),
                ),
              ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Belum ada lampiran dokumen.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final a = items[i];
                        final name = '${a['fileName'] ?? 'file'}';
                        final mime = '${a['mimeType'] ?? ''}';
                        final size = (a['size'] is num)
                            ? (a['size'] as num).toInt()
                            : int.tryParse('${a['size'] ?? 0}') ?? 0;
                        final uploadedBy =
                            (a['uploadedBy'] as Map?)?['name'] ?? '-';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading:
                                Icon(_iconFor(mime), color: AppColors.primary),
                            title: Text(name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle:
                                Text('${_formatSize(size)} • oleh $uploadedBy'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Unduh / Buka',
                                  icon: const Icon(Iconsax.document_download),
                                  onPressed: () async {
                                    try {
                                      await ref
                                          .read(attachmentControllerProvider)
                                          .downloadAndOpen(
                                              projectId, '${a['id']}');
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text(
                                                    'Gagal mengunduh lampiran. Coba lagi.'),
                                                backgroundColor:
                                                    AppColors.danger));
                                      }
                                    }
                                  },
                                ),
                                if (canWrite)
                                  IconButton(
                                    tooltip: 'Hapus',
                                    icon: const Icon(Iconsax.trash,
                                        color: AppColors.danger),
                                    onPressed: () =>
                                        _confirmDelete(context, ref, a),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PayRow extends StatelessWidget {
  const _PayRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      );
}

class _CostCard extends ConsumerWidget {
  const _CostCard(
      {required this.cost, required this.projectId, required this.role});
  final Map<String, dynamic> cost;
  final String projectId;
  final dynamic role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ProductionCost.fromJson(cost);
    final status = c.status.toUpperCase();
    final tone = status == 'APPROVED'
        ? BadgeTone.success
        : status == 'REJECTED'
            ? BadgeTone.danger
            : BadgeTone.warning;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(
            c.description?.isNotEmpty == true ? c.description! : c.category,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${c.category} • ${c.executorName ?? '-'}'),
            if (c.rejectionNote != null && c.rejectionNote!.isNotEmpty)
              Text('Alasan tolak: ${c.rejectionNote}',
                  style:
                      const TextStyle(color: AppColors.danger, fontSize: 12)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Formatters.rupiah(c.amount.toInt()),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 4),
            StatusBadge(label: status, tone: tone),
          ],
        ),
        onTap: () => _showCostActions(context, ref, c, projectId, role),
      ),
    );
  }
}

Future<void> _showCostActions(BuildContext context, WidgetRef ref,
    ProductionCost c, String projectId, dynamic role) async {
  final canEdit = canWriteCost(role as dynamic) && c.status != 'APPROVED';
  final canSubmit = canSubmitCost(role as dynamic) && c.status == 'PENDING';
  final canDecide = canDecideCost(role as dynamic) && c.status == 'PENDING';
  await showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                c.description?.isNotEmpty == true ? c.description! : c.category,
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
                'Jumlah: ${Formatters.rupiah(c.amount.toInt())} • Status: ${c.status}'),
            const SizedBox(height: 12),
            if (canEdit)
              ListTile(
                leading: const Icon(Iconsax.edit_2),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showCostForm(context, ref, projectId, existing: c);
                },
              ),
            if (canSubmit)
              ListTile(
                leading: const Icon(Iconsax.send_2),
                title: const Text('Ajukan (Submit)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await ref
                      .read(productionCostControllerProvider.notifier)
                      .submit(c.id, projectId: projectId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Biaya diajukan.'
                            : ref
                                .read(productionCostControllerProvider.notifier)
                                .errorMessage)));
                  }
                },
              ),
            if (canDecide) ...[
              ListTile(
                leading:
                    const Icon(Iconsax.tick_circle, color: AppColors.primary),
                title: const Text('Setujui'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await ref
                      .read(productionCostControllerProvider.notifier)
                      .approve(c.id, projectId: projectId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Biaya disetujui.'
                            : ref
                                .read(productionCostControllerProvider.notifier)
                                .errorMessage)));
                  }
                },
              ),
              ListTile(
                leading:
                    const Icon(Iconsax.close_circle, color: AppColors.danger),
                title: const Text('Tolak'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final noteCtrl = TextEditingController();
                  final reason = await showDialog<String>(
                    context: context,
                    builder: (dctx) => AlertDialog(
                      title: const Text('Tolak Biaya'),
                      content: TextField(
                          controller: noteCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Alasan penolakan')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dctx),
                            child: const Text('Batal')),
                        FilledButton(
                            onPressed: () =>
                                Navigator.pop(dctx, noteCtrl.text.trim()),
                            child: const Text('Tolak')),
                      ],
                    ),
                  );
                  if (reason == null || reason.isEmpty) return;
                  final ok = await ref
                      .read(productionCostControllerProvider.notifier)
                      .reject(c.id, reason, projectId: projectId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Biaya ditolak.'
                            : ref
                                .read(productionCostControllerProvider.notifier)
                                .errorMessage)));
                  }
                },
              ),
            ],
            if (canEdit)
              ListTile(
                leading: const Icon(Iconsax.trash, color: AppColors.danger),
                title: const Text('Hapus'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dctx) => AlertDialog(
                      title: const Text('Hapus Biaya Produksi'),
                      content: Text(
                          'Yakin ingin menghapus biaya "${c.category}"?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dctx, false),
                            child: const Text('Batal')),
                        FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: AppColors.danger),
                            onPressed: () => Navigator.pop(dctx, true),
                            child: const Text('Hapus')),
                      ],
                    ),
                  );
                  if (confirm != true) return;
                  final ok = await ref
                      .read(productionCostControllerProvider.notifier)
                      .delete(c.id, projectId);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Biaya dihapus.'
                            : ref
                                .read(productionCostControllerProvider.notifier)
                                .errorMessage)));
                  }
                },
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _showCostForm(
    BuildContext context, WidgetRef ref, String projectId,
    {ProductionCost? existing}) async {
  final catCtrl = TextEditingController(text: existing?.category ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final execCtrl = TextEditingController(text: existing?.executorName ?? '');
  final unitCtrl = TextEditingController(
      text: existing != null ? formatInputNumber(existing.unitPrice) : '');
  final qtyCtrl = TextEditingController(text: '${existing?.quantity ?? 1}');
  final freqCtrl = TextEditingController(text: '${existing?.frequency ?? 1}');
  final periodCtrl = TextEditingController(text: existing?.period ?? '');
  final formKey = GlobalKey<FormState>();

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  existing == null
                      ? 'Tambah Biaya Produksi'
                      : 'Edit Biaya Produksi',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextFormField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Kategori *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null),
              const SizedBox(height: 8),
              TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Deskripsi')),
              const SizedBox(height: 8),
              TextFormField(
                  controller: execCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nama Vendor / Pelaksana')),
              const SizedBox(height: 8),
              TextFormField(
                  controller: unitCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ThousandsNumberFormatter()],
                  decoration:
                      const InputDecoration(labelText: 'Harga Satuan *'),
                  validator: (v) =>
                      (parseFormattedNumber((v ?? '').trim()) == null)
                          ? 'Angka tidak valid'
                          : null),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: TextFormField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Qty'))),
                const SizedBox(width: 8),
                Expanded(
                    child: TextFormField(
                        controller: freqCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Frekuensi'))),
              ]),
              const SizedBox(height: 8),
              TextFormField(
                  controller: periodCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Periode (opsional)')),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) {
                    showValidationToast(ctx, kValidationToastMessage);
                    return;
                  }
                  final ctrl =
                      ref.read(productionCostControllerProvider.notifier);
                  bool success;
                  if (existing == null) {
                    success = await ctrl.create(
                      projectId: projectId,
                      category: catCtrl.text.trim(),
                      unitPrice: parseFormattedNumber(unitCtrl.text.trim())
                              ?.toDouble() ??
                          0,
                      quantity: int.tryParse(qtyCtrl.text.trim()) ?? 1,
                      frequency: int.tryParse(freqCtrl.text.trim()) ?? 1,
                      description: descCtrl.text.trim().isEmpty
                          ? null
                          : descCtrl.text.trim(),
                      executorName: execCtrl.text.trim().isEmpty
                          ? null
                          : execCtrl.text.trim(),
                      period: periodCtrl.text.trim().isEmpty
                          ? null
                          : periodCtrl.text.trim(),
                    );
                  } else {
                    success = await ctrl.update(
                        existing.id,
                        ProductionCost(
                          id: existing.id,
                          projectId: projectId,
                          category: catCtrl.text.trim(),
                          description: descCtrl.text.trim().isEmpty
                              ? null
                              : descCtrl.text.trim(),
                          executorName: execCtrl.text.trim().isEmpty
                              ? null
                              : execCtrl.text.trim(),
                          unitPrice: parseFormattedNumber(unitCtrl.text.trim())
                                  ?.toDouble() ??
                              0,
                          quantity: int.tryParse(qtyCtrl.text.trim()) ?? 1,
                          frequency: int.tryParse(freqCtrl.text.trim()) ?? 1,
                          period: periodCtrl.text.trim().isEmpty
                              ? null
                              : periodCtrl.text.trim(),
                          amount: existing.amount,
                          status: existing.status,
                        ));
                  }
                  if (ctx.mounted) Navigator.pop(ctx, success);
                },
                child: Text(existing == null ? 'Simpan' : 'Update'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (ok == true && context.mounted) {
    ref.invalidate(projectCostsProvider(projectId));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            existing == null ? 'Biaya ditambahkan.' : 'Biaya diperbarui.')));
  } else if (ok == false && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            ref.read(productionCostControllerProvider.notifier).errorMessage),
        backgroundColor: AppColors.danger));
  }
}

class _TeamProgressTab extends ConsumerWidget {
  const _TeamProgressTab({required this.projectId, required this.role});
  final String projectId;
  final dynamic role;

  bool get _canWriteMember =>
      role != null &&
      [
        UserRole.director,
        UserRole.finance,
        UserRole.sales,
        UserRole.projectManager
      ].contains(role);
  bool get _canWriteLink => _canWriteMember;
  bool get _canWriteProgress =>
      role != null &&
      [UserRole.director, UserRole.projectManager, UserRole.production]
          .contains(role);
  bool get _canDeleteProgress =>
      role != null &&
      [UserRole.director, UserRole.projectManager].contains(role);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _SectionHeader(
            title: 'Anggota Tim',
            onAdd: _canWriteMember ? () => _addMember(context, ref) : null),
        ref.watch(projectMembersProvider(projectId)).when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => const Text('Gagal memuat anggota. Coba lagi.'),
              data: (items) => items.isEmpty
                  ? const Text('Belum ada anggota.')
                  : Column(children: [
                      for (final m in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Iconsax.user,
                                color: AppColors.primary),
                            title: Text('${(m['user'] ?? m)['name'] ?? '-'}'),
                            subtitle:
                                Text('${(m['user'] ?? m)['email'] ?? ''}'),
                            trailing: _canWriteMember
                                ? IconButton(
                                    icon: const Icon(Iconsax.trash,
                                        color: AppColors.danger),
                                    onPressed: () async {
                                      final userId =
                                          '${(m['user'] ?? m)['id'] ?? m['userId']}';
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Hapus Anggota'),
                                          content: Text(
                                              'Hapus ${(m['user'] ?? m)['name'] ?? 'anggota ini'} dari tim proyek?'),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: const Text('Batal')),
                                            FilledButton(
                                                style: FilledButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.danger),
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: const Text('Hapus')),
                                          ],
                                        ),
                                      );
                                      if (confirm != true) return;
                                      await ref
                                          .read(projectMemberControllerProvider)
                                          .remove(projectId, userId);
                                    },
                                  )
                                : null,
                          ),
                        ),
                    ]),
            ),
        const SizedBox(height: 20),
        _SectionHeader(
            title: 'Link Proyek',
            onAdd: _canWriteLink ? () => _addOrEditLink(context, ref) : null),
        ref.watch(projectLinksProvider(projectId)).when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => const Text('Gagal memuat tautan. Coba lagi.'),
              data: (items) => items.isEmpty
                  ? const Text('Belum ada link.')
                  : Column(children: [
                      for (final l in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            onTap: () =>
                                _openProjectLink(context, '${l['url'] ?? ''}'),
                            leading: const Icon(Iconsax.link,
                                color: AppColors.primary),
                            title: Text('${l['label'] ?? '-'}'),
                            subtitle:
                                Text('${l['url'] ?? ''}\n${l['type'] ?? ''}'),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Buka tautan',
                                  icon: const Icon(Icons.open_in_new, size: 18),
                                  onPressed: () => _openProjectLink(
                                      context, '${l['url'] ?? ''}'),
                                ),
                                if (_canWriteLink)
                                  PopupMenuButton<String>(
                                    onSelected: (v) async {
                                      if (v == 'edit') {
                                        _addOrEditLink(context, ref,
                                            existing: l);
                                      }
                                      if (v == 'delete') {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (dctx) => AlertDialog(
                                            title: const Text('Hapus Tautan'),
                                            content: Text(
                                                'Yakin ingin menghapus tautan "${l['label'] ?? '-'}"?'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () => Navigator.pop(
                                                      dctx, false),
                                                  child: const Text('Batal')),
                                              FilledButton(
                                                  style: FilledButton.styleFrom(
                                                      backgroundColor:
                                                          AppColors.danger),
                                                  onPressed: () => Navigator.pop(
                                                      dctx, true),
                                                  child: const Text('Hapus')),
                                            ],
                                          ),
                                        );
                                        if (confirm != true) return;
                                        await ref
                                            .read(projectLinkControllerProvider)
                                            .delete(projectId, '${l['id']}');
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                          value: 'edit', child: Text('Edit')),
                                      PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Hapus')),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ]),
            ),
        const SizedBox(height: 20),
        _SectionHeader(
            title: 'Progres',
            onAdd: _canWriteProgress
                ? () => _addOrEditProgress(context, ref)
                : null),
        ref.watch(projectProgressProvider(projectId)).when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => const Text('Gagal memuat progres. Coba lagi.'),
              data: (items) => items.isEmpty
                  ? const Text('Belum ada progres.')
                  : Column(children: [
                      for (final p in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: AppColors.primary50,
                                child: Text('${p['percentage'] ?? 0}%',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.primary))),
                            title: Text('${p['notes'] ?? '-'}'),
                            subtitle: Text('${p['createdAt'] ?? ''}'),
                            trailing: (_canWriteProgress || _canDeleteProgress)
                                ? PopupMenuButton<String>(
                                    onSelected: (v) async {
                                      if (v == 'edit') {
                                        _addOrEditProgress(context, ref,
                                            existing: p);
                                      }
                                      if (v == 'delete') {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (dctx) => AlertDialog(
                                            title: const Text('Hapus Progres'),
                                            content: const Text(
                                                'Yakin ingin menghapus progres ini?'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () => Navigator.pop(
                                                      dctx, false),
                                                  child: const Text('Batal')),
                                              FilledButton(
                                                  style: FilledButton.styleFrom(
                                                      backgroundColor:
                                                          AppColors.danger),
                                                  onPressed: () => Navigator.pop(
                                                      dctx, true),
                                                  child: const Text('Hapus')),
                                            ],
                                          ),
                                        );
                                        if (confirm != true) return;
                                        await ref
                                            .read(
                                                projectProgressControllerProvider)
                                            .delete(projectId, '${p['id']}');
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (_canWriteProgress)
                                        const PopupMenuItem(
                                            value: 'edit', child: Text('Edit')),
                                      if (_canDeleteProgress)
                                        const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Hapus')),
                                    ],
                                  )
                                : null,
                          ),
                        ),
                    ]),
            ),
      ],
    );
  }

  Future<void> _addMember(BuildContext context, WidgetRef ref) async {
    List<UserAccount> team;
    try {
      team = await ref.read(productionTeamProvider.future);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal memuat tim produksi. '
            '${e.toString().replaceFirst('Exception: ', '')}'),
        backgroundColor: AppColors.danger,
      ));
      return;
    }
    if (team.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada anggota tim produksi aktif.')),
      );
      return;
    }
    String? selected;
    bool submitting = false;
    if (!context.mounted) return;
    await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Anggota'),
          content: DropdownButtonFormField<String>(
            isExpanded: true,
            items: team
                .map((u) => DropdownMenuItem(
                    value: u.id,
                    child: Text(u.name, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: (v) => selected = v,
            decoration: const InputDecoration(labelText: 'User Produksi'),
          ),
          actions: [
            TextButton(
                onPressed: submitting ? null : () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (selected == null) return;
                      setState(() => submitting = true);
                      try {
                        await ref
                            .read(projectMemberControllerProvider)
                            .add(projectId, selected!);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                                content: Text('Anggota ditambahkan.')),
                          );
                          Navigator.pop(ctx, true);
                        }
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setState(() => submitting = false);
                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                          content: Text('Gagal menambah anggota. '
                              '${e.toString().replaceFirst('Exception: ', '')}'),
                          backgroundColor: AppColors.danger,
                        ));
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openProjectLink(BuildContext context, String rawUrl) async {
    final url = rawUrl.trim();
    final err = urlValidator(url, field: 'Tautan');
    if (err != null) {
      showValidationToast(context, err);
      return;
    }
    final uri = Uri.parse(url);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Tautan Eksternal'),
        content: Text(
            'Anda akan keluar dari aplikasi untuk membuka tautan ini. Lanjutkan?\n\n$url'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buka')),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showValidationToast(
          context, 'Tidak dapat membuka tautan. Pastikan URL valid.');
    }
  }

  Future<void> _addOrEditLink(BuildContext context, WidgetRef ref,
      {Map<String, dynamic>? existing}) async {
    final labelCtrl =
        TextEditingController(text: '${existing?['label'] ?? ''}');
    final urlCtrl = TextEditingController(text: '${existing?['url'] ?? ''}');
    String type = '${existing?['type'] ?? 'DELIVERABLE'}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Link' : 'Edit Link'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(labelText: 'Label')),
          TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(labelText: 'URL')),
          DropdownButtonFormField<String>(
            isExpanded: true,
              initialValue: type,
              items: const [
                DropdownMenuItem(
                    value: 'DELIVERABLE', child: Text('Deliverable')),
                DropdownMenuItem(value: 'ADDITIONAL', child: Text('Additional'))
              ],
              onChanged: (v) => type = v ?? type,
              decoration: const InputDecoration(labelText: 'Tipe')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final urlErr = urlValidator(urlCtrl.text, field: 'URL');
    if (urlErr != null) {
      if (context.mounted) showValidationToast(context, urlErr);
      return;
    }
    if (labelCtrl.text.trim().isEmpty) {
      if (context.mounted) {
        showValidationToast(context, 'Label tautan wajib diisi.');
      }
      return;
    }
    final payload = {
      'label': labelCtrl.text.trim(),
      'url': urlCtrl.text.trim(),
      'type': type
    };
    if (existing == null) {
      await ref.read(projectLinkControllerProvider).create(projectId, payload);
    } else {
      await ref
          .read(projectLinkControllerProvider)
          .update(projectId, '${existing['id']}', payload);
    }
  }

  Future<void> _addOrEditProgress(BuildContext context, WidgetRef ref,
      {Map<String, dynamic>? existing}) async {
    final pctCtrl =
        TextEditingController(text: '${existing?['percentage'] ?? 0}');
    final notesCtrl =
        TextEditingController(text: '${existing?['notes'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Progres' : 'Edit Progres'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: pctCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Progres (0-100)')),
          TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Catatan')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                final p = parsePlainNumber(pctCtrl.text.trim());
                if (p == null || p < 0 || p > 100) {
                  showValidationToast(
                      ctx, 'Persentase harus antara 0 sampai 100.');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final payload = {
      'percentage': parsePlainNumber(pctCtrl.text.trim()) ?? 0,
      'notes': notesCtrl.text.trim()
    };
    if (existing == null) {
      await ref
          .read(projectProgressControllerProvider)
          .create(projectId, payload);
    } else {
      await ref
          .read(projectProgressControllerProvider)
          .update(projectId, '${existing['id']}', payload);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onAdd});
  final String title;
  final VoidCallback? onAdd;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading)),
          if (onAdd != null)
            IconButton(
                onPressed: onAdd,
                icon: const Icon(Iconsax.add_circle, color: AppColors.primary)),
        ],
      );
}
