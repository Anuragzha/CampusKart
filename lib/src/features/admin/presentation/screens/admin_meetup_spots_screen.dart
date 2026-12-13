import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// Verified BUEST Safe Meetup Spots Management (/admin/meetup-spots).
class AdminMeetupSpotsScreen extends ConsumerStatefulWidget {
  const AdminMeetupSpotsScreen({super.key});

  @override
  ConsumerState<AdminMeetupSpotsScreen> createState() =>
      _AdminMeetupSpotsScreenState();
}

class _AdminMeetupSpotsScreenState
    extends ConsumerState<AdminMeetupSpotsScreen> {
  bool _syncing = false;

  Future<void> _syncFromBackend() async {
    setState(() => _syncing = true);
    await ref.read(meetupSpotsProvider.notifier).syncFromBackend();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Synced campus meetup spots from backend / fallback.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spots = ref.watch(meetupSpotsProvider);
    final activeCount = spots.where((s) => s.isActive).length;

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
                  final summary = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Verified BUEST Campus Meetup Zones',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: AdminPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$activeCount of ${spots.length} exchange points active for buyer-seller handoffs.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AdminPalette.textSecondary,
                        ),
                      ),
                    ],
                  );

                  final actions = Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _syncing ? null : _syncFromBackend,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AdminPalette.ink,
                          side: const BorderSide(color: AdminPalette.border),
                          backgroundColor: AdminPalette.surface,
                        ),
                        icon: _syncing
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sync_rounded, size: 17),
                        label: const Text('Sync Backend'),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openAddSpotDialog(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: AdminPalette.accent,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(
                          Icons.add_location_alt_outlined,
                          size: 17,
                        ),
                        label: const Text('Add Meetup Spot'),
                      ),
                    ],
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [summary, const SizedBox(height: 12), actions],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: summary),
                      const SizedBox(width: 16),
                      actions,
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 1040 ? 3 : (width >= 680 ? 2 : 1);
                  const spacing = 14.0;
                  final cardWidth =
                      (width - (spacing * (columns - 1))) / columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: spots.map((spot) {
                      return SizedBox(
                        width: cardWidth,
                        child: _MeetupSpotCard(
                          spot: spot,
                          onToggle: () => ref
                              .read(meetupSpotsProvider.notifier)
                              .toggleSpot(spot.id),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAddSpotDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => const _AddMeetupSpotDialog(),
    );
  }
}

class _MeetupSpotCard extends StatelessWidget {
  const _MeetupSpotCard({required this.spot, required this.onToggle});

  final MeetupSpot spot;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: spot.isActive
              ? AdminPalette.border
              : AdminPalette.amber.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: spot.isActive
                      ? AdminPalette.emeraldBg
                      : AdminPalette.amberBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: spot.isActive
                      ? AdminPalette.emerald
                      : AdminPalette.amber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spot.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AdminPalette.ink,
                      ),
                    ),
                    Text(
                      spot.zone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: spot.isActive,
                activeThumbColor: AdminPalette.emerald,
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              spot.isActive
                  ? AdminStatusPill.success('Active Zone')
                  : AdminStatusPill.warning('Paused'),
              if (spot.isCctvCovered)
                AdminStatusPill.info(
                  'CCTV Covered',
                  icon: Icons.videocam_outlined,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            spot.safetyNotes,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AdminPalette.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AdminPalette.border),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AdminPalette.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  spot.timings,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminPalette.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '${spot.dealsCompleted} deals',
                style: tabularMetricStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AdminPalette.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddMeetupSpotDialog extends ConsumerStatefulWidget {
  const _AddMeetupSpotDialog();

  @override
  ConsumerState<_AddMeetupSpotDialog> createState() =>
      _AddMeetupSpotDialogState();
}

class _AddMeetupSpotDialogState extends ConsumerState<_AddMeetupSpotDialog> {
  final _nameCtrl = TextEditingController();
  final _zoneCtrl = TextEditingController();
  final _timingsCtrl = TextEditingController(text: '09:00 AM - 06:00 PM');
  final _notesCtrl = TextEditingController();
  bool _cctvCovered = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _zoneCtrl.dispose();
    _timingsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AdminPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Verified BUEST Meetup Spot',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(fontSize: 14, color: AdminPalette.ink),
                decoration: const InputDecoration(
                  labelText: 'Spot Name',
                  hintText: 'e.g. Mechanical Workshop Courtyard',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _zoneCtrl,
                style: const TextStyle(fontSize: 14, color: AdminPalette.ink),
                decoration: const InputDecoration(
                  labelText: 'Campus Zone',
                  hintText: 'e.g. Academic Wing • Ground Floor',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _timingsCtrl,
                style: const TextStyle(fontSize: 14, color: AdminPalette.ink),
                decoration: const InputDecoration(
                  labelText: 'Allowed Meetup Timings',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                style: const TextStyle(fontSize: 14, color: AdminPalette.ink),
                decoration: const InputDecoration(
                  labelText: 'Safety Guidelines',
                  hintText: 'Daylight hours only, near guard post.',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'CCTV & Security Guard Coverage',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                value: _cctvCovered,
                onChanged: (v) => setState(() => _cctvCovered = v),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () {
                      if (_nameCtrl.text.trim().isEmpty) return;
                      ref
                          .read(meetupSpotsProvider.notifier)
                          .addSpot(
                            name: _nameCtrl.text,
                            zone: _zoneCtrl.text.trim().isEmpty
                                ? 'BUEST Campus'
                                : _zoneCtrl.text,
                            timings: _timingsCtrl.text,
                            safetyNotes: _notesCtrl.text.trim().isEmpty
                                ? 'Verified daylight exchange point.'
                                : _notesCtrl.text,
                            isCctvCovered: _cctvCovered,
                          );
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminPalette.ink,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save Spot'),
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
