import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/admin/data/admin_repository.dart';

// ── Shared Repository ─────────────────────────────────────────────────────

final _sharedAdminRepository = AdminRepository();

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return _sharedAdminRepository;
});

/// Incremented whenever any mutation affects overview KPIs or recent activity.
final adminDataVersionProvider = StateProvider<int>((ref) => 0);

// ── Admin Auth State ──────────────────────────────────────────────────────

class AdminAuthNotifier extends StateNotifier<AdminSession?> {
  AdminAuthNotifier(this._ref) : super(null) {
    unawaited(restoreSessionIfSignedIn());
  }

  final Ref _ref;

  void _syncAllDataProviders() {
    if (!mounted) return;
    _ref.read(moderationQueueProvider.notifier).refreshFromRepository();
    _ref.read(studentsDirectoryProvider.notifier).refreshFromRepository();
    _ref.read(reportsProvider.notifier).refreshFromRepository();
    _ref.read(meetupSpotsProvider.notifier).refreshFromRepository();
    _ref.read(adminDataVersionProvider.notifier).state++;
  }

  Future<bool> _hasAdminPrivileges(User user) async {
    try {
      final tokenResult = await user.getIdTokenResult();
      if (tokenResult.claims?['admin'] == true) {
        return true;
      }
    } catch (e) {
      debugPrint('Token claim check skipped: $e');
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final role = (userDoc.data()?['role'] as String? ?? '').trim().toLowerCase();
    return role == 'admin';
  }

  Future<AdminSession> _buildFirebaseSession(User user) async {
    Map<String, dynamic>? docData;
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      docData = userDoc.data();
    } catch (_) {}

    final docName = (docData?['displayName'] as String? ?? '').trim();
    final dept = (docData?['department'] as String? ?? '').trim();
    return AdminSession(
      id: user.uid,
      name: docName.isNotEmpty
          ? docName
          : (user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Admin Moderator'),
      email: user.email ?? '',
      role: 'Admin Moderator',
      department: dept.isNotEmpty ? dept : 'BUEST Trust & Safety',
      authenticatedAt: DateTime.now(),
      isDemo: false,
    );
  }

  Future<bool> restoreSessionIfSignedIn() async {
    if (!isFirebaseReady) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      final isAdmin = await _hasAdminPrivileges(user);
      if (!isAdmin) return false;

      final repo = _ref.read(adminRepositoryProvider);
      repo.clearAll();
      await repo.loadLiveFromFirestore();
      if (!mounted) return false;
      state = await _buildFirebaseSession(user);
      _syncAllDataProviders();
      return true;
    } catch (e) {
      debugPrint('Admin session restore failed: $e');
      return false;
    }
  }

  Future<String?> signInWithCredentials({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      return 'Enter a valid admin email address.';
    }
    if (password.trim().length < 6) {
      return 'Password must be at least 6 characters.';
    }

    if (isFirebaseReady) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: password,
        );
        final user = cred.user;
        if (user == null) {
          return 'Authentication succeeded without a Firebase user record.';
        }

        final isAdmin = await _hasAdminPrivileges(user);
        if (!isAdmin) {
          await FirebaseAuth.instance.signOut();
          return 'Access denied. Account must have role "admin" in Firestore users/${user.uid}.';
        }

        final repo = _ref.read(adminRepositoryProvider);
        repo.clearAll();
        await repo.loadLiveFromFirestore();
        state = await _buildFirebaseSession(user);
        _syncAllDataProviders();
        return null;
      } on FirebaseAuthException catch (e) {
        return switch (e.code) {
          'user-not-found' ||
          'wrong-password' ||
          'invalid-credential' => 'Invalid admin email or password.',
          'invalid-email' => 'Enter a valid email address.',
          'user-disabled' => 'This admin account has been disabled.',
          'too-many-requests' =>
            'Too many failed sign-in attempts. Please wait a minute.',
          'network-request-failed' =>
            'Network error connecting to Firebase Auth.',
          _ => e.message ?? 'Firebase Auth sign-in failed (${e.code}).',
        };
      } catch (e) {
        return 'Failed to load admin console data: $e';
      }
    }

    if (kReleaseMode) {
      return 'Firebase Auth is not initialized. Please reload or use Quick Demo Admin Entry.';
    }

    // Offline unit-test fallback when Firebase is not initialized.
    final localPart = trimmedEmail.split('@').first;
    final formattedName = localPart
        .split(RegExp(r'[._-]'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');

    final repo = _ref.read(adminRepositoryProvider);
    repo.loadDemoData();
    state = AdminSession(
      id: 'mod-${trimmedEmail.hashCode.abs()}',
      name: formattedName.isEmpty ? 'BUEST Moderator' : formattedName,
      email: trimmedEmail,
      role: 'Campus Safety Moderator',
      department: 'Student Affairs & IT Cell',
      authenticatedAt: DateTime.now(),
      isDemo: false,
    );
    _syncAllDataProviders();
    return null;
  }

  void signInDemoModerator() {
    _ref.read(adminRepositoryProvider).loadDemoData();
    state = AdminSession(
      id: 'mod-demo-01',
      name: 'Dr. Vikram Rana',
      email: 'moderator@buest.edu.in',
      role: 'Senior Moderator (Demo)',
      department: 'BUEST CampusKart Trust & Safety',
      authenticatedAt: DateTime.now(),
      isDemo: true,
    );
    _syncAllDataProviders();
  }

  Future<void> refreshLive() async {
    final session = state;
    if (session == null) return;
    if (!session.isDemo && isFirebaseReady) {
      await _ref.read(adminRepositoryProvider).loadLiveFromFirestore();
    }
    _syncAllDataProviders();
  }

  Future<void> signOut() async {
    if (isFirebaseReady && FirebaseAuth.instance.currentUser != null) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        debugPrint('Firebase admin signOut warning: $e');
      }
    }
    _ref.read(adminRepositoryProvider).clearAll();
    state = null;
    _syncAllDataProviders();
  }
}

final adminAuthProvider =
    StateNotifierProvider<AdminAuthNotifier, AdminSession?>((ref) {
      return AdminAuthNotifier(ref);
    });

// ── Overview Analytics & Health ───────────────────────────────────────────

final backendHealthProvider = FutureProvider<BackendHealthStatus>((ref) async {
  ref.watch(adminDataVersionProvider);
  final repo = ref.read(adminRepositoryProvider);
  return repo.checkBackendHealth();
});

final adminAnalyticsProvider = FutureProvider<AdminAnalyticsSummary>((
  ref,
) async {
  ref.watch(adminDataVersionProvider);
  final repo = ref.read(adminRepositoryProvider);
  return repo.fetchOverviewAnalytics();
});

final recentActivityProvider = Provider<List<AdminActivityItem>>((ref) {
  ref.watch(adminDataVersionProvider);
  return ref.read(adminRepositoryProvider).recentActivity;
});

// ── Moderation Queue ──────────────────────────────────────────────────────

enum ModerationFilter {
  all,
  actionNeeded,
  highRisk,
  approved,
  changesRequested,
  removed;

  String get label {
    switch (this) {
      case ModerationFilter.all:
        return 'All';
      case ModerationFilter.actionNeeded:
        return 'Needs Action';
      case ModerationFilter.highRisk:
        return 'High Risk';
      case ModerationFilter.approved:
        return 'Approved';
      case ModerationFilter.changesRequested:
        return 'Edit Requested';
      case ModerationFilter.removed:
        return 'Removed';
    }
  }
}

class ModerationQueueNotifier extends StateNotifier<List<ModerationItem>> {
  ModerationQueueNotifier(this._ref)
    : super(_ref.read(adminRepositoryProvider).moderationItems);

  final Ref _ref;

  void refreshFromRepository() {
    state = _ref.read(adminRepositoryProvider).moderationItems;
  }

  void _sync() {
    state = _ref.read(adminRepositoryProvider).moderationItems;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }

  Future<AiRiskAssessment> rescanWithAi(String listingId) async {
    final item = state.firstWhere((e) => e.listing.id == listingId);
    final assessment = await _ref
        .read(adminRepositoryProvider)
        .moderateListingWithAi(item.listing);
    state = _ref.read(adminRepositoryProvider).moderationItems;
    return assessment;
  }

  Future<AuditLogEntry> decide({
    required String listingId,
    required ModerationStatus status,
    required String note,
  }) async {
    final moderatorName =
        _ref.read(adminAuthProvider)?.name ?? 'Campus Moderator';
    final entry = await _ref
        .read(adminRepositoryProvider)
        .submitModerationDecision(
          listingId: listingId,
          targetStatus: status,
          moderatorName: moderatorName,
          note: note,
        );
    _sync();
    return entry;
  }
}

final moderationQueueProvider =
    StateNotifierProvider<ModerationQueueNotifier, List<ModerationItem>>((ref) {
      return ModerationQueueNotifier(ref);
    });

final moderationFilterProvider = StateProvider<ModerationFilter>(
  (ref) => ModerationFilter.all,
);

final moderationSearchProvider = StateProvider<String>((ref) => '');

final filteredModerationProvider = Provider<List<ModerationItem>>((ref) {
  final items = ref.watch(moderationQueueProvider);
  final filter = ref.watch(moderationFilterProvider);
  final query = ref.watch(moderationSearchProvider).trim().toLowerCase();

  return items.where((item) {
    final matchesFilter = switch (filter) {
      ModerationFilter.all => true,
      ModerationFilter.actionNeeded => item.needsAction,
      ModerationFilter.highRisk => item.risk.riskLevel == RiskLevel.high,
      ModerationFilter.approved => item.status == ModerationStatus.approved,
      ModerationFilter.changesRequested =>
        item.status == ModerationStatus.changesRequested,
      ModerationFilter.removed => item.status == ModerationStatus.removed,
    };
    if (!matchesFilter) return false;
    if (query.isEmpty) return true;
    return item.listing.title.toLowerCase().contains(query) ||
        item.listing.sellerName.toLowerCase().contains(query) ||
        item.sellerRollNo.toLowerCase().contains(query) ||
        item.listing.category.toLowerCase().contains(query);
  }).toList();
});

final auditLogProvider = Provider<List<AuditLogEntry>>((ref) {
  ref.watch(adminDataVersionProvider);
  return ref.read(adminRepositoryProvider).auditLogs;
});

final pendingModerationCountProvider = Provider<int>((ref) {
  return ref.watch(moderationQueueProvider).where((m) => m.needsAction).length;
});

// ── Students Directory ────────────────────────────────────────────────────

enum StudentFilter {
  all,
  verified,
  pending,
  suspended;

  String get label {
    switch (this) {
      case StudentFilter.all:
        return 'All Students';
      case StudentFilter.verified:
        return 'Verified';
      case StudentFilter.pending:
        return 'Pending ID';
      case StudentFilter.suspended:
        return 'Suspended';
    }
  }
}

class StudentsNotifier extends StateNotifier<List<StudentAccount>> {
  StudentsNotifier(this._ref)
    : super(_ref.read(adminRepositoryProvider).students);

  final Ref _ref;

  void refreshFromRepository() {
    state = _ref.read(adminRepositoryProvider).students;
  }

  Future<void> toggleVerification(String uid) async {
    await _ref.read(adminRepositoryProvider).toggleStudentVerification(uid);
    state = _ref.read(adminRepositoryProvider).students;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }

  Future<void> toggleSuspension(String uid) async {
    await _ref.read(adminRepositoryProvider).toggleStudentSuspension(uid);
    state = _ref.read(adminRepositoryProvider).students;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }
}

final studentsDirectoryProvider =
    StateNotifierProvider<StudentsNotifier, List<StudentAccount>>((ref) {
      return StudentsNotifier(ref);
    });

final studentFilterProvider = StateProvider<StudentFilter>(
  (ref) => StudentFilter.all,
);
final studentSearchProvider = StateProvider<String>((ref) => '');

final filteredStudentsProvider = Provider<List<StudentAccount>>((ref) {
  final list = ref.watch(studentsDirectoryProvider);
  final filter = ref.watch(studentFilterProvider);
  final query = ref.watch(studentSearchProvider).trim().toLowerCase();

  return list.where((s) {
    final matchesFilter = switch (filter) {
      StudentFilter.all => true,
      StudentFilter.verified => s.isVerified && !s.isSuspended,
      StudentFilter.pending => !s.isVerified && !s.isSuspended,
      StudentFilter.suspended => s.isSuspended,
    };
    if (!matchesFilter) return false;
    if (query.isEmpty) return true;
    return s.user.displayName.toLowerCase().contains(query) ||
        s.rollNumber.toLowerCase().contains(query) ||
        s.department.toLowerCase().contains(query) ||
        s.hostel.toLowerCase().contains(query) ||
        s.user.email.toLowerCase().contains(query);
  }).toList();
});

// ── Reports & Chat Disputes ───────────────────────────────────────────────

enum ReportFilter {
  all,
  open,
  investigating,
  resolved;

  String get label {
    switch (this) {
      case ReportFilter.all:
        return 'All Reports';
      case ReportFilter.open:
        return 'Open';
      case ReportFilter.investigating:
        return 'Investigating';
      case ReportFilter.resolved:
        return 'Resolved / Dismissed';
    }
  }
}

class ReportsNotifier extends StateNotifier<List<CampusReport>> {
  ReportsNotifier(this._ref)
    : super(_ref.read(adminRepositoryProvider).reports);

  final Ref _ref;

  void refreshFromRepository() {
    state = _ref.read(adminRepositoryProvider).reports;
  }

  Future<void> updateStatus({
    required String reportId,
    required ReportStatus status,
    String? resolutionNote,
  }) async {
    await _ref
        .read(adminRepositoryProvider)
        .updateReportStatus(
          reportId: reportId,
          status: status,
          resolutionNote: resolutionNote,
        );
    state = _ref.read(adminRepositoryProvider).reports;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }
}

final reportsProvider =
    StateNotifierProvider<ReportsNotifier, List<CampusReport>>((ref) {
      return ReportsNotifier(ref);
    });

final reportFilterProvider = StateProvider<ReportFilter>(
  (ref) => ReportFilter.all,
);

final filteredReportsProvider = Provider<List<CampusReport>>((ref) {
  final list = ref.watch(reportsProvider);
  final filter = ref.watch(reportFilterProvider);

  return list.where((r) {
    return switch (filter) {
      ReportFilter.all => true,
      ReportFilter.open => r.status == ReportStatus.open,
      ReportFilter.investigating => r.status == ReportStatus.investigating,
      ReportFilter.resolved =>
        r.status == ReportStatus.resolved || r.status == ReportStatus.dismissed,
    };
  }).toList();
});

final pendingReportsCountProvider = Provider<int>((ref) {
  return ref.watch(reportsProvider).where((r) => r.isPending).length;
});

// ── Safe Meetup Spots ─────────────────────────────────────────────────────

class MeetupSpotsNotifier extends StateNotifier<List<MeetupSpot>> {
  MeetupSpotsNotifier(this._ref)
    : super(_ref.read(adminRepositoryProvider).meetupSpots);

  final Ref _ref;

  void refreshFromRepository() {
    state = _ref.read(adminRepositoryProvider).meetupSpots;
  }

  Future<void> syncFromBackend() async {
    final synced = await _ref
        .read(adminRepositoryProvider)
        .syncMeetupSpotsFromBackend();
    state = synced;
  }

  Future<void> toggleSpot(String spotId) async {
    await _ref.read(adminRepositoryProvider).toggleMeetupSpot(spotId);
    state = _ref.read(adminRepositoryProvider).meetupSpots;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }

  Future<void> addSpot({
    required String name,
    required String zone,
    required String timings,
    required String safetyNotes,
    required bool isCctvCovered,
  }) async {
    await _ref
        .read(adminRepositoryProvider)
        .addMeetupSpot(
          name: name,
          zone: zone,
          timings: timings,
          safetyNotes: safetyNotes,
          isCctvCovered: isCctvCovered,
        );
    state = _ref.read(adminRepositoryProvider).meetupSpots;
    _ref.read(adminDataVersionProvider.notifier).state++;
  }
}

final meetupSpotsProvider =
    StateNotifierProvider<MeetupSpotsNotifier, List<MeetupSpot>>((ref) {
      return MeetupSpotsNotifier(ref);
    });
