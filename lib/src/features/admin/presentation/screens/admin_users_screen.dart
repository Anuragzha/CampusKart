import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Students & Sellers Directory (/admin/users):
/// Live BUEST directory with summary KPIs, role filtering, ID verification,
/// suspension guard, and seller inventory inspection.
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final Set<String> _busyUids = <String>{};
  bool _refreshing = false;

  Future<void> _refreshDirectory() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(adminAuthProvider.notifier).refreshLive();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not refresh students: $e'),
            backgroundColor: AdminPalette.crimson,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _handleToggleVerify(StudentAccount student) async {
    final uid = student.user.uid;
    if (_busyUids.contains(uid)) return;
    setState(() => _busyUids.add(uid));
    try {
      await ref.read(studentsDirectoryProvider.notifier).toggleVerification(uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student.isVerified
                ? 'Verification revoked for ${student.user.displayName}.'
                : 'Verified BUEST ID for ${student.user.displayName}.',
          ),
          backgroundColor: student.isVerified
              ? AdminPalette.amber
              : AdminPalette.emerald,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification update failed: $e'),
          backgroundColor: AdminPalette.crimson,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyUids.remove(uid));
    }
  }

  Future<void> _handleToggleSuspend(StudentAccount student) async {
    final uid = student.user.uid;
    if (_busyUids.contains(uid)) return;

    if (!student.isSuspended) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AdminPalette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text(
            'Suspend Student Account?',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: AdminPalette.ink,
            ),
          ),
          content: Text(
            'Suspending ${student.user.displayName} (${student.rollNumber}) blocks them from signing in, posting listings, or sending messages.',
            style: const TextStyle(
              fontSize: 13.5,
              color: AdminPalette.textSecondary,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: AdminPalette.crimson,
              ),
              child: const Text('Suspend Account'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _busyUids.add(uid));
    try {
      await ref.read(studentsDirectoryProvider.notifier).toggleSuspension(uid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student.isSuspended
                ? 'Reinstated ${student.user.displayName}.'
                : 'Suspended ${student.user.displayName}.',
          ),
          backgroundColor: student.isSuspended
              ? AdminPalette.emerald
              : AdminPalette.crimson,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status update failed: $e'),
          backgroundColor: AdminPalette.crimson,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyUids.remove(uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final allStudents = ref.watch(studentsDirectoryProvider);
    final students = ref.watch(filteredStudentsProvider);
    final selectedFilter = ref.watch(studentFilterProvider);
    final searchQuery = ref.watch(studentSearchProvider);

    final verifiedCount =
        allStudents.where((s) => s.isVerified && !s.isSuspended).length;
    final sellersCount = allStudents
        .where((s) => s.user.listingsCount > 0 || s.completedDeals > 0)
        .length;
    final pendingCount =
        allStudents.where((s) => !s.isVerified && !s.isSuspended).length;
    final suspendedCount = allStudents.where((s) => s.isSuspended).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // KPI Summary Strip
              LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final cols = w >= 1000 ? 5 : (w >= 640 ? 3 : 2);
                  const gap = 12.0;
                  final cardWidth = (w - gap * (cols - 1)) / cols;
                  final metrics = [
                    _MiniDirectoryStat(
                      label: 'Total Accounts',
                      value: '${allStudents.length}',
                      active: selectedFilter == StudentFilter.all,
                      color: AdminPalette.ink,
                      onTap: () => ref
                          .read(studentFilterProvider.notifier)
                          .state = StudentFilter.all,
                    ),
                    _MiniDirectoryStat(
                      label: 'Active Sellers',
                      value: '$sellersCount',
                      active: selectedFilter == StudentFilter.sellers,
                      color: AdminPalette.accent,
                      onTap: () => ref
                          .read(studentFilterProvider.notifier)
                          .state = StudentFilter.sellers,
                    ),
                    _MiniDirectoryStat(
                      label: 'Verified IDs',
                      value: '$verifiedCount',
                      active: selectedFilter == StudentFilter.verified,
                      color: AdminPalette.emerald,
                      onTap: () => ref
                          .read(studentFilterProvider.notifier)
                          .state = StudentFilter.verified,
                    ),
                    _MiniDirectoryStat(
                      label: 'Pending Review',
                      value: '$pendingCount',
                      active: selectedFilter == StudentFilter.pending,
                      color: AdminPalette.amber,
                      onTap: () => ref
                          .read(studentFilterProvider.notifier)
                          .state = StudentFilter.pending,
                    ),
                    _MiniDirectoryStat(
                      label: 'Suspended',
                      value: '$suspendedCount',
                      active: selectedFilter == StudentFilter.suspended,
                      color: AdminPalette.crimson,
                      onTap: () => ref
                          .read(studentFilterProvider.notifier)
                          .state = StudentFilter.suspended,
                    ),
                  ];

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: metrics
                        .map((m) => SizedBox(width: cardWidth, child: m))
                        .toList(),
                  );
                },
              ),

              const SizedBox(height: 16),

              // Search & Refresh Toolbar
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 680;
                  final searchWidget = AdminSearchField(
                    hintText:
                        'Search by name, roll no, hostel, department, or email...',
                    value: searchQuery,
                    onChanged: (val) =>
                        ref.read(studentSearchProvider.notifier).state = val,
                  );
                  final refreshButton = OutlinedButton.icon(
                    onPressed: _refreshing ? null : _refreshDirectory,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminPalette.ink,
                      side: const BorderSide(color: AdminPalette.border),
                      backgroundColor: AdminPalette.surface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    icon: _refreshing
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Reload Live Data'),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchWidget,
                        const SizedBox(height: 10),
                        refreshButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: searchWidget),
                      const SizedBox(width: 12),
                      refreshButton,
                    ],
                  );
                },
              ),

              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: StudentFilter.values.map((filter) {
                  final selected = filter == selectedFilter;
                  return ChoiceChip(
                    label: Text(filter.label),
                    selected: selected,
                    onSelected: (_) =>
                        ref.read(studentFilterProvider.notifier).state = filter,
                    selectedColor: AdminPalette.accent,
                    backgroundColor: AdminPalette.surface,
                    side: BorderSide(
                      color:
                          selected ? AdminPalette.accent : AdminPalette.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AdminPalette.ink,
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              if (students.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: AdminPalette.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminPalette.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.person_search_rounded,
                        size: 36,
                        color: AdminPalette.textMuted,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        allStudents.isEmpty
                            ? 'No registered student accounts yet'
                            : 'No matching students in ${selectedFilter.label}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Students appear here automatically after registering in CampusKart.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AdminPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
                      return _StudentsTable(
                        students: students,
                        busyUids: _busyUids,
                        onInspect: (s) => _inspectStudent(context, s),
                        onToggleVerify: _handleToggleVerify,
                        onToggleSuspend: _handleToggleSuspend,
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: students.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final student = students[index];
                        return _StudentMobileCard(
                          student: student,
                          isBusy: _busyUids.contains(student.user.uid),
                          onInspect: () => _inspectStudent(context, student),
                          onToggleVerify: () => _handleToggleVerify(student),
                          onToggleSuspend: () => _handleToggleSuspend(student),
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

  Future<void> _inspectStudent(
    BuildContext context,
    StudentAccount student,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _StudentInspectDialog(
        studentUid: student.user.uid,
        onToggleVerify: () => _handleToggleVerify(student),
        onToggleSuspend: () => _handleToggleSuspend(student),
      ),
    );
  }
}

class _MiniDirectoryStat extends StatelessWidget {
  const _MiniDirectoryStat({
    required this.label,
    required this.value,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AdminPalette.accentSurface : AdminPalette.surface,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active ? AdminPalette.accent : AdminPalette.border,
              width: active ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AdminPalette.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: tabularMetricStyle.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _safeInitial(String name, String email) {
  final cleaned = name.trim();
  if (cleaned.isNotEmpty) return cleaned[0].toUpperCase();
  final mail = email.trim();
  if (mail.isNotEmpty) return mail[0].toUpperCase();
  return 'S';
}

class _StudentsTable extends StatelessWidget {
  const _StudentsTable({
    required this.students,
    required this.busyUids,
    required this.onInspect,
    required this.onToggleVerify,
    required this.onToggleSuspend,
  });

  final List<StudentAccount> students;
  final Set<String> busyUids;
  final ValueChanged<StudentAccount> onInspect;
  final ValueChanged<StudentAccount> onToggleVerify;
  final ValueChanged<StudentAccount> onToggleSuspend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const BoxDecoration(
              color: AdminPalette.surfaceSubtle,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: AdminPalette.border)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('Student', style: _headerStyle)),
                Expanded(
                  flex: 2,
                  child: Text('Role & Roll', style: _headerStyle),
                ),
                Expanded(
                  flex: 2,
                  child: Text('Department', style: _headerStyle),
                ),
                Expanded(flex: 2, child: Text('Status', style: _headerStyle)),
                Expanded(
                  flex: 2,
                  child: Text('Activity & Rating', style: _headerStyle),
                ),
                SizedBox(
                  width: 220,
                  child: Text(
                    'Actions',
                    textAlign: TextAlign.right,
                    style: _headerStyle,
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: students.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: AdminPalette.border),
            itemBuilder: (context, index) {
              final s = students[index];
              final isBusy = busyUids.contains(s.user.uid);
              final isSeller =
                  s.user.listingsCount > 0 || s.completedDeals > 0;
              final initial = _safeInitial(s.user.displayName, s.user.email);

              return InkWell(
                onTap: () => onInspect(s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: isSeller
                                  ? AdminPalette.accentSurface
                                  : AdminPalette.surfaceSubtle,
                              child: Text(
                                initial,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isSeller
                                      ? AdminPalette.accentDark
                                      : AdminPalette.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.user.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AdminPalette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.rollNumber,
                              style: tabularMetricStyle.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AdminPalette.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isSeller ? 'Seller • Active' : 'Buyer / Member',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSeller
                                    ? AdminPalette.accentDark
                                    : AdminPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.department,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AdminPalette.ink,
                              ),
                            ),
                            Text(
                              s.hostel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AdminPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _buildStatusPill(s),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.user.listingsCount} ads • ${s.completedDeals} deals',
                              style: tabularMetricStyle.copyWith(
                                fontSize: 12.5,
                                color: AdminPalette.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.user.rating > 0
                                  ? '${s.user.rating.toStringAsFixed(1)} rating • ${formatInr(s.totalVolumeInr)}'
                                  : 'No peer ratings yet',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminPalette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: isBusy
                            ? const Align(
                                alignment: Alignment.centerRight,
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => onToggleVerify(s),
                                    child: Text(
                                      s.isVerified ? 'Unverify' : 'Verify',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: s.isVerified
                                            ? AdminPalette.textSecondary
                                            : AdminPalette.emerald,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => onToggleSuspend(s),
                                    child: Text(
                                      s.isSuspended ? 'Reinstate' : 'Suspend',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: s.isSuspended
                                            ? AdminPalette.accentDark
                                            : AdminPalette.crimson,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Inspect details',
                                    onPressed: () => onInspect(s),
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                      color: AdminPalette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static const _headerStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AdminPalette.textMuted,
  );
}

class _StudentMobileCard extends StatelessWidget {
  const _StudentMobileCard({
    required this.student,
    required this.isBusy,
    required this.onInspect,
    required this.onToggleVerify,
    required this.onToggleSuspend,
  });

  final StudentAccount student;
  final bool isBusy;
  final VoidCallback onInspect;
  final VoidCallback onToggleVerify;
  final VoidCallback onToggleSuspend;

  @override
  Widget build(BuildContext context) {
    final isSeller =
        student.user.listingsCount > 0 || student.completedDeals > 0;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isSeller
                    ? AdminPalette.accentSurface
                    : AdminPalette.surfaceSubtle,
                child: Text(
                  _safeInitial(student.user.displayName, student.user.email),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isSeller
                        ? AdminPalette.accentDark
                        : AdminPalette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.user.displayName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AdminPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${student.rollNumber} • ${isSeller ? "Seller" : "Buyer"}',
                      style: tabularMetricStyle.copyWith(
                        fontSize: 12,
                        color: AdminPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusPill(student),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${student.hostel} • ${student.user.listingsCount} ads • ${student.completedDeals} deals (${formatInr(student.totalVolumeInr)})',
            style: tabularMetricStyle.copyWith(
              fontSize: 12.5,
              color: AdminPalette.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          if (isBusy)
            const SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: onToggleVerify,
                  child: Text(student.isVerified ? 'Unverify' : 'Verify ID'),
                ),
                OutlinedButton(
                  onPressed: onToggleSuspend,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: student.isSuspended
                        ? AdminPalette.accentDark
                        : AdminPalette.crimson,
                  ),
                  child: Text(student.isSuspended ? 'Reinstate' : 'Suspend'),
                ),
                FilledButton(
                  onPressed: onInspect,
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminPalette.accent,
                  ),
                  child: const Text('Inspect'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

Widget _buildStatusPill(StudentAccount student) {
  if (student.isSuspended) {
    return AdminStatusPill.danger('Suspended', icon: Icons.block_rounded);
  }
  if (student.isVerified) {
    return AdminStatusPill.success('Verified', icon: Icons.verified_outlined);
  }
  return AdminStatusPill.warning('Pending ID', icon: Icons.pending_outlined);
}

class _StudentInspectDialog extends ConsumerWidget {
  const _StudentInspectDialog({
    required this.studentUid,
    required this.onToggleVerify,
    required this.onToggleSuspend,
  });

  final String studentUid;
  final VoidCallback onToggleVerify;
  final VoidCallback onToggleSuspend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(studentsDirectoryProvider);
    final match = students.where((s) => s.user.uid == studentUid).toList();
    if (match.isEmpty) {
      return const SizedBox.shrink();
    }
    final student = match.first;
    final studentListings = ref
        .watch(moderationQueueProvider)
        .where((m) => m.listing.sellerId == studentUid)
        .toList();

    return Dialog(
      backgroundColor: AdminPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AdminPalette.accent,
                    child: Text(
                      _safeInitial(
                        student.user.displayName,
                        student.user.email,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.user.displayName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        Text(
                          student.user.email,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AdminPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildStatusPill(student),
                  AdminStatusPill.info(
                    (student.user.listingsCount > 0 ||
                            student.completedDeals > 0)
                        ? 'Active Seller'
                        : 'Student Buyer',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AdminPalette.border),
              const SizedBox(height: 16),
              _DetailRow('Roll Number', student.rollNumber),
              _DetailRow(
                'Department',
                '${student.department} (${student.semester})',
              ),
              _DetailRow('Hostel / Zone', student.hostel),
              _DetailRow('Active Listings', '${student.user.listingsCount}'),
              _DetailRow('Completed Deals', '${student.completedDeals}'),
              _DetailRow(
                'Peer Rating',
                student.user.rating > 0
                    ? '${student.user.rating.toStringAsFixed(1)} / 5.0'
                    : 'No ratings yet',
              ),
              _DetailRow(
                'Total Trade Volume',
                formatInr(student.totalVolumeInr),
              ),
              _DetailRow(
                'Open Reports Against',
                '${student.openReportsCount}',
              ),
              _DetailRow('Joined', formatRelativeTime(student.user.joinedAt)),
              if (studentListings.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Divider(height: 1, color: AdminPalette.border),
                const SizedBox(height: 12),
                Text(
                  'Posted Listings (${studentListings.length})',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ...studentListings.take(4).map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AdminPalette.canvas,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AdminPalette.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  m.listing.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${formatInr(m.listing.price)} • ${m.status.label}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AdminPalette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onToggleVerify();
                    },
                    child: Text(
                      student.isVerified
                          ? 'Revoke Verification'
                          : 'Verify Student',
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onToggleSuspend();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: student.isSuspended
                          ? AdminPalette.accent
                          : AdminPalette.crimson,
                    ),
                    child: Text(
                      student.isSuspended
                          ? 'Reinstate Account'
                          : 'Suspend Account',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 155,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AdminPalette.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: tabularMetricStyle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AdminPalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
