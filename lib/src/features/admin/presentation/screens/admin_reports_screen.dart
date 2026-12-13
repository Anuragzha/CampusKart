import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Buyer-Seller Disputes, Chat Flags & Spam Reports (/admin/chats-reports, /admin/reports).
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(filteredReportsProvider);
    final selectedFilter = ref.watch(reportFilterProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 680;
                  final filterChips = Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ReportFilter.values.map((filter) {
                      final selected = filter == selectedFilter;
                      return ChoiceChip(
                        label: Text(filter.label),
                        selected: selected,
                        onSelected: (_) =>
                            ref.read(reportFilterProvider.notifier).state =
                                filter,
                        selectedColor: AdminPalette.accent,
                        backgroundColor: AdminPalette.surface,
                        side: BorderSide(
                          color: selected
                              ? AdminPalette.accent
                              : AdminPalette.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AdminPalette.ink,
                        ),
                      );
                    }).toList(),
                  );

                  final spotsLink = OutlinedButton.icon(
                    onPressed: () => context.go('/admin/meetup-spots'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminPalette.ink,
                      side: const BorderSide(color: AdminPalette.border),
                      backgroundColor: AdminPalette.surface,
                    ),
                    icon: const Icon(Icons.location_on_outlined, size: 17),
                    label: const Text('Manage Safe Meetup Spots'),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        filterChips,
                        const SizedBox(height: 12),
                        spotsLink,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: filterChips),
                      const SizedBox(width: 12),
                      spotsLink,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (reports.isEmpty)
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
                        Icons.verified_outlined,
                        size: 36,
                        color: AdminPalette.emerald,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No reports in this category',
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
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return _ReportCard(
                      report: report,
                      onReview: () => _openReportDialog(context, report),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReportDialog(
    BuildContext context,
    CampusReport report,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ReportTriageDialog(report: report),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onReview});

  final CampusReport report;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final severityPill = switch (report.severity) {
      ReportSeverity.high => AdminStatusPill.danger(
        'High Severity',
        icon: Icons.priority_high_rounded,
      ),
      ReportSeverity.medium => AdminStatusPill.warning('Medium Severity'),
      ReportSeverity.low => AdminStatusPill.neutral('Low Severity'),
    };

    final statusPill = switch (report.status) {
      ReportStatus.open => AdminStatusPill.danger('Open'),
      ReportStatus.investigating => AdminStatusPill.warning('Investigating'),
      ReportStatus.resolved => AdminStatusPill.success('Resolved'),
      ReportStatus.dismissed => AdminStatusPill.neutral('Dismissed'),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: report.severity == ReportSeverity.high && report.isPending
              ? AdminPalette.crimson.withValues(alpha: 0.35)
              : AdminPalette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AdminStatusPill.info(report.id.toUpperCase()),
              statusPill,
              severityPill,
              AdminStatusPill.neutral(report.category),
              Text(
                formatRelativeTime(report.createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AdminPalette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report.listingTitle,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Reported: ${report.reportedUserName} (${report.reportedUserRollNo})  •  Reporter: ${report.reporterName} (${report.reporterRollNo})',
            style: const TextStyle(
              fontSize: 12.5,
              color: AdminPalette.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            report.description,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminPalette.canvas,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdminPalette.border),
            ),
            child: Text(
              'Evidence (${report.chatThreadId}): ${report.evidenceSnippet}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AdminPalette.textSecondary,
              ),
            ),
          ),
          if (report.resolutionNote != null) ...[
            const SizedBox(height: 8),
            Text(
              'Resolution: ${report.resolutionNote}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminPalette.emerald,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: onReview,
              style: FilledButton.styleFrom(
                backgroundColor: AdminPalette.ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.policy_outlined, size: 17),
              label: const Text('Review & Resolve'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTriageDialog extends ConsumerStatefulWidget {
  const _ReportTriageDialog({required this.report});

  final CampusReport report;

  @override
  ConsumerState<_ReportTriageDialog> createState() =>
      _ReportTriageDialogState();
}

class _ReportTriageDialogState extends ConsumerState<_ReportTriageDialog> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.report.resolutionNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return Dialog(
      backgroundColor: AdminPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Triage Report ${report.id.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AdminPalette.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${report.category} • ${report.listingTitle}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AdminPalette.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                report.description,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminPalette.canvas,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminPalette.border),
                ),
                child: Text(
                  report.evidenceSnippet,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminPalette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Moderator Resolution Note',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteController,
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AdminPalette.ink,
                ),
                decoration: InputDecoration(
                  hintText:
                      'e.g. Issued warning to seller; reinforced in-app meetup rule.',
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: AdminPalette.textMuted,
                  ),
                  filled: true,
                  fillColor: AdminPalette.canvas,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AdminPalette.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AdminPalette.border),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => _apply(ReportStatus.dismissed),
                    child: const Text('Dismiss'),
                  ),
                  OutlinedButton(
                    onPressed: () => _apply(ReportStatus.investigating),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminPalette.amber,
                      side: const BorderSide(color: AdminPalette.amber),
                    ),
                    child: const Text('Investigating'),
                  ),
                  FilledButton(
                    onPressed: () => _apply(ReportStatus.resolved),
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminPalette.emerald,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Mark Resolved'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _apply(ReportStatus nextStatus) {
    final note = _noteController.text.trim();
    ref
        .read(reportsProvider.notifier)
        .updateStatus(
          reportId: widget.report.id,
          status: nextStatus,
          resolutionNote: note.isEmpty ? 'Marked ${nextStatus.label}' : note,
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Report ${widget.report.id.toUpperCase()} updated to ${nextStatus.label}.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
