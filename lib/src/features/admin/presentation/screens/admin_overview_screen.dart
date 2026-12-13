import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Admin Overview Dashboard (/admin/overview):
/// KPI cards, Category Distribution, Backend/AI Health check, and Recent Activity feed.
class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analyticsAsync = ref.watch(adminAnalyticsProvider);
    final healthAsync = ref.watch(backendHealthProvider);
    final recentActivity = ref.watch(recentActivityProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // KPI Grid
              analyticsAsync.when(
                data: (summary) => _KpiGrid(summary: summary),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('Unable to load analytics: $err'),
                ),
              ),

              const SizedBox(height: 20),

              // Two-column analytical section on wide viewports
              LayoutBuilder(
                builder: (context, constraints) {
                  final isTwoCol = constraints.maxWidth >= 900;
                  final categoryCard = analyticsAsync.when(
                    data: (summary) => _CategoryDistributionCard(
                      breakdown: summary.categoryBreakdown,
                      fromBackend: summary.fromBackend,
                    ),
                    loading: () => const AdminSectionCard(
                      title: 'Category Distribution',
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const SizedBox.shrink(),
                  );

                  final healthCard = _BackendHealthCard(
                    healthAsync: healthAsync,
                    onRecheck: () =>
                        ref.read(adminDataVersionProvider.notifier).state++,
                  );

                  if (!isTwoCol) {
                    return Column(
                      children: [
                        categoryCard,
                        const SizedBox(height: 16),
                        healthCard,
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: categoryCard),
                      const SizedBox(width: 16),
                      Expanded(flex: 5, child: healthCard),
                    ],
                  );
                },
              ),

              const SizedBox(height: 20),

              // Recent Activity Feed
              AdminSectionCard(
                title: 'Recent Moderation & Campus Activity',
                subtitle:
                    'Live audit stream across listings, student verifications, and reports',
                trailing: TextButton(
                  onPressed: () => context.go('/admin/moderation'),
                  child: const Text('Open Moderation Queue'),
                ),
                padding: EdgeInsets.zero,
                child: recentActivity.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No recent activity recorded.',
                          style: TextStyle(color: AdminPalette.textMuted),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: recentActivity.take(8).length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: AdminPalette.border,
                        ),
                        itemBuilder: (context, index) {
                          final item = recentActivity[index];
                          return _ActivityRow(item: item);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.summary});

  final AdminAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1100
            ? 5
            : (width >= 760 ? 3 : (width >= 480 ? 2 : 1));
        const spacing = 12.0;
        final cardWidth = (width - (spacing * (columns - 1))) / columns;

        final cards = [
          KpiMetricCard(
            label: 'Total Active Listings',
            value: '${summary.totalActiveListings}',
            subtitle: 'Live in BUEST feed',
            icon: Icons.storefront_outlined,
            accentColor: AdminPalette.accent,
            onTap: () => context.go('/admin/moderation'),
          ),
          KpiMetricCard(
            label: 'Flagged Queue',
            value: '${summary.flaggedQueueCount}',
            subtitle: 'Awaiting moderator review',
            icon: Icons.gavel_outlined,
            accentColor: summary.flaggedQueueCount > 0
                ? AdminPalette.amber
                : AdminPalette.emerald,
            onTap: () => context.go('/admin/moderation'),
          ),
          KpiMetricCard(
            label: 'Pending Reports',
            value: '${summary.pendingReportsCount}',
            subtitle: 'Open buyer-seller flags',
            icon: Icons.flag_outlined,
            accentColor: summary.pendingReportsCount > 0
                ? AdminPalette.crimson
                : AdminPalette.emerald,
            onTap: () => context.go('/admin/chats-reports'),
          ),
          KpiMetricCard(
            label: 'Completed Deals (INR)',
            value: formatInr(summary.completedVolumeInr),
            subtitle: '${summary.completedDealsCount} verified campus deals',
            icon: Icons.currency_rupee_rounded,
            accentColor: AdminPalette.emerald,
            onTap: () => context.go('/admin/meetup-spots'),
          ),
          KpiMetricCard(
            label: 'Verified Students',
            value:
                '${summary.verifiedStudentsCount}/${summary.totalStudentsCount}',
            subtitle: 'BUEST roll IDs approved',
            icon: Icons.verified_outlined,
            accentColor: AdminPalette.accentDark,
            onTap: () => context.go('/admin/users'),
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }
}

class _CategoryDistributionCard extends StatelessWidget {
  const _CategoryDistributionCard({
    required this.breakdown,
    required this.fromBackend,
  });

  final Map<String, int> breakdown;
  final bool fromBackend;

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold<int>(0, (sum, v) => sum + v);
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    const barColors = [
      AdminPalette.accent,
      AdminPalette.emerald,
      AdminPalette.amber,
      Color(0xFF0284C7),
      Color(0xFF475569),
      Color(0xFF0F766E),
    ];

    return AdminSectionCard(
      title: 'Category Distribution',
      subtitle: 'Active campus inventory across BUEST student categories',
      trailing: AdminStatusPill.neutral(
        fromBackend ? 'Live Cloud Data' : 'Demo Snapshot',
      ),
      child: entries.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No live listings recorded yet. Category distribution updates automatically when students post items.',
                style: TextStyle(fontSize: 13, color: AdminPalette.textMuted),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  _CategoryBarRow(
                    category: entries[i].key,
                    count: entries[i].value,
                    total: total == 0 ? 1 : total,
                    color: barColors[i % barColors.length],
                  ),
                  if (i != entries.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _CategoryBarRow extends StatelessWidget {
  const _CategoryBarRow({
    required this.category,
    required this.count,
    required this.total,
    required this.color,
  });

  final String category;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = (count / total).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AdminPalette.ink,
                ),
              ),
            ),
            Text(
              '$count items ($percent%)',
              style: tabularMetricStyle.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AdminPalette.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: AdminPalette.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _BackendHealthCard extends StatelessWidget {
  const _BackendHealthCard({
    required this.healthAsync,
    required this.onRecheck,
  });

  final AsyncValue<BackendHealthStatus> healthAsync;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
    return AdminSectionCard(
      title: 'Backend & AI Microservice Health',
      subtitle: 'Pings FastAPI /health and /api/v1/admin/analytics',
      trailing: OutlinedButton.icon(
        onPressed: onRecheck,
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminPalette.ink,
          side: const BorderSide(color: AdminPalette.border),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: const Icon(Icons.network_check_rounded, size: 16),
        label: const Text('Ping', style: TextStyle(fontSize: 12.5)),
      ),
      child: healthAsync.when(
        data: (health) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AdminStatusPill(
                    label: health.isOnline ? 'Healthy' : 'Fallback Active',
                    foreground: health.isOnline
                        ? AdminPalette.emerald
                        : AdminPalette.amber,
                    background: health.isOnline
                        ? AdminPalette.emeraldBg
                        : AdminPalette.amberBg,
                    showDot: true,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Latency: ${health.latencyMs} ms',
                    style: tabularMetricStyle.copyWith(
                      fontSize: 12.5,
                      color: AdminPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _HealthDetailRow(label: 'Service', value: health.serviceName),
              _HealthDetailRow(label: 'AI Model', value: health.modelName),
              _HealthDetailRow(
                label: 'Groq API Key',
                value: health.groqConfigured
                    ? 'Configured'
                    : 'Not configured (rule fallback)',
              ),
              _HealthDetailRow(
                label: 'Admin Analytics API',
                value: health.analyticsReachable
                    ? 'Connected (200 OK)'
                    : 'Local resilient snapshot',
              ),
              _HealthDetailRow(
                label: 'Last Checked',
                value: formatRelativeTime(health.checkedAt),
              ),
              if (health.errorMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminPalette.amberBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AdminPalette.amber.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    health.errorMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.amber,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Text('Health check failed: $err'),
      ),
    );
  }
}

class _HealthDetailRow extends StatelessWidget {
  const _HealthDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 140,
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
              style: const TextStyle(
                fontSize: 12.5,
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

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item});

  final AdminActivityItem item;

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg) = switch (item.category) {
      ActivityCategory.moderation => (
        Icons.gavel_rounded,
        AdminPalette.amber,
        AdminPalette.amberBg,
      ),
      ActivityCategory.user => (
        Icons.badge_outlined,
        AdminPalette.accentDark,
        AdminPalette.accentSurface,
      ),
      ActivityCategory.report => (
        Icons.flag_outlined,
        AdminPalette.crimson,
        AdminPalette.crimsonBg,
      ),
      ActivityCategory.deal => (
        Icons.currency_rupee_rounded,
        AdminPalette.emerald,
        AdminPalette.emeraldBg,
      ),
      ActivityCategory.system => (
        Icons.location_on_outlined,
        AdminPalette.textSecondary,
        AdminPalette.surfaceSubtle,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatRelativeTime(item.timestamp),
            style: tabularMetricStyle.copyWith(
              fontSize: 12,
              color: AdminPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
