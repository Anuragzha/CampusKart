import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AiListingEnhancement {
  final String enhancedTitle;
  final String generatedDescription;
  final List<String> suggestedTags;

  const AiListingEnhancement({
    required this.enhancedTitle,
    required this.generatedDescription,
    required this.suggestedTags,
  });

  factory AiListingEnhancement.fromJson(Map<String, dynamic> json) {
    return AiListingEnhancement(
      enhancedTitle: json['enhanced_title'] as String? ?? '',
      generatedDescription: json['generated_description'] as String? ?? '',
      suggestedTags:
          (json['suggested_tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}

class AiPriceSuggestion {
  final double minInr;
  final double recommendedInr;
  final double maxInr;
  final String rationale;

  const AiPriceSuggestion({
    required this.minInr,
    required this.recommendedInr,
    required this.maxInr,
    required this.rationale,
  });

  factory AiPriceSuggestion.fromJson(Map<String, dynamic> json) {
    return AiPriceSuggestion(
      minInr: (json['min_inr'] as num?)?.toDouble() ?? 0,
      recommendedInr: (json['recommended_inr'] as num?)?.toDouble() ?? 0,
      maxInr: (json['max_inr'] as num?)?.toDouble() ?? 0,
      rationale: json['rationale'] as String? ?? '',
    );
  }
}

class AiModerationResult {
  final bool isSafe;
  final String riskLevel;
  final List<String> flags;
  final String sanitizedDescription;

  const AiModerationResult({
    required this.isSafe,
    required this.riskLevel,
    required this.flags,
    required this.sanitizedDescription,
  });

  factory AiModerationResult.fromJson(Map<String, dynamic> json) {
    return AiModerationResult(
      isSafe: json['is_safe'] as bool? ?? true,
      riskLevel: json['risk_level'] as String? ?? 'low',
      flags:
          (json['flags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          [],
      sanitizedDescription: json['sanitized_description'] as String? ?? '',
    );
  }
}

class AiChatSummary {
  final String summary;
  final double? agreedPriceInr;
  final String? suggestedMeetupSpot;

  const AiChatSummary({
    required this.summary,
    this.agreedPriceInr,
    this.suggestedMeetupSpot,
  });

  factory AiChatSummary.fromJson(Map<String, dynamic> json) {
    return AiChatSummary(
      summary: json['summary'] as String? ?? '',
      agreedPriceInr: (json['agreed_price_inr'] as num?)?.toDouble(),
      suggestedMeetupSpot: json['suggested_meetup_spot'] as String?,
    );
  }
}

class CampusMeetupSpot {
  final String id;
  final String name;
  final String area;
  final String timing;
  final String safetyNote;
  final bool isCctvCovered;

  const CampusMeetupSpot({
    this.id = '',
    required this.name,
    this.area = 'BUEST Campus',
    required this.timing,
    required this.safetyNote,
    this.isCctvCovered = true,
  });

  factory CampusMeetupSpot.fromJson(Map<String, dynamic> json) {
    return CampusMeetupSpot(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      area: json['area'] as String? ?? 'BUEST Campus',
      timing:
          (json['timings'] ?? json['timing']) as String? ?? '9:00 AM - 6:00 PM',
      safetyNote:
          json['safety_note'] as String? ??
          'Public campus zone with CCTV coverage.',
      isCctvCovered: json['is_cctv_covered'] as bool? ?? true,
    );
  }
}

class AiService {
  /// Live deployed Render URL; falls back to localhost / 10.0.2.2 when empty.
  static const String liveBackendUrl = 'https://campuskart-yf8h.onrender.com';

  static String get baseUrl {
    if (liveBackendUrl.trim().isNotEmpty) {
      return liveBackendUrl.trim();
    }
    if (kIsWeb) return 'http://localhost:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static final RegExp _phoneRegex = RegExp(
    r'(\+?91[\s\-]?)?[6-9]\d{9}|\b\d{3}[\s\-]\d{3}[\s\-]\d{4}\b',
  );

  static String stripContactNumbers(String input) {
    return input.replaceAll(_phoneRegex, '[contact hidden for privacy]');
  }

  static const List<CampusMeetupSpot> defaultMeetupSpots = [
    CampusMeetupSpot(
      name: 'Central Library',
      timing: '8:30 AM - 8:00 PM',
      safetyNote: 'Ground floor foyer near security desk and CCTV.',
    ),
    CampusMeetupSpot(
      name: 'Cafeteria Block',
      timing: '9:00 AM - 7:30 PM',
      safetyNote: 'High student footfall area ideal for daytime handoffs.',
    ),
    CampusMeetupSpot(
      name: 'Block A Hostel Gate',
      timing: '7:00 AM - 9:30 PM',
      safetyNote: 'Supervised hostel entry gate with warden desk nearby.',
    ),
    CampusMeetupSpot(
      name: 'Block B Hostel Gate',
      timing: '7:00 AM - 9:30 PM',
      safetyNote: 'Well-lit hostel gate checkpoint for hostel essentials.',
    ),
    CampusMeetupSpot(
      name: 'Admin Block Courtyard',
      timing: '9:00 AM - 5:00 PM',
      safetyNote: 'Main academic courtyard suited for electronics inspection.',
    ),
    CampusMeetupSpot(
      name: 'CSE Block Atrium',
      timing: '9:00 AM - 5:30 PM',
      safetyNote: 'Academic foyer with power outlets to test laptops and kits.',
    ),
  ];

  /// Calls FastAPI /api/v1/ai/generate-description
  static Future<AiListingEnhancement> enhanceListing({
    required String title,
    required String category,
    required String condition,
    required double price,
    String? notes,
  }) async {
    final cleanTitle = title.trim().isEmpty ? 'Campus Item' : title.trim();
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/generate-description'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'item_title': cleanTitle,
              'category': category.isEmpty ? 'General' : category,
              'condition': condition.isEmpty ? 'Good' : condition,
              'price': price <= 0 ? 100.0 : price,
              'additional_notes': notes,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AiListingEnhancement.fromJson(data);
      }
    } catch (e) {
      debugPrint('FastAPI enhanceListing fallback: $e');
    }

    return AiListingEnhancement(
      enhancedTitle: cleanTitle,
      generatedDescription: stripContactNumbers(
        'Genuine $cleanTitle in $condition condition, available for BUEST students. '
        'Asking price ₹${price.toStringAsFixed(0)} (open to reasonable campus offers). '
        'Available for in-person inspection at Central Library or Cafeteria Block.',
      ),
      suggestedTags: [
        category.isEmpty ? 'Campus' : category,
        condition,
        'BUESTVerified',
      ],
    );
  }

  /// Calls FastAPI /api/v1/ai/price-suggest
  static Future<AiPriceSuggestion> suggestPrice({
    required String itemTitle,
    required String category,
    required String condition,
    double? originalPriceInr,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/price-suggest'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'item_title': itemTitle.trim().isEmpty
                  ? 'Campus Item'
                  : itemTitle.trim(),
              'category': category.isEmpty ? 'Others' : category,
              'condition': condition.isEmpty ? 'Good' : condition,
              'original_price_inr': originalPriceInr,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AiPriceSuggestion.fromJson(data);
      }
    } catch (e) {
      debugPrint('FastAPI suggestPrice fallback: $e');
    }

    final baseByCategory = switch (category.toLowerCase()) {
      'books' => 450.0,
      'electronics' => 1800.0,
      'lab gear' => 500.0,
      'cycles & sports' => 4500.0,
      'hostel essentials' => 700.0,
      'furniture' => 1400.0,
      'clothing' => 450.0,
      _ => 600.0,
    };

    final multiplier = switch (condition.toLowerCase()) {
      'new' => 0.85,
      'like new' => 0.72,
      'good' => 0.58,
      'fair' => 0.42,
      _ => 0.58,
    };

    final anchor = (originalPriceInr != null && originalPriceInr > 0)
        ? originalPriceInr
        : baseByCategory;
    final rec = (anchor * multiplier).clamp(100.0, 150000.0).roundToDouble();
    final minVal = (rec * 0.85).roundToDouble();
    final maxVal = (rec * 1.15).roundToDouble();

    return AiPriceSuggestion(
      minInr: minVal,
      recommendedInr: rec,
      maxInr: maxVal,
      rationale:
          'Estimated for $condition $category on BUEST campus based on student resale demand.',
    );
  }

  /// Calls FastAPI /api/v1/ai/moderate-listing
  static Future<AiModerationResult> moderateListing({
    required String title,
    required String description,
    required String category,
    required double price,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/moderate-listing'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'title': title.trim(),
              'description': description.trim(),
              'category': category,
              'price': price <= 0 ? 1.0 : price,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AiModerationResult.fromJson(data);
      }
    } catch (e) {
      debugPrint('FastAPI moderateListing fallback: $e');
    }

    final combined = '$title $description'.toLowerCase();
    final flags = <String>[];
    final bannedTerms = ['vape', 'alcohol', 'weapon', 'knife', 'cig', 'drugs'];
    for (final term in bannedTerms) {
      if (combined.contains(term)) {
        flags.add('Prohibited campus keyword detected: $term');
      }
    }

    final hasPhone = _phoneRegex.hasMatch(description);
    if (hasPhone) {
      flags.add('Phone number removed to protect student privacy');
    }

    final sanitized = stripContactNumbers(description);
    final isSafe = !flags.any((f) => f.startsWith('Prohibited'));

    return AiModerationResult(
      isSafe: isSafe,
      riskLevel: !isSafe ? 'high' : (hasPhone ? 'medium' : 'low'),
      flags: flags,
      sanitizedDescription: sanitized,
    );
  }

  /// Calls FastAPI /api/v1/ai/smart-replies
  static Future<List<String>> getSmartReplies({
    required String lastMessage,
    required String itemTitle,
    required double itemPrice,
    bool isSeller = true,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/smart-replies'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'last_message': lastMessage.isEmpty
                  ? 'Is this available?'
                  : lastMessage,
              'item_title': itemTitle,
              'item_price': itemPrice <= 0 ? 500.0 : itemPrice,
              'is_seller': isSeller,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final suggestions = (data['suggestions'] as List<dynamic>?)
            ?.map((e) => stripContactNumbers(e.toString()))
            .toList();
        if (suggestions != null && suggestions.isNotEmpty) {
          return suggestions;
        }
      }
    } catch (e) {
      debugPrint('FastAPI getSmartReplies fallback: $e');
    }

    if (isSeller) {
      return [
        'Yes, available for ₹${itemPrice.toStringAsFixed(0)}',
        'Can meet at Central Library today',
        'Open to reasonable campus offer',
      ];
    } else {
      return [
        'Can you do ₹${(itemPrice * 0.9).toStringAsFixed(0)}?',
        'Is this still available?',
        'Where on campus can we meet?',
      ];
    }
  }

  /// Calls FastAPI /api/v1/ai/chat-summary
  static Future<AiChatSummary> summarizeChat({
    required String itemTitle,
    required List<Map<String, String>> messages,
    double? listingPriceInr,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/v1/ai/chat-summary'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'item_title': itemTitle,
              'messages': messages,
            }),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AiChatSummary.fromJson(data);
      }
    } catch (e) {
      debugPrint('FastAPI summarizeChat fallback: $e');
    }

    final joined = messages.map((m) => m['text'] ?? '').join(' ').toLowerCase();
    String? spot;
    for (final s in defaultMeetupSpots) {
      if (joined.contains(s.name.toLowerCase().split(' ').first)) {
        spot = s.name;
        break;
      }
    }
    spot ??= 'Central Library';

    return AiChatSummary(
      summary:
          'Active negotiation for $itemTitle (${messages.length} messages exchanged). Verify item condition in person before UPI or cash payment.',
      agreedPriceInr: listingPriceInr,
      suggestedMeetupSpot: spot,
    );
  }

  /// Calls FastAPI /api/v1/campus/meetup-spots
  static Future<List<CampusMeetupSpot>> getMeetupSpots() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/api/v1/campus/meetup-spots'))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final list = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic>
                  ? (decoded['spots'] as List<dynamic>? ?? [])
                  : <dynamic>[]);
        final spots = list
            .whereType<Map<String, dynamic>>()
            .map(CampusMeetupSpot.fromJson)
            .where((s) => s.name.isNotEmpty)
            .toList();
        if (spots.isNotEmpty) return spots;
      }
    } catch (e) {
      debugPrint('FastAPI getMeetupSpots fallback: $e');
    }
    return defaultMeetupSpots;
  }
}
