import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Students & Sellers Directory (/admin/users):
/// Searchable BUEST directory with Roll No, Hostel/Dept, Verification & Suspend toggles.
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(filteredStudentsProvider);
    final selectedFilter = ref.watch(studentFilterProvider);
    final searchQuery = ref.watch(studentSearchProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminSearchField(
                hintText:
                    'Search students by name, roll no (e.g. 23UCS102), hostel, department, or email...',
                value: searchQuery,
                onChanged: (val) =>
                    ref.read(studentSearchProvider.notifier).state = val,
              ),
              const SizedBox(height: 14),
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
                    selectedColor: AdminPalette.ink,
                    backgroundColor: AdminPalette.surface,
                    side: BorderSide(
                      color: selected ? AdminPalette.ink : AdminPalette.border,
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
                  child: const Column(
                    children: [
                      Icon(
                        Icons.person_search_rounded,
                        size: 36,
                        color: AdminPalette.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No matching BUEST students found',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.ink,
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
                        onInspect: (s) => _inspectStudent(context, s),
                        onToggleVerify: (uid) => ref
                            .read(studentsDirectoryProvider.notifier)
                            .toggleVerification(uid),
                        onToggleSuspend: (uid) => ref
                            .read(studentsDirectoryProvider.notifier)
                            .toggleSuspension(uid),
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
                          onInspect: () => _inspectStudent(context, student),
                          onToggleVerify: () => ref
                              .read(studentsDirectoryProvider.notifier)
                              .toggleVerification(student.user.uid),
                          onToggleSuspend: () => ref
                              .read(studentsDirectoryProvider.notifier)
                              .toggleSuspension(student.user.uid),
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
      builder: (_) => _StudentInspectDialog(studentUid: student.user.uid),
    );
  }
}

class _StudentsTable extends StatelessWidget {
  const _StudentsTable({
    required this.students,
    required this.onInspect,
    required this.onToggleVerify,
    required this.onToggleSuspend,
  });

  final List<StudentAccount> students;
  final ValueChanged<StudentAccount> onInspect;
  final ValueChanged<String> onToggleVerify;
  final ValueChanged<String> onToggleSuspend;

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
              color: AdminPalette.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              border: Border(bottom: BorderSide(color: AdminPalette.border)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 3, child: Text('Student', style: _headerStyle)),
                Expanded(flex: 2, child: Text('Roll No', style: _headerStyle)),
                Expanded(
                  flex: 3,
                  child: Text('Hostel / Dept', style: _headerStyle),
                ),
                Expanded(flex: 2, child: Text('Status', style: _headerStyle)),
                Expanded(
                  flex: 2,
                  child: Text('Listings / Deals', style: _headerStyle),
                ),
                SizedBox(
                  width: 240,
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
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.user.displayName,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AdminPalette.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.user.email,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AdminPalette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        s.rollNumber,
                        style: tabularMetricStyle.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.ink,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.department,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AdminPalette.ink,
                            ),
                          ),
                          Text(
                            s.hostel,
                            style: const TextStyle(
                              fontSize: 12,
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
                      child: Text(
                        '${s.user.listingsCount} active • ${s.completedDeals} sold',
                        style: tabularMetricStyle.copyWith(
                          fontSize: 12.5,
                          color: AdminPalette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 240,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => onToggleVerify(s.user.uid),
                            child: Text(
                              s.isVerified ? 'Unverify' : 'Verify',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: s.isVerified
                                    ? AdminPalette.textSecondary
                                    : AdminPalette.emerald,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => onToggleSuspend(s.user.uid),
                            child: Text(
                              s.isSuspended ? 'Reinstate' : 'Suspend',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: s.isSuspended
                                    ? AdminPalette.accentDark
                                    : AdminPalette.crimson,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Inspect student details',
                            onPressed: () => onInspect(s),
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                              color: AdminPalette.ink,
                            ),
                          ),
                        ],
                      ),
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

  static const _headerStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AdminPalette.textMuted,
  );
}

class _StudentMobileCard extends StatelessWidget {
  const _StudentMobileCard({
    required this.student,
    required this.onInspect,
    required this.onToggleVerify,
    required this.onToggleSuspend,
  });

  final StudentAccount student;
  final VoidCallback onInspect;
  final VoidCallback onToggleVerify;
  final VoidCallback onToggleSuspend;

  @override
  Widget build(BuildContext context) {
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
                      '${student.rollNumber} • ${student.department}',
                      style: tabularMetricStyle.copyWith(
                        fontSize: 12.5,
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
            '${student.hostel} • ${student.user.listingsCount} listings • ${student.completedDeals} deals (${formatInr(student.totalVolumeInr)})',
            style: tabularMetricStyle.copyWith(
              fontSize: 12.5,
              color: AdminPalette.textMuted,
            ),
          ),
          const SizedBox(height: 10),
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
                  backgroundColor: AdminPalette.ink,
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
  const _StudentInspectDialog({required this.studentUid});

  final String studentUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref
        .watch(studentsDirectoryProvider)
        .firstWhere((s) => s.user.uid == studentUid);

    return Dialog(
      backgroundColor: AdminPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AdminPalette.sidebarBg,
                    child: Text(
                      student.user.displayName.substring(0, 1).toUpperCase(),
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
              _buildStatusPill(student),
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
                'Total Trade Volume',
                formatInr(student.totalVolumeInr),
              ),
              _DetailRow('Open Reports Against', '${student.openReportsCount}'),
              _DetailRow('Joined', formatRelativeTime(student.user.joinedAt)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => ref
                        .read(studentsDirectoryProvider.notifier)
                        .toggleVerification(student.user.uid),
                    child: Text(
                      student.isVerified
                          ? 'Revoke Verification'
                          : 'Verify Student',
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => ref
                        .read(studentsDirectoryProvider.notifier)
                        .toggleSuspension(student.user.uid),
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
