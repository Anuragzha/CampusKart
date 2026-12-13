import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/admin/data/admin_models.dart';
import 'package:campus_kart/src/features/listings/data/ai_service.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/profile/data/user_model.dart';

/// Repository powering the CampusKart Admin Console.
/// Integrates with FastAPI AI & Admin endpoints with resilient local fallbacks.
class AdminRepository {
  AdminRepository({http.Client? httpClient, String? adminApiKey})
    : _httpClient = httpClient ?? http.Client(),
      _adminApiKey =
          adminApiKey ??
          const String.fromEnvironment('CAMPUSKART_ADMIN_KEY');

  final http.Client _httpClient;
  final String _adminApiKey;

  final List<ModerationItem> _moderationQueue = [];
  final List<AuditLogEntry> _auditLogs = [];
  final List<StudentAccount> _students = [];
  final List<CampusReport> _reports = [];
  final List<MeetupSpot> _meetupSpots = [];
  final List<AdminActivityItem> _recentActivity = [];
  final Map<String, int> _categoryBreakdown = {};

  bool _isDemoMode = false;
  bool get isDemoMode => _isDemoMode;

  int _baseActiveListingsCount = 0;
  int _completedDealsCount = 0;
  double _completedVolumeInr = 0.0;

  Map<String, String> get _adminHeaders => {
    'Content-Type': 'application/json',
    if (_adminApiKey.trim().isNotEmpty) 'X-Admin-Key': _adminApiKey.trim(),
  };

  /// Clears all loaded moderation, student, report, and meetup spot data.
  void clearAll() {
    _isDemoMode = false;
    _moderationQueue.clear();
    _auditLogs.clear();
    _students.clear();
    _reports.clear();
    _meetupSpots.clear();
    _recentActivity.clear();
    _categoryBreakdown.clear();
    _baseActiveListingsCount = 0;
    _completedDealsCount = 0;
    _completedVolumeInr = 0.0;
  }

  /// Populates realistic BUEST showcase data ONLY for Quick Demo Admin Entry.
  void loadDemoData() {
    clearAll();
    _isDemoMode = true;
    _baseActiveListingsCount = 46;
    _completedDealsCount = 128;
    _completedVolumeInr = 284650.0;
    _categoryBreakdown.addAll(const {
      'Books': 16,
      'Electronics': 14,
      'Lab Gear': 8,
      'Cycles & Transport': 5,
      'Hostel Essentials': 6,
      'Furniture': 3,
    });
    _seedInitialData();
  }

  // ── Seed realistic BUEST campus data (INR, zero emojis) ──────────────────

  void _seedInitialData() {
    final now = DateTime.now();

    _moderationQueue.addAll([
      ModerationItem(
        listing: ListingModel(
          id: 'mod-101',
          sellerId: 'stu-23ucs102',
          title: 'Casio fx-991EX Classwiz Scientific Calculator',
          description:
              'Used for 2 semesters in BTech CSE. All solar and matrix functions work properly. Call me at 9876543210 near Hostel B gate.',
          price: 850.0,
          condition: ListingCondition.likeNew,
          category: 'Electronics',
          photoUrls: const [],
          status: ListingStatus.active,
          location: 'Block B Hostel Gate',
          createdAt: now.subtract(const Duration(minutes: 28)),
          isNegotiable: true,
          sellerName: 'Aarav Sharma',
          sellerHandle: '@aarav_23ucs',
          specs: const {
            'Brand': 'Casio',
            'Model': 'fx-991EX',
            'Usage': '2 Semesters',
          },
        ),
        sellerRollNo: '23UCS102',
        status: ModerationStatus.flagged,
        flagReason: 'Embedded phone number detected in description',
        risk: AiRiskAssessment(
          isSafe: false,
          riskLevel: RiskLevel.medium,
          flags: const ['phone_number_detected', 'off_platform_contact'],
          sanitizedDescription:
              'Used for 2 semesters in BTech CSE. All solar and matrix functions work properly. Contact via in-app chat near Hostel B gate.',
          checkedAt: now.subtract(const Duration(minutes: 25)),
          fromBackend: false,
        ),
        submittedAt: now.subtract(const Duration(minutes: 28)),
      ),
      ModerationItem(
        listing: ListingModel(
          id: 'mod-102',
          sellerId: 'stu-22ume041',
          title: 'Electric Induction Cooktop & Kettle Combo (Hostel Room)',
          description:
              'High wattage induction stove with free extension cord. Selling urgently before moving out, DM on WhatsApp 9812300112 for quick deal.',
          price: 1650.0,
          condition: ListingCondition.good,
          category: 'Hostel Essentials',
          photoUrls: const [],
          status: ListingStatus.active,
          location: 'Block A Hostel Gate',
          createdAt: now.subtract(const Duration(hours: 1, minutes: 10)),
          isNegotiable: false,
          sellerName: 'Rohan Thakur',
          sellerHandle: '@rohan_me',
          specs: const {
            'Power': '2000W',
            'Safety Notice': 'Check hostel appliance rules',
          },
        ),
        sellerRollNo: '22UME041',
        status: ModerationStatus.flagged,
        flagReason: 'High-wattage hostel appliance policy & WhatsApp number',
        risk: AiRiskAssessment(
          isSafe: false,
          riskLevel: RiskLevel.high,
          flags: const [
            'prohibited_hostel_appliance_review',
            'phone_number_detected',
            'external_messaging_redirect',
          ],
          sanitizedDescription:
              'High wattage induction stove with free extension cord. Selling urgently before moving out, message via CampusKart chat for quick deal.',
          checkedAt: now.subtract(const Duration(hours: 1)),
          fromBackend: false,
        ),
        submittedAt: now.subtract(const Duration(hours: 1, minutes: 10)),
      ),
      ModerationItem(
        listing: ListingModel(
          id: 'mod-103',
          sellerId: 'stu-24ucs019',
          title: 'Data Structures & Algorithms in C++ (Narasimha Karumanchi)',
          description:
              'Clean paperback edition with zero torn pages. Helpful for 3rd semester CSE placements and lab exams.',
          price: 380.0,
          condition: ListingCondition.likeNew,
          category: 'Books',
          photoUrls: const [],
          status: ListingStatus.active,
          location: 'Central Library',
          createdAt: now.subtract(const Duration(hours: 2)),
          isNegotiable: true,
          sellerName: 'Priya Verma',
          sellerHandle: '@priya_cse',
          specs: const {'Subject': 'DSA / C++', 'Edition': '5th Edition'},
        ),
        sellerRollNo: '24UCS019',
        status: ModerationStatus.pending,
        flagReason: 'New submission awaiting first-time seller check',
        risk: AiRiskAssessment(
          isSafe: true,
          riskLevel: RiskLevel.low,
          flags: const [],
          sanitizedDescription:
              'Clean paperback edition with zero torn pages. Helpful for 3rd semester CSE placements and lab exams.',
          checkedAt: now.subtract(const Duration(hours: 2)),
          fromBackend: false,
        ),
        submittedAt: now.subtract(const Duration(hours: 2)),
      ),
      ModerationItem(
        listing: ListingModel(
          id: 'mod-104',
          sellerId: 'stu-21uec088',
          title: 'Hero Sprint 26T Geared Campus Cycle + U-Lock',
          description:
              'Shimano 21-speed gears recently serviced at Baddi market. Includes steel U-lock and front mudguard.',
          price: 5200.0,
          condition: ListingCondition.good,
          category: 'Cycles & Transport',
          photoUrls: const [],
          status: ListingStatus.active,
          location: 'Admin Block Courtyard',
          createdAt: now.subtract(const Duration(hours: 4)),
          isNegotiable: true,
          sellerName: 'Kabir Mehta',
          sellerHandle: '@kabir_ece',
          specs: const {
            'Frame': '18 inch Steel',
            'Gears': '21-Speed Shimano',
            'Accessories': 'U-Lock Included',
          },
        ),
        sellerRollNo: '21UEC088',
        status: ModerationStatus.pending,
        flagReason: 'High-value listing (> INR 5,000) verification',
        risk: AiRiskAssessment(
          isSafe: true,
          riskLevel: RiskLevel.low,
          flags: const ['high_value_item'],
          sanitizedDescription:
              'Shimano 21-speed gears recently serviced at Baddi market. Includes steel U-lock and front mudguard.',
          checkedAt: now.subtract(const Duration(hours: 4)),
          fromBackend: false,
        ),
        submittedAt: now.subtract(const Duration(hours: 4)),
      ),
      ModerationItem(
        listing: ListingModel(
          id: 'mod-105',
          sellerId: 'stu-23upharm14',
          title: 'White Cotton Lab Coat (Size M) + Safety Goggles',
          description:
              'Freshly washed BUEST Pharmacy lab apron with front pocket and clear protective goggles.',
          price: 290.0,
          condition: ListingCondition.likeNew,
          category: 'Lab Gear',
          photoUrls: const [],
          status: ListingStatus.active,
          location: 'Cafeteria Block',
          createdAt: now.subtract(const Duration(days: 1)),
          isNegotiable: false,
          sellerName: 'Neha Chauhan',
          sellerHandle: '@neha_pharm',
          specs: const {'Size': 'Medium', 'Fabric': '100% Cotton'},
        ),
        sellerRollNo: '23UPHARM14',
        status: ModerationStatus.approved,
        flagReason: 'Verified compliant listing',
        risk: AiRiskAssessment(
          isSafe: true,
          riskLevel: RiskLevel.low,
          flags: const [],
          sanitizedDescription:
              'Freshly washed BUEST Pharmacy lab apron with front pocket and clear protective goggles.',
          checkedAt: now.subtract(const Duration(hours: 20)),
          fromBackend: false,
        ),
        submittedAt: now.subtract(const Duration(days: 1)),
        moderatorNote: 'Approved for marketplace feed.',
      ),
    ]);

    _auditLogs.addAll([
      AuditLogEntry(
        id: 'aud-1',
        listingId: 'mod-105',
        listingTitle: 'White Cotton Lab Coat (Size M) + Safety Goggles',
        action: 'approved',
        moderatorName: 'Dr. Vikram Rana',
        note: 'Clean description, campus-safe item, fair student pricing.',
        timestamp: now.subtract(const Duration(hours: 20)),
      ),
      AuditLogEntry(
        id: 'aud-2',
        listingId: 'mod-099',
        listingTitle: 'PDF Test Bank & Solved End-Sem Papers Bundle',
        action: 'removed',
        moderatorName: 'Ananya Kaushal',
        note: 'Academic integrity policy violation (paid exam material).',
        timestamp: now.subtract(const Duration(days: 1, hours: 3)),
      ),
    ]);

    _students.addAll([
      StudentAccount(
        user: UserModel(
          uid: 'stu-23ucs102',
          displayName: 'Aarav Sharma',
          email: 'aarav.23ucs102@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Block B Hostel',
          listingsCount: 4,
          joinedAt: now.subtract(const Duration(days: 140)),
        ),
        rollNumber: '23UCS102',
        department: 'B.Tech CSE',
        hostel: 'Boys Hostel B',
        semester: '5th Sem',
        isVerified: true,
        isSuspended: false,
        completedDeals: 7,
        totalVolumeInr: 14800,
        openReportsCount: 0,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-24ucs019',
          displayName: 'Priya Verma',
          email: 'priya.24ucs019@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Girls Hostel 1',
          listingsCount: 2,
          joinedAt: now.subtract(const Duration(days: 22)),
        ),
        rollNumber: '24UCS019',
        department: 'B.Tech CSE',
        hostel: 'Girls Hostel 1',
        semester: '3rd Sem',
        isVerified: false,
        isSuspended: false,
        completedDeals: 1,
        totalVolumeInr: 450,
        openReportsCount: 0,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-22ume041',
          displayName: 'Rohan Thakur',
          email: 'rohan.22ume041@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Block A Hostel',
          listingsCount: 5,
          joinedAt: now.subtract(const Duration(days: 240)),
        ),
        rollNumber: '22UME041',
        department: 'B.Tech Mechanical',
        hostel: 'Boys Hostel A',
        semester: '7th Sem',
        isVerified: true,
        isSuspended: false,
        completedDeals: 9,
        totalVolumeInr: 22300,
        openReportsCount: 1,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-21uec088',
          displayName: 'Kabir Mehta',
          email: 'kabir.21uec088@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Day Scholar (Pinjore)',
          listingsCount: 3,
          joinedAt: now.subtract(const Duration(days: 310)),
        ),
        rollNumber: '21UEC088',
        department: 'B.Tech ECE',
        hostel: 'Day Scholar',
        semester: '8th Sem',
        isVerified: true,
        isSuspended: false,
        completedDeals: 11,
        totalVolumeInr: 31400,
        openReportsCount: 0,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-23upharm14',
          displayName: 'Neha Chauhan',
          email: 'neha.23upharm14@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Girls Hostel 2',
          listingsCount: 3,
          joinedAt: now.subtract(const Duration(days: 95)),
        ),
        rollNumber: '23UPHARM14',
        department: 'B.Pharmacy',
        hostel: 'Girls Hostel 2',
        semester: '5th Sem',
        isVerified: true,
        isSuspended: false,
        completedDeals: 5,
        totalVolumeInr: 3950,
        openReportsCount: 0,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-24mba007',
          displayName: 'Devansh Kapoor',
          email: 'devansh.24mba007@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Block A Hostel',
          listingsCount: 1,
          joinedAt: now.subtract(const Duration(days: 12)),
        ),
        rollNumber: '24MBA007',
        department: 'MBA',
        hostel: 'Boys Hostel A',
        semester: '1st Sem',
        isVerified: false,
        isSuspended: false,
        completedDeals: 0,
        totalVolumeInr: 0,
        openReportsCount: 1,
      ),
      StudentAccount(
        user: UserModel(
          uid: 'stu-22ucs199',
          displayName: 'Siddharth Negi',
          email: 'siddharth.22ucs199@baddiuniv.ac.in',
          photoUrl: '',
          campusLocation: 'Block B Hostel',
          listingsCount: 6,
          joinedAt: now.subtract(const Duration(days: 190)),
        ),
        rollNumber: '22UCS199',
        department: 'B.Tech CSE',
        hostel: 'Boys Hostel B',
        semester: '6th Sem',
        isVerified: true,
        isSuspended: true,
        completedDeals: 4,
        totalVolumeInr: 7200,
        openReportsCount: 2,
      ),
    ]);

    _reports.addAll([
      CampusReport(
        id: 'rep-401',
        category: 'Contact Leak',
        severity: ReportSeverity.high,
        status: ReportStatus.open,
        reporterName: 'Priya Verma',
        reporterRollNo: '24UCS019',
        reportedUserName: 'Siddharth Negi',
        reportedUserRollNo: '22UCS199',
        listingId: 'mod-210',
        listingTitle: 'Lenovo IdeaPad Gaming 3 Charger 135W',
        chatThreadId: 'chat-77',
        description:
            'Seller insisted on taking payment over external UPI link and sharing personal WhatsApp number before meetup.',
        evidenceSnippet:
            'Seller: "Pay 500 token on UPI first to hold it, ping me on 98110xxxxx"',
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      CampusReport(
        id: 'rep-402',
        category: 'No-Show Dispute',
        severity: ReportSeverity.medium,
        status: ReportStatus.investigating,
        reporterName: 'Kabir Mehta',
        reporterRollNo: '21UEC088',
        reportedUserName: 'Devansh Kapoor',
        reportedUserRollNo: '24MBA007',
        listingId: 'mod-104',
        listingTitle: 'Hero Sprint 26T Geared Campus Cycle + U-Lock',
        chatThreadId: 'chat-84',
        description:
            'Buyer confirmed Central Library meetup at 4:00 PM twice and did not arrive or respond for 40 minutes.',
        evidenceSnippet:
            'Buyer: "Coming in 10 mins at Library Porch" (last seen 4:05 PM)',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      CampusReport(
        id: 'rep-403',
        category: 'Spam / Duplicate',
        severity: ReportSeverity.low,
        status: ReportStatus.open,
        reporterName: 'Neha Chauhan',
        reporterRollNo: '23UPHARM14',
        reportedUserName: 'Rohan Thakur',
        reportedUserRollNo: '22UME041',
        listingId: 'mod-102',
        listingTitle: 'Electric Induction Cooktop & Kettle Combo',
        chatThreadId: 'chat-91',
        description:
            'Listing posted three times across Electronics and Hostel Essentials categories.',
        evidenceSnippet: 'Duplicate listing IDs flagged: mod-102, mod-102b',
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      CampusReport(
        id: 'rep-404',
        category: 'Condition Mismatch',
        severity: ReportSeverity.medium,
        status: ReportStatus.resolved,
        reporterName: 'Aarav Sharma',
        reporterRollNo: '23UCS102',
        reportedUserName: 'Rohan Thakur',
        reportedUserRollNo: '22UME041',
        listingId: 'mod-088',
        listingTitle: 'Mini Drafter & Engineering Drawing Sheet Holder',
        chatThreadId: 'chat-52',
        description:
            'Drafter scale screw was loose on inspection at Cafeteria Block; seller agreed to INR 120 price reduction.',
        evidenceSnippet: 'Mutually settled at Cafeteria Block for INR 330.',
        createdAt: now.subtract(const Duration(days: 2)),
        resolutionNote: 'Resolved amicably on campus; INR 330 final deal.',
      ),
    ]);

    _meetupSpots.addAll([
      const MeetupSpot(
        id: 'spot-library',
        name: 'Central Library Porch',
        zone: 'Academic Core • Ground Floor',
        timings: '08:30 AM - 07:30 PM',
        safetyNotes:
            'Primary book & calculator exchange point. Security desk and CCTV directly cover entrance steps.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 48,
      ),
      const MeetupSpot(
        id: 'spot-cafeteria',
        name: 'Cafeteria Block Courtyard',
        zone: 'Student Plaza • Near Nescafe Kiosk',
        timings: '09:00 AM - 06:30 PM',
        safetyNotes:
            'High footfall daytime zone ideal for laptop, tablet, and electronics power-on testing.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 36,
      ),
      const MeetupSpot(
        id: 'spot-hostel-a',
        name: 'Block A Hostel Gate',
        zone: 'Boys Hostel Zone • Guard Post',
        timings: '07:00 AM - 09:00 PM',
        safetyNotes:
            'Recommended for hostel furniture, kettles, and evening pickups within guard post visibility.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 19,
      ),
      const MeetupSpot(
        id: 'spot-hostel-b',
        name: 'Block B Hostel Gate',
        zone: 'Tech Hostel Zone • Warden Desk',
        timings: '07:00 AM - 09:00 PM',
        safetyNotes:
            'Verified exchange point for Block B residents. Do not invite buyers inside hostel rooms.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 15,
      ),
      const MeetupSpot(
        id: 'spot-admin',
        name: 'Admin Block Courtyard',
        zone: 'Main Campus Entrance • Fountain Area',
        timings: '09:00 AM - 05:30 PM',
        safetyNotes:
            'Best for bicycles and bulky gear inspections with open daylight space and main gate security.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 10,
      ),
      const MeetupSpot(
        id: 'spot-cse',
        name: 'CSE Block Atrium',
        zone: 'Engineering Wing • Ground Lobby',
        timings: '09:00 AM - 05:00 PM',
        safetyNotes:
            'Quiet indoor lobby with power outlets for testing laptops, monitors, and lab kits.',
        isActive: true,
        isCctvCovered: true,
        dealsCompleted: 22,
      ),
    ]);

    _recentActivity.addAll([
      AdminActivityItem(
        id: 'act-1',
        title: 'AI flagged Casio fx-991EX listing',
        subtitle: 'Phone number detected in description (23UCS102)',
        category: ActivityCategory.moderation,
        timestamp: now.subtract(const Duration(minutes: 25)),
      ),
      AdminActivityItem(
        id: 'act-2',
        title: 'High-severity chat report opened',
        subtitle: 'Off-platform UPI token request reported by 24UCS019',
        category: ActivityCategory.report,
        timestamp: now.subtract(const Duration(minutes: 45)),
      ),
      AdminActivityItem(
        id: 'act-3',
        title: 'Completed deal at Central Library Porch',
        subtitle: 'Engineering Mechanics Textbook settled for INR 420',
        category: ActivityCategory.deal,
        timestamp: now.subtract(const Duration(hours: 2)),
      ),
      AdminActivityItem(
        id: 'act-4',
        title: 'Student ID awaiting verification',
        subtitle: 'Priya Verma (24UCS019) uploaded BUEST ID card',
        category: ActivityCategory.user,
        timestamp: now.subtract(const Duration(hours: 3)),
      ),
      AdminActivityItem(
        id: 'act-5',
        title: 'Moderation review approved',
        subtitle: 'White Cotton Lab Coat (INR 290) published to feed',
        category: ActivityCategory.moderation,
        timestamp: now.subtract(const Duration(hours: 20)),
      ),
    ]);
  }

  // ── Read accessors ────────────────────────────────────────────────────────

  List<ModerationItem> get moderationItems =>
      List.unmodifiable(_moderationQueue);
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);
  List<StudentAccount> get students => List.unmodifiable(_students);
  List<CampusReport> get reports => List.unmodifiable(_reports);
  List<MeetupSpot> get meetupSpots => List.unmodifiable(_meetupSpots);
  List<AdminActivityItem> get recentActivity =>
      List.unmodifiable(_recentActivity);

  // ── FastAPI Health & Analytics ────────────────────────────────────────────

  Future<BackendHealthStatus> checkBackendHealth() async {
    final stopwatch = Stopwatch()..start();
    bool isOnline = false;
    String serviceName = 'campuskart-ai';
    String modelName = 'offline-heuristic';
    bool groqConfigured = false;
    bool analyticsReachable = false;
    String? errorMessage;

    try {
      final healthResp = await _httpClient
          .get(Uri.parse('${AiService.baseUrl}/health'))
          .timeout(const Duration(seconds: 8));

      if (healthResp.statusCode == 200) {
        isOnline = true;
        final data = jsonDecode(healthResp.body) as Map<String, dynamic>;
        serviceName = data['service'] as String? ?? 'campuskart-ai';
        modelName = data['model'] as String? ?? 'llama-3.1-8b-instant';
        groqConfigured = data['groq_configured'] as bool? ?? false;
      } else {
        errorMessage = 'HTTP ${healthResp.statusCode} from /health';
      }
    } catch (e) {
      errorMessage = 'FastAPI server unreachable (using local fallback)';
      debugPrint('Admin health check failed: $e');
    }

    if (isOnline) {
      try {
        final analyticsResp = await _httpClient
            .get(
              Uri.parse('${AiService.baseUrl}/api/v1/admin/analytics'),
              headers: _adminHeaders,
            )
            .timeout(const Duration(seconds: 4));
        analyticsReachable = analyticsResp.statusCode == 200;
      } catch (_) {
        analyticsReachable = false;
      }
    }

    stopwatch.stop();
    return BackendHealthStatus(
      isOnline: isOnline,
      serviceName: serviceName,
      modelName: modelName,
      groqConfigured: groqConfigured,
      analyticsReachable: analyticsReachable,
      latencyMs: stopwatch.elapsedMilliseconds,
      checkedAt: DateTime.now(),
      errorMessage: errorMessage,
    );
  }

  Future<AdminAnalyticsSummary> fetchOverviewAnalytics() async {
    if (!_isDemoMode && isFirebaseReady) {
      await loadLiveFromFirestore();
      final flaggedCount = _moderationQueue
          .where((item) => item.needsAction)
          .length;
      final pendingReports = _reports.where((r) => r.isPending).length;
      final verifiedStudents = _students
          .where((s) => s.isVerified && !s.isSuspended)
          .length;

      return AdminAnalyticsSummary(
        totalActiveListings: _baseActiveListingsCount,
        flaggedQueueCount: flaggedCount,
        pendingReportsCount: pendingReports,
        completedDealsCount: _completedDealsCount,
        completedVolumeInr: _completedVolumeInr,
        verifiedStudentsCount: verifiedStudents,
        totalStudentsCount: _students.length,
        categoryBreakdown: Map<String, int>.from(_categoryBreakdown),
        fromBackend: true,
      );
    }

    final flaggedCount = _moderationQueue
        .where((item) => item.needsAction)
        .length;
    final pendingReports = _reports.where((r) => r.isPending).length;
    final verifiedStudents = _students
        .where((s) => s.isVerified && !s.isSuspended)
        .length;

    final localCategories = <String, int>{
      'Books': 16,
      'Electronics': 14,
      'Lab Gear': 8,
      'Cycles & Transport': 5,
      'Hostel Essentials': 6,
      'Furniture': 3,
    };

    try {
      final response = await _httpClient
          .get(
            Uri.parse('${AiService.baseUrl}/api/v1/admin/analytics'),
            headers: _adminHeaders,
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rawList = data['category_distribution'] as List<dynamic>?;
        final parsedBreakdown = <String, int>{};
        if (rawList != null && rawList.isNotEmpty) {
          for (final entry in rawList) {
            if (entry is Map<String, dynamic>) {
              final cat = entry['category']?.toString() ?? '';
              final count = (entry['count'] as num?)?.toInt() ?? 0;
              if (cat.isNotEmpty) {
                parsedBreakdown[cat] = count;
              }
            }
          }
        } else {
          final rawMap = data['category_breakdown'] as Map<String, dynamic>?;
          if (rawMap != null) {
            rawMap.forEach((k, v) {
              parsedBreakdown[k] = (v as num?)?.toInt() ?? 0;
            });
          }
        }

        return AdminAnalyticsSummary(
          totalActiveListings:
              (data['total_active_listings'] as num?)?.toInt() ??
              _baseActiveListingsCount,
          flaggedQueueCount: flaggedCount,
          pendingReportsCount: pendingReports,
          completedDealsCount:
              (data['completed_deals_count'] as num?)?.toInt() ??
              (data['completed_deals'] as num?)?.toInt() ??
              _completedDealsCount,
          completedVolumeInr:
              (data['completed_deals_volume_inr'] as num?)?.toDouble() ??
              (data['completed_volume_inr'] as num?)?.toDouble() ??
              _completedVolumeInr,
          verifiedStudentsCount: verifiedStudents,
          totalStudentsCount: _students.length,
          categoryBreakdown: parsedBreakdown.isNotEmpty
              ? parsedBreakdown
              : localCategories,
          fromBackend: true,
        );
      }
    } catch (e) {
      debugPrint('Analytics endpoint fallback: $e');
    }

    return AdminAnalyticsSummary(
      totalActiveListings: _baseActiveListingsCount,
      flaggedQueueCount: flaggedCount,
      pendingReportsCount: pendingReports,
      completedDealsCount: _completedDealsCount,
      completedVolumeInr: _completedVolumeInr,
      verifiedStudentsCount: verifiedStudents,
      totalStudentsCount: _students.length,
      categoryBreakdown: localCategories,
      fromBackend: false,
    );
  }

  // ── AI Listing Moderation ─────────────────────────────────────────────────

  Future<AiRiskAssessment> moderateListingWithAi(ListingModel listing) async {
    try {
      final response = await _httpClient
          .post(
            Uri.parse('${AiService.baseUrl}/api/v1/ai/moderate-listing'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': listing.title,
              'description': listing.description,
              'category': listing.category,
              'price': listing.price <= 0 ? 100.0 : listing.price,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final assessment = AiRiskAssessment.fromJson(
          data,
          fallbackDescription: listing.description,
          fromBackend: true,
        );
        _updateItemRisk(listing.id, assessment);
        return assessment;
      }
    } catch (e) {
      debugPrint('AI moderation fallback for ${listing.id}: $e');
    }

    final fallback = _localHeuristicModeration(listing);
    _updateItemRisk(listing.id, fallback);
    return fallback;
  }

  void _updateItemRisk(String listingId, AiRiskAssessment assessment) {
    final idx = _moderationQueue.indexWhere((m) => m.listing.id == listingId);
    if (idx != -1) {
      _moderationQueue[idx] = _moderationQueue[idx].copyWith(risk: assessment);
    }
  }

  AiRiskAssessment _localHeuristicModeration(ListingModel listing) {
    final text = '${listing.title} ${listing.description}';
    final lower = text.toLowerCase();
    final flags = <String>[];

    final phoneRegex = RegExp(r'(?:\+91[\-\s]?)?[6-9]\d{9}');
    if (phoneRegex.hasMatch(text)) {
      flags.add('phone_number_detected');
    }
    if (lower.contains('whatsapp') || lower.contains('telegram')) {
      flags.add('external_messaging_redirect');
    }
    if (lower.contains('induction') ||
        lower.contains('heater') ||
        lower.contains('vape') ||
        lower.contains('alcohol')) {
      flags.add('prohibited_campus_item_check');
    }
    if (listing.price >= 5000) {
      flags.add('high_value_item');
    }

    final sanitized = listing.description.replaceAll(
      phoneRegex,
      '[contact hidden - use CampusKart chat]',
    );

    final riskLevel = flags.contains('prohibited_campus_item_check')
        ? RiskLevel.high
        : (flags.isNotEmpty ? RiskLevel.medium : RiskLevel.low);

    return AiRiskAssessment(
      isSafe: riskLevel == RiskLevel.low,
      riskLevel: riskLevel,
      flags: flags,
      sanitizedDescription: sanitized,
      checkedAt: DateTime.now(),
      fromBackend: false,
    );
  }

  // ── Moderation Actions ────────────────────────────────────────────────────

  Future<AuditLogEntry> submitModerationDecision({
    required String listingId,
    required ModerationStatus targetStatus,
    required String moderatorName,
    required String note,
  }) async {
    final idx = _moderationQueue.indexWhere((m) => m.listing.id == listingId);
    if (idx == -1) {
      throw StateError('Moderation item $listingId not found');
    }

    final current = _moderationQueue[idx];
    final actionSlug = switch (targetStatus) {
      ModerationStatus.approved => 'approve',
      ModerationStatus.changesRequested => 'flag',
      ModerationStatus.removed => 'remove',
      _ => 'flag',
    };

    final safeReason = note.trim().length >= 3
        ? note.trim()
        : 'Moderator decision: ${targetStatus.label}';

    var synced = false;
    try {
      final response = await _httpClient
          .post(
            Uri.parse('${AiService.baseUrl}/api/v1/admin/moderation-review'),
            headers: _adminHeaders,
            body: jsonEncode({
              'listing_id': listingId,
              'action': actionSlug,
              'reason': safeReason,
              'moderator_id': moderatorName,
              'listing_title': current.listing.title,
              'listing_description': current.listing.description,
              'category': current.listing.category,
              'price': current.listing.price <= 0
                  ? 100.0
                  : current.listing.price,
            }),
          )
          .timeout(const Duration(seconds: 4));
      synced = response.statusCode == 200;
    } catch (e) {
      debugPrint('Moderation review recorded locally ($e)');
    }

    var updatedListing = current.listing;
    if (targetStatus == ModerationStatus.approved &&
        current.risk.sanitizedDescription.isNotEmpty &&
        !current.risk.isSafe) {
      updatedListing = current.listing.copyWith(
        description: current.risk.sanitizedDescription,
      );
    }

    if (current.status != ModerationStatus.approved &&
        targetStatus == ModerationStatus.approved) {
      _baseActiveListingsCount += 1;
    } else if (current.status == ModerationStatus.approved &&
        targetStatus == ModerationStatus.removed &&
        _baseActiveListingsCount > 0) {
      _baseActiveListingsCount -= 1;
    }

      _moderationQueue[idx] = current.copyWith(
        listing: updatedListing,
        status: targetStatus,
        moderatorNote: note.isEmpty ? targetStatus.label : note,
      );

      var firestoreSynced = false;
      if (!_isDemoMode && isFirebaseReady) {
        firestoreSynced = await _syncModerationToFirestore(
          listingId: listingId,
          sellerId: current.listing.sellerId,
          listingTitle: current.listing.title,
          targetStatus: targetStatus,
          updatedDescription: updatedListing.description,
          moderatorName: moderatorName,
          note: safeReason,
        );
      }

    final entry = AuditLogEntry(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      listingId: listingId,
      listingTitle: current.listing.title,
      action: switch (targetStatus) {
        ModerationStatus.approved => 'approved',
        ModerationStatus.changesRequested => 'edit_requested',
        ModerationStatus.removed => 'removed',
        _ => 'updated',
      },
      moderatorName: moderatorName,
      note: note.isEmpty ? 'Decision: ${targetStatus.label}' : note,
      timestamp: DateTime.now(),
      syncedToBackend: synced || firestoreSynced,
    );
    _auditLogs.insert(0, entry);

    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: '${targetStatus.label}: ${current.listing.title}',
        subtitle: '$moderatorName • ${entry.note}',
        category: ActivityCategory.moderation,
        timestamp: DateTime.now(),
      ),
    );

    return entry;
  }

  // ── Student Directory Actions ─────────────────────────────────────────────

  Future<void> toggleStudentVerification(String uid) async {
    final idx = _students.indexWhere((s) => s.user.uid == uid);
    if (idx == -1) return;
    final current = _students[idx];
    final nextVerified = !current.isVerified;

    if (!_isDemoMode && isFirebaseReady) {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isVerified': nextVerified,
      });
      try {
        await FirebaseFirestore.instance.collection('notifications').add({
          'recipientUid': uid,
          'senderUid': FirebaseAuth.instance.currentUser?.uid ?? 'moderator',
          'title': nextVerified
              ? 'BUEST Student ID Verified'
              : 'Student Verification Updated',
          'body': nextVerified
              ? 'Your BUEST student badge is now active on CampusKart.'
              : 'Your student verification was revoked by a moderator.',
          'type': 'account',
          'route': '/profile',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }

    _students[idx] = current.copyWith(isVerified: nextVerified);
    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: nextVerified
            ? 'Verified student ${current.user.displayName}'
            : 'Revoked verification for ${current.user.displayName}',
        subtitle: '${current.rollNumber} • ${current.department}',
        category: ActivityCategory.user,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> toggleStudentSuspension(String uid) async {
    final idx = _students.indexWhere((s) => s.user.uid == uid);
    if (idx == -1) return;
    final current = _students[idx];
    final nextSuspended = !current.isSuspended;

    if (!_isDemoMode && isFirebaseReady) {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'isSuspended': nextSuspended,
      });
      try {
        await FirebaseFirestore.instance.collection('notifications').add({
          'recipientUid': uid,
          'senderUid': FirebaseAuth.instance.currentUser?.uid ?? 'moderator',
          'title': nextSuspended
              ? 'Account Suspended by Moderator'
              : 'Account Reinstated',
          'body': nextSuspended
              ? 'Your CampusKart account was suspended. Contact campuskart@gmail.com for review.'
              : 'Your CampusKart account has been reinstated for campus trading.',
          'type': 'account',
          'route': '/profile',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }

    _students[idx] = current.copyWith(isSuspended: nextSuspended);
    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: nextSuspended
            ? 'Suspended account ${current.rollNumber}'
            : 'Reactivated account ${current.rollNumber}',
        subtitle: '${current.user.displayName} • ${current.hostel}',
        category: ActivityCategory.user,
        timestamp: DateTime.now(),
      ),
    );
  }

  // ── Reports Actions ───────────────────────────────────────────────────────

  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
    String? resolutionNote,
  }) async {
    final idx = _reports.indexWhere((r) => r.id == reportId);
    if (idx == -1) return;
    final current = _reports[idx];
    final effectiveNote = resolutionNote ?? current.resolutionNote;
    _reports[idx] = current.copyWith(
      status: status,
      resolutionNote: effectiveNote,
    );
    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Report ${current.id.toUpperCase()} marked ${status.label}',
        subtitle: '${current.category} involving ${current.reportedUserRollNo}',
        category: ActivityCategory.report,
        timestamp: DateTime.now(),
      ),
    );

    if (!_isDemoMode && isFirebaseReady) {
      await FirebaseFirestore.instance.collection('reports').doc(reportId).update({
        'status': status.name,
        'resolutionNote': ?effectiveNote,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ── Meetup Spots Actions ──────────────────────────────────────────────────

  Future<List<MeetupSpot>> syncMeetupSpotsFromBackend() async {
    if (!_isDemoMode && isFirebaseReady) {
      await _loadMeetupSpotsFromFirestore();
      return meetupSpots;
    }

    try {
      final response = await _httpClient
          .get(Uri.parse('${AiService.baseUrl}/api/v1/campus/meetup-spots'))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                  ? (decoded['spots'] as List<dynamic>? ??
                        decoded['meetup_spots'] as List<dynamic>? ??
                        [])
                  : []);
        if (list.isNotEmpty) {
          final syncedSpots = <MeetupSpot>[];
          for (var i = 0; i < list.length; i++) {
            if (list[i] is Map<String, dynamic>) {
              syncedSpots.add(
                MeetupSpot.fromJson(list[i] as Map<String, dynamic>, i),
              );
            }
          }
          if (syncedSpots.isNotEmpty) {
            _meetupSpots
              ..clear()
              ..addAll(syncedSpots);
          }
        }
      }
    } catch (e) {
      debugPrint('Meetup spots sync fallback: $e');
    }
    return meetupSpots;
  }

  Future<void> toggleMeetupSpot(String spotId) async {
    final idx = _meetupSpots.indexWhere((s) => s.id == spotId);
    if (idx == -1) return;
    final current = _meetupSpots[idx];
    final nextActive = !current.isActive;
    _meetupSpots[idx] = current.copyWith(isActive: nextActive);
    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: '${current.name} ${nextActive ? "activated" : "paused"}',
        subtitle: 'Safe meetup zone updated by moderator',
        category: ActivityCategory.system,
        timestamp: DateTime.now(),
      ),
    );

    if (!_isDemoMode && isFirebaseReady) {
      await FirebaseFirestore.instance
          .collection('meetup_spots')
          .doc(spotId)
          .update({'is_active': nextActive});
    }
  }

  Future<void> addMeetupSpot({
    required String name,
    required String zone,
    required String timings,
    required String safetyNotes,
    required bool isCctvCovered,
  }) async {
    final spot = MeetupSpot(
      id: 'spot-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      zone: zone.trim(),
      timings: timings.trim(),
      safetyNotes: safetyNotes.trim(),
      isActive: true,
      isCctvCovered: isCctvCovered,
      dealsCompleted: 0,
    );
    _meetupSpots.insert(0, spot);
    _recentActivity.insert(
      0,
      AdminActivityItem(
        id: 'act-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Added safe meetup spot: ${spot.name}',
        subtitle: '${spot.zone} (${spot.timings})',
        category: ActivityCategory.system,
        timestamp: DateTime.now(),
      ),
    );

    if (!_isDemoMode && isFirebaseReady) {
      await FirebaseFirestore.instance
          .collection('meetup_spots')
          .doc(spot.id)
          .set(_meetupSpotToMap(spot));
    }
  }

  Map<String, dynamic> _meetupSpotToMap(MeetupSpot spot) => {
    'id': spot.id,
    'name': spot.name,
    'zone': spot.zone,
    'timings': spot.timings,
    'safety_notes': spot.safetyNotes,
    'is_active': spot.isActive,
    'is_cctv_covered': spot.isCctvCovered,
    'deals_completed': spot.dealsCompleted,
  };

  // ── Firestore Live Sync Helpers ───────────────────────────────────────────

  Future<bool> _syncModerationToFirestore({
    required String listingId,
    required String sellerId,
    required String listingTitle,
    required ModerationStatus targetStatus,
    required String updatedDescription,
    required String moderatorName,
    required String note,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final listingRef = db.collection('listings').doc(listingId);
      final snap = await listingRef.get();
      if (snap.exists) {
        if (targetStatus == ModerationStatus.removed) {
          await listingRef.update({
            'status': ListingStatus.sold.name,
            'moderationStatus': targetStatus.name,
            'moderationNote': note,
            'moderatedBy': moderatorName,
            'moderatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          await listingRef.update({
            'status': ListingStatus.active.name,
            'description': updatedDescription,
            'moderationStatus': targetStatus.name,
            'moderationNote': note,
            'moderatedBy': moderatorName,
            'moderatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
      await db.collection('moderation_logs').add({
        'listingId': listingId,
        'status': targetStatus.name,
        'moderatorName': moderatorName,
        'note': note,
        'timestamp': FieldValue.serverTimestamp(),
      });
      if (sellerId.isNotEmpty) {
        try {
          await db.collection('notifications').add({
            'recipientUid': sellerId,
            'senderUid': FirebaseAuth.instance.currentUser?.uid ?? 'moderator',
            'title': 'Listing ${targetStatus.label}: $listingTitle',
            'body': note,
            'type': 'moderation',
            'route': '/my-listings',
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }
      return true;
    } catch (e) {
      debugPrint('Firestore moderation sync failed: $e');
      return false;
    }
  }

  DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  Future<void> _loadMeetupSpotsFromFirestore() async {
    final db = FirebaseFirestore.instance;
    final spotsSnap = await db.collection('meetup_spots').limit(50).get();

    if (spotsSnap.docs.isEmpty) {
      final defaultSpots = <MeetupSpot>[
        const MeetupSpot(
          id: 'spot-library',
          name: 'Central Library Porch',
          zone: 'Academic Core • Ground Floor',
          timings: '08:30 AM - 07:30 PM',
          safetyNotes:
              'Primary book & calculator exchange point. Security desk and CCTV directly cover entrance steps.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
        const MeetupSpot(
          id: 'spot-cafeteria',
          name: 'Cafeteria Block Courtyard',
          zone: 'Student Plaza • Near Nescafe Kiosk',
          timings: '09:00 AM - 06:30 PM',
          safetyNotes:
              'High footfall daytime zone ideal for laptop, tablet, and electronics power-on testing.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
        const MeetupSpot(
          id: 'spot-hostel-a',
          name: 'Block A Hostel Gate',
          zone: 'Boys Hostel Zone • Guard Post',
          timings: '07:00 AM - 09:00 PM',
          safetyNotes:
              'Recommended for hostel furniture, kettles, and evening pickups within guard post visibility.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
        const MeetupSpot(
          id: 'spot-hostel-b',
          name: 'Block B Hostel Gate',
          zone: 'Tech Hostel Zone • Warden Desk',
          timings: '07:00 AM - 09:00 PM',
          safetyNotes:
              'Verified exchange point for Block B residents. Do not invite buyers inside hostel rooms.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
        const MeetupSpot(
          id: 'spot-admin',
          name: 'Admin Block Courtyard',
          zone: 'Main Campus Entrance • Fountain Area',
          timings: '09:00 AM - 05:30 PM',
          safetyNotes:
              'Best for bicycles and bulky gear inspections with open daylight space and main gate security.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
        const MeetupSpot(
          id: 'spot-cse',
          name: 'CSE Block Atrium',
          zone: 'Engineering Wing • Ground Lobby',
          timings: '09:00 AM - 05:00 PM',
          safetyNotes:
              'Quiet indoor lobby with power outlets for testing laptops, monitors, and lab kits.',
          isActive: true,
          isCctvCovered: true,
          dealsCompleted: 0,
        ),
      ];
      for (final spot in defaultSpots) {
        await db
            .collection('meetup_spots')
            .doc(spot.id)
            .set(_meetupSpotToMap(spot));
      }
      _meetupSpots
        ..clear()
        ..addAll(defaultSpots);
      return;
    }

    final loaded = <MeetupSpot>[];
    for (var i = 0; i < spotsSnap.docs.length; i++) {
      final doc = spotsSnap.docs[i];
      final data = Map<String, dynamic>.from(doc.data());
      data['id'] = doc.id;
      loaded.add(MeetupSpot.fromJson(data, i));
    }
    _meetupSpots
      ..clear()
      ..addAll(loaded);
  }

  /// Replaces local Admin Console lists with live Firestore data from
  /// `listings`, `users`, `reports`, `meetup_spots`, and `moderation_logs`.
  Future<void> loadLiveFromFirestore() async {
    if (_isDemoMode || !isFirebaseReady) return;
    final db = FirebaseFirestore.instance;

    final listingsSnap = await db
        .collection('listings')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();

    final liveQueue = <ModerationItem>[];
    final liveCategories = <String, int>{};
    final activeCountBySeller = <String, int>{};
    final dealsCountBySeller = <String, int>{};
    final volumeBySeller = <String, double>{};
    var activeCount = 0;
    var soldCount = 0;
    var soldVolume = 0.0;

    for (final doc in listingsSnap.docs) {
      final data = doc.data();
      final listing = ListingModel.fromDocumentSnapshot(doc);
      final risk = _localHeuristicModeration(listing);
      final rawModStatus = data['moderationStatus'] as String?;

      ModerationStatus status;
      if (rawModStatus != null && rawModStatus.isNotEmpty) {
        status = ModerationStatus.values.firstWhere(
          (e) => e.name == rawModStatus,
          orElse: () => ModerationStatus.pending,
        );
      } else if (listing.status == ListingStatus.sold) {
        status = ModerationStatus.approved;
      } else {
        status = risk.isSafe
            ? ModerationStatus.pending
            : ModerationStatus.flagged;
      }

      if (status != ModerationStatus.removed) {
        if (listing.status == ListingStatus.sold) {
          soldCount += 1;
          soldVolume += listing.price;
          dealsCountBySeller[listing.sellerId] =
              (dealsCountBySeller[listing.sellerId] ?? 0) + 1;
          volumeBySeller[listing.sellerId] =
              (volumeBySeller[listing.sellerId] ?? 0.0) + listing.price;
        } else {
          activeCount += 1;
          activeCountBySeller[listing.sellerId] =
              (activeCountBySeller[listing.sellerId] ?? 0) + 1;
        }
        if (listing.category.isNotEmpty) {
          liveCategories[listing.category] =
              (liveCategories[listing.category] ?? 0) + 1;
        }
      }

      liveQueue.add(
        ModerationItem(
          listing: listing,
          sellerRollNo: listing.sellerHandle.replaceAll('@', '').toUpperCase(),
          status: status,
          flagReason: risk.isSafe
              ? 'Submitted via live Firestore feed'
              : risk.flags.join(', '),
          risk: risk,
          submittedAt: listing.createdAt,
          moderatorNote: data['moderationNote'] as String?,
        ),
      );
    }

    final usersSnap = await db.collection('users').limit(200).get();
    final reportsSnap = await db.collection('reports').limit(100).get();

    final reviewSumByUser = <String, int>{};
    final reviewCountByUser = <String, int>{};
    try {
      final reviewsSnap = await db.collection('reviews').limit(200).get();
      for (final rDoc in reviewsSnap.docs) {
        final rData = rDoc.data();
        final targetUid = (rData['targetUid'] as String? ?? '').trim();
        final stars = (rData['rating'] as num?)?.round() ?? 0;
        if (targetUid.isNotEmpty && stars >= 1 && stars <= 5) {
          reviewSumByUser[targetUid] = (reviewSumByUser[targetUid] ?? 0) + stars;
          reviewCountByUser[targetUid] = (reviewCountByUser[targetUid] ?? 0) + 1;
        }
      }
    } catch (e) {
      debugPrint('Reviews summary load skipped: $e');
    }

    final completedOrderIdsByListing = <String>{};
    try {
      final ordersSnap = await db.collection('orders').limit(200).get();
      for (final oDoc in ordersSnap.docs) {
        final oData = oDoc.data();
        final statusStr = (oData['status'] as String? ?? '').toLowerCase();
        if (statusStr != 'completed' && statusStr != 'received') continue;
        final listingId = (oData['listingId'] as String? ?? '').trim();
        final sellerId = (oData['sellerId'] as String? ?? '').trim();
        final price = (oData['listingPrice'] as num?)?.toDouble() ?? 0.0;
        if (listingId.isNotEmpty) {
          completedOrderIdsByListing.add(listingId);
        }
        if (sellerId.isNotEmpty &&
            !liveQueue.any(
              (m) =>
                  m.listing.id == listingId &&
                  m.listing.status == ListingStatus.sold,
            )) {
          dealsCountBySeller[sellerId] =
              (dealsCountBySeller[sellerId] ?? 0) + 1;
          volumeBySeller[sellerId] =
              (volumeBySeller[sellerId] ?? 0.0) + price;
        }
      }
    } catch (e) {
      debugPrint('Orders summary load skipped: $e');
    }
    final liveReports = <CampusReport>[];
    final openReportsByUser = <String, int>{};

    for (final doc in reportsSnap.docs) {
      final data = doc.data();
      final rawStatus = (data['status'] as String? ?? 'open').toLowerCase();
      final status = ReportStatus.values.firstWhere(
        (e) => e.name.toLowerCase() == rawStatus,
        orElse: () => ReportStatus.open,
      );
      final rawSeverity =
          (data['severity'] as String? ?? 'medium').toLowerCase();
      final severity = ReportSeverity.values.firstWhere(
        (e) => e.name.toLowerCase() == rawSeverity,
        orElse: () => ReportSeverity.medium,
      );
      final report = CampusReport(
        id: doc.id,
        category: data['category'] as String? ?? 'Policy Report',
        severity: severity,
        status: status,
        reporterName: data['reporterName'] as String? ?? 'BUEST Student',
        reporterRollNo: data['reporterRollNo'] as String? ?? '-',
        reportedUserName: data['reportedUserName'] as String? ?? 'User',
        reportedUserRollNo: data['reportedUserRollNo'] as String? ?? '-',
        listingId: data['listingId'] as String? ?? '',
        listingTitle: data['listingTitle'] as String? ?? 'Campus Listing',
        chatThreadId: data['chatThreadId'] as String? ?? '-',
        description: data['description'] as String? ?? '',
        evidenceSnippet: data['evidenceSnippet'] as String? ?? '',
        createdAt: _parseTimestamp(data['createdAt']),
        resolutionNote: data['resolutionNote'] as String?,
      );
      liveReports.add(report);
      final reportedUid = data['reportedUserId'] as String?;
      if (report.isPending && reportedUid != null && reportedUid.isNotEmpty) {
        openReportsByUser[reportedUid] =
            (openReportsByUser[reportedUid] ?? 0) + 1;
      }
    }
    liveReports.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final liveStudents = <StudentAccount>[];
    for (final doc in usersSnap.docs) {
      final raw = UserModel.fromDocumentSnapshot(doc);
      if (raw.role.toLowerCase() == 'admin') continue;
      final emailPrefix = raw.email.split('@').first.trim();
      final cleanName = raw.displayName.trim().isNotEmpty
          ? raw.displayName.trim()
          : (emailPrefix.isNotEmpty ? emailPrefix : 'BUEST Student');
      final cleanRoll = raw.rollNumber.trim().isNotEmpty
          ? raw.rollNumber.trim()
          : (emailPrefix.isNotEmpty ? emailPrefix.toUpperCase() : 'BUEST-ID');
      final cleanDept = raw.department.trim().isNotEmpty
          ? raw.department.trim()
          : 'BUEST Student';
      final cleanHostel = raw.campusLocation.trim().isNotEmpty
          ? raw.campusLocation.trim()
          : 'BUEST Campus';

      final rCount = reviewCountByUser[raw.uid] ?? 0;
      final rAvg = rCount > 0 ? (reviewSumByUser[raw.uid]! / rCount) : raw.rating;
      final activeListings = activeCountBySeller[raw.uid] ?? raw.listingsCount;
      final completedDeals = dealsCountBySeller[raw.uid] ?? raw.dealsCompleted;

      final sanitizedUser = raw.copyWith(
        displayName: cleanName,
        rollNumber: cleanRoll,
        department: cleanDept,
        campusLocation: cleanHostel,
        listingsCount: activeListings,
        dealsCompleted: completedDeals,
        rating: rAvg,
      );

      liveStudents.add(
        StudentAccount(
          user: sanitizedUser,
          rollNumber: cleanRoll,
          department: cleanDept,
          hostel: cleanHostel,
          semester: raw.semester.trim().isNotEmpty
              ? raw.semester.trim()
              : 'Campus Member',
          isVerified: raw.isVerified,
          isSuspended: raw.isSuspended,
          completedDeals: completedDeals,
          totalVolumeInr: volumeBySeller[raw.uid] ?? 0.0,
          openReportsCount: openReportsByUser[raw.uid] ?? 0,
        ),
      );
    }
    liveStudents.sort((a, b) => b.user.joinedAt.compareTo(a.user.joinedAt));

    await _loadMeetupSpotsFromFirestore();

    final logsSnap = await db
        .collection('moderation_logs')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .get();
    final listingTitleById = <String, String>{
      for (final m in liveQueue) m.listing.id: m.listing.title,
    };
    final liveLogs = <AuditLogEntry>[];
    final liveActivity = <AdminActivityItem>[];

    for (final doc in logsSnap.docs) {
      final data = doc.data();
      final lid = data['listingId'] as String? ?? '';
      final statusStr = data['status'] as String? ?? 'updated';
      final modName = data['moderatorName'] as String? ?? 'Admin Moderator';
      final note = data['note'] as String? ?? '';
      final ts = _parseTimestamp(data['timestamp']);
      final title = listingTitleById[lid] ?? 'Listing $lid';
      liveLogs.add(
        AuditLogEntry(
          id: doc.id,
          listingId: lid,
          listingTitle: title,
          action: statusStr,
          moderatorName: modName,
          note: note,
          timestamp: ts,
          syncedToBackend: true,
        ),
      );
      liveActivity.add(
        AdminActivityItem(
          id: 'act-log-${doc.id}',
          title: '$statusStr: $title',
          subtitle: '$modName • $note',
          category: ActivityCategory.moderation,
          timestamp: ts,
        ),
      );
    }

    for (final item in liveQueue.take(5)) {
      liveActivity.add(
        AdminActivityItem(
          id: 'act-list-${item.listing.id}',
          title: item.risk.isSafe
              ? 'Listing submitted: ${item.listing.title}'
              : 'AI flagged ${item.listing.title}',
          subtitle: '${item.listing.sellerName} • ${item.listing.category}',
          category: ActivityCategory.moderation,
          timestamp: item.submittedAt,
        ),
      );
    }

    for (final r in liveReports.take(5)) {
      liveActivity.add(
        AdminActivityItem(
          id: 'act-rep-${r.id}',
          title: 'Report ${r.id}: ${r.category}',
          subtitle: '${r.listingTitle} (${r.status.label})',
          category: ActivityCategory.report,
          timestamp: r.createdAt,
        ),
      );
    }

    liveActivity.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    _baseActiveListingsCount = activeCount;
    _completedDealsCount = soldCount;
    _completedVolumeInr = soldVolume;
    _categoryBreakdown
      ..clear()
      ..addAll(liveCategories);
    _moderationQueue
      ..clear()
      ..addAll(liveQueue);
    _students
      ..clear()
      ..addAll(liveStudents);
    _reports
      ..clear()
      ..addAll(liveReports);
    _auditLogs
      ..clear()
      ..addAll(liveLogs);
    _recentActivity
      ..clear()
      ..addAll(liveActivity);
  }

  /// Backward-compatible alias for refreshing live Firestore data.
  Future<void> syncFromFirestore() => loadLiveFromFirestore();
}
