import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Moderation Queue screen (/admin/moderation) with AI risk badges,
/// FastAPI re-scan, preview dialog, Approve / Request Edit / Remove actions, and audit log.
class AdminModerationScreen extends ConsumerStatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  ConsumerState<AdminModerationScreen> createState() =>
      _AdminModerationScreenState();
}

class _AdminModerationScreenState extends ConsumerState<AdminModerationScreen> {
  bool _showAuditLog = false;

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(filteredModerationProvider);
    final selectedFilter = ref.watch(moderationFilterProvider);
    final searchQuery = ref.watch(moderationSearchProvider);
    final auditLogs = ref.watch(auditLogProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Toolbar: Search + View Switcher
              LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 700;
                  final searchWidget = AdminSearchField(
                    hintText:
                        'Search by item title, seller name, roll no (e.g. 23UCS102), or category...',
                    value: searchQuery,
                    onChanged: (val) =>
                        ref.read(moderationSearchProvider.notifier).state = val,
                  );
                  final toggleButton = SegmentedButton<bool>(
                    segments: [
                      const ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.list_alt_rounded, size: 17),
                        label: Text('Queue'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: const Icon(Icons.history_rounded, size: 17),
                        label: Text('Audit Log (${auditLogs.length})'),
                      ),
                    ],
                    selected: {_showAuditLog},
                    onSelectionChanged: (sel) {
                      setState(() => _showAuditLog = sel.first);
                    },
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchWidget,
                        const SizedBox(height: 10),
                        toggleButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: searchWidget),
                      const SizedBox(width: 14),
                      toggleButton,
                    ],
                  );
                },
              ),

              const SizedBox(height: 14),

              if (!_showAuditLog) ...[
                // Filter chips
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ModerationFilter.values.map((filter) {
                    final selected = filter == selectedFilter;
                    return ChoiceChip(
                      label: Text(filter.label),
                      selected: selected,
                      onSelected: (_) =>
                          ref.read(moderationFilterProvider.notifier).state =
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
                ),

                const SizedBox(height: 16),

                if (items.isEmpty)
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
                          Icons.check_circle_outline_rounded,
                          size: 36,
                          color: AdminPalette.emerald,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No listings match this filter',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'All flagged items for the selected filter have been processed.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AdminPalette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _ModerationQueueCard(
                        item: item,
                        onInspect: () => _openInspectDialog(context, item),
                        onQuickApprove: () => _submitDecision(
                          context,
                          item,
                          ModerationStatus.approved,
                          'Approved after moderator check.',
                        ),
                      );
                    },
                  ),
              ] else ...[
                AdminSectionCard(
                  title: 'Moderation Audit Log',
                  subtitle:
                      'Chronological record of listing approvals, edit requests, and removals',
                  padding: EdgeInsets.zero,
                  child: auditLogs.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No moderation actions recorded yet.'),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: auditLogs.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: AdminPalette.border,
                          ),
                          itemBuilder: (context, index) {
                            final entry = auditLogs[index];
                            return _AuditLogRow(entry: entry);
                          },
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitDecision(
    BuildContext context,
    ModerationItem item,
    ModerationStatus status,
    String note,
  ) async {
    await ref
        .read(moderationQueueProvider.notifier)
        .decide(listingId: item.listing.id, status: status, note: note);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.listing.title} marked as ${status.label}.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openInspectDialog(
    BuildContext context,
    ModerationItem item,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _ModerationReviewDialog(initialItem: item),
    );
  }
}

class _ModerationQueueCard extends StatelessWidget {
  const _ModerationQueueCard({
    required this.item,
    required this.onInspect,
    required this.onQuickApprove,
  });

  final ModerationItem item;
  final VoidCallback onInspect;
  final VoidCallback onQuickApprove;

  @override
  Widget build(BuildContext context) {
    final listing = item.listing;
    final riskPill = switch (item.risk.riskLevel) {
      RiskLevel.high => AdminStatusPill.danger(
        item.risk.riskLevel.label,
        icon: Icons.warning_amber_rounded,
      ),
      RiskLevel.medium => AdminStatusPill.warning(
        item.risk.riskLevel.label,
        icon: Icons.shield_outlined,
      ),
      RiskLevel.low => AdminStatusPill.success(
        item.risk.riskLevel.label,
        icon: Icons.verified_outlined,
      ),
    };

    final statusPill = switch (item.status) {
      ModerationStatus.approved => AdminStatusPill.success(item.status.label),
      ModerationStatus.flagged => AdminStatusPill.danger(item.status.label),
      ModerationStatus.pending => AdminStatusPill.info(item.status.label),
      ModerationStatus.changesRequested => AdminStatusPill.warning(
        item.status.label,
      ),
      ModerationStatus.removed => AdminStatusPill.neutral(item.status.label),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.risk.riskLevel == RiskLevel.high && item.needsAction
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
              statusPill,
              riskPill,
              AdminStatusPill.neutral(listing.category),
              Text(
                'Submitted ${formatRelativeTime(item.submittedAt)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AdminPalette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 680;
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Seller: ${listing.sellerName} (${item.sellerRollNo}) • Meetup: ${listing.location}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AdminPalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    listing.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AdminPalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (item.flagReason.isNotEmpty)
                        AdminStatusPill.neutral(
                          item.flagReason,
                          icon: Icons.info_outline_rounded,
                        ),
                      for (final flag in item.risk.flags)
                        AdminStatusPill.warning(flag),
                    ],
                  ),
                ],
              );

              final actions = Column(
                crossAxisAlignment: isCompact
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  Text(
                    formatInr(listing.price),
                    style: tabularMetricStyle.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    listing.condition.label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (item.needsAction && item.risk.isSafe)
                        OutlinedButton(
                          onPressed: onQuickApprove,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AdminPalette.emerald,
                            side: BorderSide(
                              color: AdminPalette.emerald.withValues(
                                alpha: 0.4,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Quick Approve',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      FilledButton.icon(
                        onPressed: onInspect,
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminPalette.ink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.rate_review_outlined, size: 16),
                        label: const Text(
                          'Inspect & Decide',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ],
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [details, const SizedBox(height: 14), actions],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 20),
                  actions,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ModerationReviewDialog extends ConsumerStatefulWidget {
  const _ModerationReviewDialog({required this.initialItem});

  final ModerationItem initialItem;

  @override
  ConsumerState<_ModerationReviewDialog> createState() =>
      _ModerationReviewDialogState();
}

class _ModerationReviewDialogState
    extends ConsumerState<_ModerationReviewDialog> {
  late final TextEditingController _noteController;
  bool _isScanning = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.initialItem.moderatorNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(moderationQueueProvider);
    final item = queue.firstWhere(
      (e) => e.listing.id == widget.initialItem.listing.id,
      orElse: () => widget.initialItem,
    );
    final listing = item.listing;

    return Dialog(
      backgroundColor: AdminPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${listing.sellerName} (${item.sellerRollNo}) • ${formatInr(listing.price)} • ${listing.category}',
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
            ),
            const Divider(height: 1, color: AdminPalette.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // AI Moderation Analysis Box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AdminPalette.canvas,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AdminPalette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.psychology_outlined,
                                size: 18,
                                color: AdminPalette.accentDark,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'AI Risk Assessment (/api/v1/ai/moderate-listing)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _isScanning
                                    ? null
                                    : () async {
                                        setState(() => _isScanning = true);
                                        await ref
                                            .read(
                                              moderationQueueProvider.notifier,
                                            )
                                            .rescanWithAi(listing.id);
                                        if (mounted) {
                                          setState(() => _isScanning = false);
                                        }
                                      },
                                icon: _isScanning
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_rounded,
                                        size: 16,
                                      ),
                                label: const Text('Re-run AI Scan'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              switch (item.risk.riskLevel) {
                                RiskLevel.high => AdminStatusPill.danger(
                                  item.risk.riskLevel.label,
                                ),
                                RiskLevel.medium => AdminStatusPill.warning(
                                  item.risk.riskLevel.label,
                                ),
                                RiskLevel.low => AdminStatusPill.success(
                                  item.risk.riskLevel.label,
                                ),
                              },
                              AdminStatusPill.neutral(
                                item.risk.fromBackend
                                    ? 'Source: FastAPI AI'
                                    : 'Source: Local Fallback',
                              ),
                              for (final flag in item.risk.flags)
                                AdminStatusPill.warning(flag),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Original Description',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AdminPalette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AdminPalette.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AdminPalette.border),
                            ),
                            child: Text(
                              listing.description,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: AdminPalette.ink,
                              ),
                            ),
                          ),
                          if (item.risk.sanitizedDescription !=
                              listing.description) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'AI-Sanitized Description (auto-applied on Approve)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AdminPalette.emerald,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AdminPalette.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AdminPalette.emerald.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Text(
                                item.risk.sanitizedDescription,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: AdminPalette.ink,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Specs & Metadata
                    if (listing.specs.isNotEmpty) ...[
                      const Text(
                        'Item Specifications',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: listing.specs.entries
                            .map(
                              (e) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AdminPalette.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${e.key}: ${e.value}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    const Text(
                      'Moderator Note (logged to Audit Trail)',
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
                            'e.g. Sanitized phone number / Violates hostel wattage rules',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          color: AdminPalette.textMuted,
                        ),
                        filled: true,
                        fillColor: AdminPalette.canvas,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AdminPalette.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AdminPalette.border,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AdminPalette.border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => _decide(item, ModerationStatus.removed),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminPalette.crimson,
                      side: const BorderSide(color: AdminPalette.crimson),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Remove Listing'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () =>
                              _decide(item, ModerationStatus.changesRequested),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminPalette.amber,
                      side: const BorderSide(color: AdminPalette.amber),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Request Edit'),
                  ),
                  FilledButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => _decide(item, ModerationStatus.approved),
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminPalette.emerald,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Approve'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _decide(ModerationItem item, ModerationStatus status) async {
    setState(() => _isSubmitting = true);
    await ref
        .read(moderationQueueProvider.notifier)
        .decide(
          listingId: item.listing.id,
          status: status,
          note: _noteController.text.trim(),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.listing.title}: ${status.label}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _AuditLogRow extends StatelessWidget {
  const _AuditLogRow({required this.entry});

  final AuditLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final pill = switch (entry.action) {
      'approved' => AdminStatusPill.success('Approved'),
      'edit_requested' => AdminStatusPill.warning('Edit Requested'),
      'removed' => AdminStatusPill.danger('Removed'),
      _ => AdminStatusPill.neutral(entry.action),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          pill,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.listingTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${entry.moderatorName} • ${entry.note}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AdminPalette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRelativeTime(entry.timestamp),
                style: tabularMetricStyle.copyWith(
                  fontSize: 12,
                  color: AdminPalette.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.syncedToBackend ? 'API Logged' : 'Local Audit',
                style: const TextStyle(
                  fontSize: 11,
                  color: AdminPalette.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
