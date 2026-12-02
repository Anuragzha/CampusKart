import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/listings/data/ai_service.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/data/storage_service.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/category_filter_bar.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/listing_card.dart';
import 'package:campus_kart/src/features/profile/presentation/providers/profile_providers.dart';

class CreateListingScreen extends ConsumerStatefulWidget {
  const CreateListingScreen({super.key});

  @override
  ConsumerState<CreateListingScreen> createState() =>
      _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();

  String? _selectedCategory = 'Electronics';
  String _selectedCondition = 'Like New';
  String _selectedMeetupSpot = 'Central Library';
  bool _negotiable = true;
  bool _isAiEnhancing = false;
  bool _isSuggestingPrice = false;
  bool _isPublishing = false;

  AiPriceSuggestion? _priceSuggestion;
  String? _moderationAlert;
  List<String> _suggestedTags = [];
  final List<String> _photoUrls = [];
  final List<XFile> _pickedFiles = [];
  final List<Uint8List> _pickedBytes = [];

  static const List<String> _conditions = ['New', 'Like New', 'Good', 'Fair'];
  static const List<String> _samplePhotoPool = [
    'https://images.unsplash.com/photo-1587145820266-a5951ee6f620?w=600&q=80',
    'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=600&q=80',
    'https://images.unsplash.com/photo-1553406830-ef2513450d76?w=600&q=80',
    'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=600&q=80',
    'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=600&q=80',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  int get _totalPhotosCount => _pickedFiles.length + _photoUrls.length;

  Future<void> _pickOrAddPhoto() async {
    final remaining = StorageService.maxListingPhotos - _totalPhotosCount;
    if (remaining <= 0) return;

    final isDemo = ref.read(demoModeProvider);
    if (!isFirebaseReady || isDemo) {
      setState(() {
        _photoUrls.add(
          _samplePhotoPool[_photoUrls.length % _samplePhotoPool.length],
        );
      });
      return;
    }

    try {
      final storage = ref.read(storageServiceProvider);
      final files = await storage.pickListingImages(maxRemaining: remaining);
      if (files.isEmpty) return;

      final loadedBytes = <Uint8List>[];
      for (final file in files) {
        loadedBytes.add(await file.readAsBytes());
      }
      if (!mounted) return;
      setState(() {
        _pickedFiles.addAll(files);
        _pickedBytes.addAll(loadedBytes);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
    }
  }

  Future<void> _enhanceWithAi() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter an item title first (e.g. Casio fx-991EX or B.S. Grewal)',
          ),
        ),
      );
      return;
    }

    setState(() => _isAiEnhancing = true);

    final price = double.tryParse(_priceController.text) ?? 500.0;
    final result = await AiService.enhanceListing(
      title: title,
      category: _selectedCategory ?? 'Electronics',
      condition: _selectedCondition,
      price: price,
      notes: _descController.text.trim().isNotEmpty
          ? _descController.text.trim()
          : null,
    );

    if (mounted) {
      setState(() {
        _titleController.text = result.enhancedTitle;
        _descController.text = result.generatedDescription;
        _suggestedTags = result.suggestedTags;
        _isAiEnhancing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listing copy enhanced with CampusKart AI.'),
          backgroundColor: Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _suggestPriceWithAi() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an item title first to estimate INR price.'),
        ),
      );
      return;
    }

    setState(() => _isSuggestingPrice = true);

    final parsedInput = double.tryParse(_priceController.text.trim());
    final suggestion = await AiService.suggestPrice(
      itemTitle: title,
      category: _selectedCategory ?? 'Electronics',
      condition: _selectedCondition,
      originalPriceInr: parsedInput,
    );

    if (mounted) {
      setState(() {
        _priceSuggestion = suggestion;
        _isSuggestingPrice = false;
      });
    }
  }

  Future<void> _submitListing() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isPublishing = true;
      _moderationAlert = null;
    });

    final title = _titleController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final category = _selectedCategory ?? 'Electronics';
    final rawDesc = _descController.text.trim().isNotEmpty
        ? _descController.text.trim()
        : 'Available for inspection and pickup at $_selectedMeetupSpot.';

    // Run safety & phone-stripping moderation check
    final moderation = await AiService.moderateListing(
      title: title,
      description: rawDesc,
      category: category,
      price: price,
    );

    if (!moderation.isSafe) {
      if (mounted) {
        setState(() {
          _isPublishing = false;
          _moderationAlert = moderation.flags.isNotEmpty
              ? moderation.flags.join(' • ')
              : 'Listing violates BUEST campus marketplace guidelines.';
        });
      }
      return;
    }

    final cleanDesc = moderation.sanitizedDescription.isNotEmpty
        ? moderation.sanitizedDescription
        : rawDesc;

    final activeUid = ref.read(activeUserIdProvider);
    final activeName =
        ref.read(currentUserDisplayNameProvider) ?? 'BUEST Student';
    final activeEmail = ref.read(currentUserEmailProvider) ?? '';

    final uploadedUrls = List<String>.from(_photoUrls);
    if (_pickedFiles.isNotEmpty) {
      try {
        final storage = ref.read(storageServiceProvider);
        final encodedUrls = await storage.encodeListingImagesToDataUrls(
          _pickedFiles,
        );
        uploadedUrls.addAll(encodedUrls);
      } catch (e) {
        if (mounted) {
          setState(() => _isPublishing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not process selected photo ($e).'),
              backgroundColor: const Color(0xFFDC2626),
            ),
          );
        }
        return;
      }
    }

    final handleSource = activeEmail.isNotEmpty
        ? activeEmail.split('@').first
        : activeName.toLowerCase().replaceAll(' ', '_');

    final newListing = ListingModel(
      id: 'listing-${DateTime.now().millisecondsSinceEpoch}',
      sellerId: activeUid,
      title: title,
      description: cleanDesc,
      price: price,
      condition: ListingCondition.fromString(_selectedCondition),
      category: category,
      photoUrls: uploadedUrls.isNotEmpty
          ? uploadedUrls
          : [_samplePhotoPool.first],
      status: ListingStatus.active,
      location: _selectedMeetupSpot,
      createdAt: DateTime.now(),
      isFeatured: false,
      isNegotiable: _negotiable,
      sellerName: activeName,
      sellerHandle: '@$handleSource',
      specs: {
        'Category': category,
        'Condition': _selectedCondition,
        'Meetup Spot': _selectedMeetupSpot,
      },
    );

    await ref.read(listingRepositoryProvider).createListing(newListing);
    try {
      await ref.read(userRepositoryProvider).incrementListingsCount(activeUid);
    } catch (_) {
      // Non-fatal if profile doc is created lazily
    }

    if (mounted) {
      setState(() => _isPublishing = false);
      final strippedNote = moderation.flags.isNotEmpty
          ? ' Contact details were masked for privacy.'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Listing published on CampusKart.$strippedNote'),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = kCampusCategories
        .where((c) => c.label != 'All')
        .map((c) => c.label)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Create Listing',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 700,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              if (_moderationAlert != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.gpp_bad_outlined,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _moderationAlert!,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // ── Multi-Photo Picker (Up to 4, compressed <= 300 KB) ────
              const _FieldLabel('Item Photos (Up to 4)'),
              const SizedBox(height: 8),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _totalPhotosCount < StorageService.maxListingPhotos
                      ? _totalPhotosCount + 1
                      : StorageService.maxListingPhotos,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    if (index == _totalPhotosCount &&
                        _totalPhotosCount < StorageService.maxListingPhotos) {
                      return InkWell(
                        onTap: _pickOrAddPhoto,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 104,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: AppColors.primary,
                                size: 26,
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Add Photo',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final isLocalPicked = index < _pickedBytes.length;
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: isLocalPicked
                                ? Image.memory(
                                    _pickedBytes[index],
                                    fit: BoxFit.cover,
                                  )
                                : SmartListingImage(
                                    source:
                                        _photoUrls[index - _pickedBytes.length],
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => setState(() {
                              if (isLocalPicked) {
                                _pickedFiles.removeAt(index);
                                _pickedBytes.removeAt(index);
                              } else {
                                _photoUrls.removeAt(index - _pickedBytes.length);
                              }
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Color(0xFF0F172A),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: 18),

              // ── Title Field ───────────────────────────────────────────
              const _FieldLabel('Item Title'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: _inputDecoration(
                  'e.g. Casio fx-991EX Calculator, B.S. Grewal, Hero Cycle',
                ),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Enter at least 3 characters'
                    : null,
              ),

              const SizedBox(height: 16),

              // ── AI Assist Panel ───────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFBFDBFE),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_outlined,
                            color: AppColors.primary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CampusKart AI Assist',
                                style: TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                'Enhance copy, estimate INR price, and check campus policy',
                                style: TextStyle(
                                  color: Color(0xFF334155),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAiEnhancing ? null : _enhanceWithAi,
                            icon: _isAiEnhancing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.edit_note_rounded,
                                    size: 16,
                                    color: Color(0xFF0F172A),
                                  ),
                            label: const Text(
                              'Enhance Copy',
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF0F172A),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isSuggestingPrice
                                ? null
                                : _suggestPriceWithAi,
                            icon: _isSuggestingPrice
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.currency_rupee_rounded,
                                    size: 15,
                                  ),
                            label: const Text(
                              'Suggest Price',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: AppColors.primary
                                  .withValues(alpha: 0.72),
                              disabledForegroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_priceSuggestion != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Suggested: ${formatInr(_priceSuggestion!.recommendedInr)} (Range ${formatInr(_priceSuggestion!.minInr)} - ${formatInr(_priceSuggestion!.maxInr)})',
                                    style: const TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _priceSuggestion!.rationale,
                                    style: const TextStyle(
                                      color: Color(0xFF334155),
                                      fontSize: 11.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                _priceController.text = _priceSuggestion!
                                    .recommendedInr
                                    .toStringAsFixed(0);
                              },
                              child: const Text(
                                'Apply',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Description Field ─────────────────────────────────────
              const _FieldLabel('Description'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descController,
                maxLines: 4,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 14,
                  height: 1.5,
                ),
                decoration: _inputDecoration(
                  'Condition, accessories, usage duration. Phone numbers are masked automatically.',
                ),
              ),

              if (_suggestedTags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _suggestedTags
                      .map(
                        (tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#$tag',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],

              const SizedBox(height: 16),

              // ── Category & Condition Row ──────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Category'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          decoration: _inputDecoration('Select'),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedCategory = v),
                          validator: (v) =>
                              (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Condition'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCondition,
                          isExpanded: true,
                          decoration: _inputDecoration('Condition'),
                          items: _conditions
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(
                            () => _selectedCondition = v ?? 'Like New',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Meetup Spot Dropdown ──────────────────────────────────
              const _FieldLabel('Preferred Campus Meetup Spot'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedMeetupSpot,
                isExpanded: true,
                decoration: _inputDecoration('Choose campus meetup spot'),
                items: AiService.defaultMeetupSpots
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.name,
                        child: Text(
                          '${s.name} (${s.timing})',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedMeetupSpot = v);
                },
              ),

              const SizedBox(height: 16),

              // ── Price (INR) + Negotiable Row ──────────────────────────
              const _FieldLabel('Asking Price (INR ₹)'),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: _inputDecoration('e.g. 950'),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid price in INR';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Negotiable',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF1E293B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Switch(
                          value: _negotiable,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => setState(() => _negotiable = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 50,
                child: FilledButton(
                  onPressed: _isPublishing ? null : _submitListing,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isPublishing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Publish Listing',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
        color: Color(0xFF1E293B),
      ),
    );
  }
}
