import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/profile/data/user_model.dart';

/// Authenticated moderator session for the CampusKart Admin Console.
class AdminSession {
  const AdminSession({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.department,
    required this.authenticatedAt,
    this.isDemo = false,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String department;
  final DateTime authenticatedAt;
  final bool isDemo;
}

enum ModerationStatus {
  pending,
  flagged,
  approved,
  changesRequested,
  removed;

  String get label {
    switch (this) {
      case ModerationStatus.pending:
        return 'Pending Review';
      case ModerationStatus.flagged:
        return 'Flagged';
      case ModerationStatus.approved:
        return 'Approved';
      case ModerationStatus.changesRequested:
        return 'Edit Requested';
      case ModerationStatus.removed:
        return 'Removed';
    }
  }
}

enum RiskLevel {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case RiskLevel.low:
        return 'Low Risk';
      case RiskLevel.medium:
        return 'Medium Risk';
      case RiskLevel.high:
        return 'High Risk';
    }
  }

  static RiskLevel fromString(String value) {
    switch (value.toLowerCase().trim()) {
      case 'high':
        return RiskLevel.high;
      case 'medium':
        return RiskLevel.medium;
      default:
        return RiskLevel.low;
    }
  }
}

/// AI moderation assessment matching FastAPI /api/v1/ai/moderate-listing.
class AiRiskAssessment {
  const AiRiskAssessment({
    required this.isSafe,
    required this.riskLevel,
    required this.flags,
    required this.sanitizedDescription,
    required this.checkedAt,
    this.fromBackend = false,
  });

  final bool isSafe;
  final RiskLevel riskLevel;
  final List<String> flags;
  final String sanitizedDescription;
  final DateTime checkedAt;
  final bool fromBackend;

  factory AiRiskAssessment.fromJson(
    Map<String, dynamic> json, {
    required String fallbackDescription,
    bool fromBackend = true,
  }) {
    return AiRiskAssessment(
      isSafe: json['is_safe'] as bool? ?? true,
      riskLevel: RiskLevel.fromString(json['risk_level'] as String? ?? 'low'),
      flags: (json['flags'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sanitizedDescription:
          json['sanitized_description'] as String? ?? fallbackDescription,
      checkedAt: DateTime.now(),
      fromBackend: fromBackend,
    );
  }
}

/// A listing queued for moderator inspection.
class ModerationItem {
  const ModerationItem({
    required this.listing,
    required this.sellerRollNo,
    required this.status,
    required this.flagReason,
    required this.risk,
    required this.submittedAt,
    this.moderatorNote,
  });

  final ListingModel listing;
  final String sellerRollNo;
  final ModerationStatus status;
  final String flagReason;
  final AiRiskAssessment risk;
  final DateTime submittedAt;
  final String? moderatorNote;

  bool get needsAction =>
      status == ModerationStatus.pending || status == ModerationStatus.flagged;

  ModerationItem copyWith({
    ListingModel? listing,
    String? sellerRollNo,
    ModerationStatus? status,
    String? flagReason,
    AiRiskAssessment? risk,
    DateTime? submittedAt,
    String? moderatorNote,
  }) {
    return ModerationItem(
      listing: listing ?? this.listing,
      sellerRollNo: sellerRollNo ?? this.sellerRollNo,
      status: status ?? this.status,
      flagReason: flagReason ?? this.flagReason,
      risk: risk ?? this.risk,
      submittedAt: submittedAt ?? this.submittedAt,
      moderatorNote: moderatorNote ?? this.moderatorNote,
    );
  }
}

/// Immutable audit record for every moderation decision.
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.action,
    required this.moderatorName,
    required this.note,
    required this.timestamp,
    this.syncedToBackend = false,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String action;
  final String moderatorName;
  final String note;
  final DateTime timestamp;
  final bool syncedToBackend;
}

/// Extended student directory profile built around [UserModel].
class StudentAccount {
  const StudentAccount({
    required this.user,
    required this.rollNumber,
    required this.department,
    required this.hostel,
    required this.semester,
    required this.isVerified,
    required this.isSuspended,
    required this.completedDeals,
    required this.totalVolumeInr,
    required this.openReportsCount,
  });

  final UserModel user;
  final String rollNumber;
  final String department;
  final String hostel;
  final String semester;
  final bool isVerified;
  final bool isSuspended;
  final int completedDeals;
  final double totalVolumeInr;
  final int openReportsCount;

  String get statusLabel {
    if (isSuspended) return 'Suspended';
    if (isVerified) return 'Verified';
    return 'Pending ID';
  }

  StudentAccount copyWith({
    UserModel? user,
    String? rollNumber,
    String? department,
    String? hostel,
    String? semester,
    bool? isVerified,
    bool? isSuspended,
    int? completedDeals,
    double? totalVolumeInr,
    int? openReportsCount,
  }) {
    return StudentAccount(
      user: user ?? this.user,
      rollNumber: rollNumber ?? this.rollNumber,
      department: department ?? this.department,
      hostel: hostel ?? this.hostel,
      semester: semester ?? this.semester,
      isVerified: isVerified ?? this.isVerified,
      isSuspended: isSuspended ?? this.isSuspended,
      completedDeals: completedDeals ?? this.completedDeals,
      totalVolumeInr: totalVolumeInr ?? this.totalVolumeInr,
      openReportsCount: openReportsCount ?? this.openReportsCount,
    );
  }
}

enum ReportStatus {
  open,
  investigating,
  resolved,
  dismissed;

  String get label {
    switch (this) {
      case ReportStatus.open:
        return 'Open';
      case ReportStatus.investigating:
        return 'Investigating';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.dismissed:
        return 'Dismissed';
    }
  }
}

enum ReportSeverity {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case ReportSeverity.low:
        return 'Low';
      case ReportSeverity.medium:
        return 'Medium';
      case ReportSeverity.high:
        return 'High';
    }
  }
}

/// Buyer-seller dispute, spam flag, or policy violation report.
class CampusReport {
  const CampusReport({
    required this.id,
    required this.category,
    required this.severity,
    required this.status,
    required this.reporterName,
    required this.reporterRollNo,
    required this.reportedUserName,
    required this.reportedUserRollNo,
    required this.listingId,
    required this.listingTitle,
    required this.chatThreadId,
    required this.description,
    required this.evidenceSnippet,
    required this.createdAt,
    this.resolutionNote,
  });

  final String id;
  final String category;
  final ReportSeverity severity;
  final ReportStatus status;
  final String reporterName;
  final String reporterRollNo;
  final String reportedUserName;
  final String reportedUserRollNo;
  final String listingId;
  final String listingTitle;
  final String chatThreadId;
  final String description;
  final String evidenceSnippet;
  final DateTime createdAt;
  final String? resolutionNote;

  bool get isPending =>
      status == ReportStatus.open || status == ReportStatus.investigating;

  CampusReport copyWith({ReportStatus? status, String? resolutionNote}) {
    return CampusReport(
      id: id,
      category: category,
      severity: severity,
      status: status ?? this.status,
      reporterName: reporterName,
      reporterRollNo: reporterRollNo,
      reportedUserName: reportedUserName,
      reportedUserRollNo: reportedUserRollNo,
      listingId: listingId,
      listingTitle: listingTitle,
      chatThreadId: chatThreadId,
      description: description,
      evidenceSnippet: evidenceSnippet,
      createdAt: createdAt,
      resolutionNote: resolutionNote ?? this.resolutionNote,
    );
  }
}

/// Verified BUEST safe campus meetup zone.
class MeetupSpot {
  const MeetupSpot({
    required this.id,
    required this.name,
    required this.zone,
    required this.timings,
    required this.safetyNotes,
    required this.isActive,
    required this.isCctvCovered,
    required this.dealsCompleted,
  });

  final String id;
  final String name;
  final String zone;
  final String timings;
  final String safetyNotes;
  final bool isActive;
  final bool isCctvCovered;
  final int dealsCompleted;

  factory MeetupSpot.fromJson(Map<String, dynamic> json, int index) {
    return MeetupSpot(
      id: json['id']?.toString() ?? 'spot-$index',
      name: json['name'] as String? ?? 'Campus Meetup Spot',
      zone:
          json['area'] as String? ??
          json['zone'] as String? ??
          json['location'] as String? ??
          'BUEST Campus',
      timings:
          json['timings'] as String? ??
          json['hours'] as String? ??
          '08:30 AM - 06:30 PM',
      safetyNotes:
          json['safety_note'] as String? ??
          json['safety_notes'] as String? ??
          'Verified campus exchange point under security patrol.',
      isActive: json['is_active'] as bool? ?? true,
      isCctvCovered:
          json['is_cctv_covered'] as bool? ??
          json['cctv_covered'] as bool? ??
          true,
      dealsCompleted: (json['deals_completed'] as num?)?.toInt() ?? 0,
    );
  }

  MeetupSpot copyWith({
    String? name,
    String? zone,
    String? timings,
    String? safetyNotes,
    bool? isActive,
    bool? isCctvCovered,
    int? dealsCompleted,
  }) {
    return MeetupSpot(
      id: id,
      name: name ?? this.name,
      zone: zone ?? this.zone,
      timings: timings ?? this.timings,
      safetyNotes: safetyNotes ?? this.safetyNotes,
      isActive: isActive ?? this.isActive,
      isCctvCovered: isCctvCovered ?? this.isCctvCovered,
      dealsCompleted: dealsCompleted ?? this.dealsCompleted,
    );
  }
}

/// Health status of the FastAPI AI & Admin microservice.
class BackendHealthStatus {
  const BackendHealthStatus({
    required this.isOnline,
    required this.serviceName,
    required this.modelName,
    required this.groqConfigured,
    required this.analyticsReachable,
    required this.latencyMs,
    required this.checkedAt,
    this.errorMessage,
  });

  final bool isOnline;
  final String serviceName;
  final String modelName;
  final bool groqConfigured;
  final bool analyticsReachable;
  final int latencyMs;
  final DateTime checkedAt;
  final String? errorMessage;
}

enum ActivityCategory { moderation, user, report, deal, system }

class AdminActivityItem {
  const AdminActivityItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.timestamp,
  });

  final String id;
  final String title;
  final String subtitle;
  final ActivityCategory category;
  final DateTime timestamp;
}

class AdminAnalyticsSummary {
  const AdminAnalyticsSummary({
    required this.totalActiveListings,
    required this.flaggedQueueCount,
    required this.pendingReportsCount,
    required this.completedDealsCount,
    required this.completedVolumeInr,
    required this.verifiedStudentsCount,
    required this.totalStudentsCount,
    required this.categoryBreakdown,
    required this.fromBackend,
  });

  final int totalActiveListings;
  final int flaggedQueueCount;
  final int pendingReportsCount;
  final int completedDealsCount;
  final double completedVolumeInr;
  final int verifiedStudentsCount;
  final int totalStudentsCount;
  final Map<String, int> categoryBreakdown;
  final bool fromBackend;
}
