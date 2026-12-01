import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';

// ── Abstract contract ─────────────────────────────────────────────────────

/// Repository interface for all listing CRUD operations.
abstract class ListingRepository {
  /// Stream of browseable listings, optionally filtered by [category].
  Stream<List<ListingModel>> getListings({String? category});

  /// Stream of all listings regardless of status (for watchlist/detail lookup).
  Stream<List<ListingModel>> getAllListings();

  /// Stream of listings posted by a specific seller [sellerId].
  Stream<List<ListingModel>> getListingsBySeller(String sellerId);

  /// Fetch a single listing by its document [id].
  Future<ListingModel?> getListingById(String id);

  /// Create a new listing. Returns the generated document ID.
  Future<String> createListing(ListingModel listing);

  /// Update an existing listing.
  Future<void> updateListing(ListingModel listing);

  /// Delete a listing by its [id].
  Future<void> deleteListing(String id);

  /// Mark a listing as reserved.
  Future<void> markAsReserved(String id);

  /// Mark a listing as active again.
  Future<void> markAsActive(String id);

  /// Mark a listing as sold.
  Future<void> markAsSold(String id);
}

// ── In-Memory Mock Repository (Reliable Offline / Fast UI Testing) ──────────

class MockListingRepository implements ListingRepository {
  MockListingRepository() {
    _initDefaultListings();
  }

  final List<ListingModel> _items = [];
  final StreamController<List<ListingModel>> _controller =
      StreamController<List<ListingModel>>.broadcast();

  void _notify() {
    if (!_controller.isClosed) {
      _controller.add(List.unmodifiable(_items));
    }
  }

  void _initDefaultListings() {
    final now = DateTime.now();
    _items.addAll([
      ListingModel(
        id: 'calc-fx991ex',
        sellerId: 'seller-1',
        title: 'Casio fx-991EX Classwiz Scientific Calculator',
        description:
            'Original Casio fx-991EX Classwiz non-programmable scientific calculator permitted in BUEST semester exams. Includes slide-on hard cover and intact battery.',
        price: 950.0,
        condition: ListingCondition.likeNew,
        category: 'Electronics',
        photoUrls: [
          'https://images.unsplash.com/photo-1587145820266-a5951ee6f620?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Central Library',
        createdAt: now.subtract(const Duration(hours: 2)),
        isFeatured: true,
        isNegotiable: true,
        sellerName: 'Aarav Sharma',
        sellerHandle: '@aarav_ece',
        specs: {
          'Brand': 'Casio',
          'Model': 'fx-991EX Classwiz',
          'Exam Approved': 'Yes (BUEST)',
          'Meetup Spot': 'Central Library',
        },
      ),
      ListingModel(
        id: 'bs-grewal',
        sellerId: 'seller-2',
        title: 'Higher Engineering Mathematics - B.S. Grewal (44th Ed.)',
        description:
            'Clean copy of B.S. Grewal 44th Edition for BTech 1st and 2nd year Engineering Mathematics. No torn pages, neat pencil bookmarks only.',
        price: 420.0,
        condition: ListingCondition.good,
        category: 'Books',
        photoUrls: [
          'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Central Library',
        createdAt: now.subtract(const Duration(hours: 4)),
        isFeatured: false,
        isNegotiable: true,
        sellerName: 'Priya Verma',
        sellerHandle: '@priya_cse',
        specs: {
          'Author': 'Dr. B.S. Grewal',
          'Edition': '44th Edition',
          'Course': 'BTech Sem 1-4',
          'Meetup Spot': 'Central Library',
        },
      ),
      ListingModel(
        id: 'hero-cycle',
        sellerId: 'seller-3',
        title: 'Hero Sprint Pro 26T Campus Bicycle with Lock',
        description:
            'Sturdy 26T campus commuter cycle with mudguards, bottle cage, and heavy-duty number lock. Brakes and chain serviced last week.',
        price: 4600.0,
        condition: ListingCondition.good,
        category: 'Cycles & Sports',
        photoUrls: [
          'https://images.unsplash.com/photo-1485965120184-e220f721d03e?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Block A Hostel Gate',
        createdAt: now.subtract(const Duration(hours: 7)),
        isFeatured: true,
        isNegotiable: true,
        sellerName: 'Rohan Thakur',
        sellerHandle: '@rohan_me',
        specs: {
          'Brand': 'Hero Sprint',
          'Wheel Size': '26 Inch',
          'Includes': 'Number Lock & Bell',
          'Meetup Spot': 'Block A Hostel Gate',
        },
      ),
      ListingModel(
        id: 'lab-coat',
        sellerId: 'seller-4',
        title: 'White Cotton Chemistry & Workshop Lab Coat (Size M)',
        description:
            'Crisp white full-sleeve lab coat required for first-year Chemistry and Pharmacy practicals. Freshly laundered, zero stains.',
        price: 280.0,
        condition: ListingCondition.likeNew,
        category: 'Lab Gear',
        photoUrls: [
          'https://images.unsplash.com/photo-1582719471384-894fbb16e074?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'CSE Block Atrium',
        createdAt: now.subtract(const Duration(hours: 10)),
        isFeatured: false,
        isNegotiable: false,
        sellerName: 'Neha Gupta',
        sellerHandle: '@neha_pharma',
        specs: {
          'Material': '100% Cotton',
          'Size': 'Medium (38-40)',
          'Department': 'Chemistry / Pharma',
          'Meetup Spot': 'CSE Block Atrium',
        },
      ),
      ListingModel(
        id: 'arduino-kit',
        sellerId: 'seller-1',
        title: 'Arduino Uno R3 IoT Starter Kit + Breadboard & Jumpers',
        description:
            'Complete mini-project kit containing Arduino Uno R3, 830-point breadboard, ultrasonic sensor, DHT11, servo motor, and 65 jumper wires.',
        price: 1150.0,
        condition: ListingCondition.newItem,
        category: 'Lab Gear',
        photoUrls: [
          'https://images.unsplash.com/photo-1553406830-ef2513450d76?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'CSE Block Atrium',
        createdAt: now.subtract(const Duration(hours: 14)),
        isFeatured: true,
        isNegotiable: true,
        sellerName: 'Aarav Sharma',
        sellerHandle: '@aarav_ece',
        specs: {
          'Controller': 'Arduino Uno R3',
          'Sensors': 'HC-SR04, DHT11, IR',
          'Ideal For': 'Minor Project / IoT Lab',
          'Meetup Spot': 'CSE Block Atrium',
        },
      ),
      ListingModel(
        id: 'lenovo-ideapad',
        sellerId: 'seller-2',
        title: 'Lenovo IdeaPad Slim 3 (Ryzen 5, 16GB/512GB SSD)',
        description:
            'Well-maintained coding laptop with AMD Ryzen 5 5500U, 16GB RAM, and 512GB NVMe SSD. Original charger and laptop sleeve included.',
        price: 28500.0,
        condition: ListingCondition.likeNew,
        category: 'Electronics',
        photoUrls: [
          'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=600&q=80',
        ],
        status: ListingStatus.reserved,
        location: 'Admin Block Courtyard',
        createdAt: now.subtract(const Duration(days: 1)),
        isFeatured: true,
        isNegotiable: true,
        sellerName: 'Priya Verma',
        sellerHandle: '@priya_cse',
        specs: {
          'Processor': 'AMD Ryzen 5 5500U',
          'RAM / Storage': '16 GB / 512 GB SSD',
          'Battery': '5+ hours coding use',
          'Meetup Spot': 'Admin Block Courtyard',
        },
      ),
      ListingModel(
        id: 'study-lamp',
        sellerId: 'seller-5',
        title: 'Wipro Garnet Rechargeable LED Study Lamp + Spike Guard',
        description:
            '3-level touch dimmer desk lamp with USB charging plus a 4-socket Belkin extension board. Essential for hostel late-night exam prep.',
        price: 550.0,
        condition: ListingCondition.likeNew,
        category: 'Hostel Essentials',
        photoUrls: [
          'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Block B Hostel Gate',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
        isFeatured: false,
        isNegotiable: true,
        sellerName: 'Kabir Mehta',
        sellerHandle: '@kabir_it',
        specs: {
          'Brand': 'Wipro + Belkin',
          'Modes': 'Warm / Neutral / Cool',
          'Cord Length': '2 Meter Extension',
          'Meetup Spot': 'Block B Hostel Gate',
        },
      ),
      ListingModel(
        id: 'prestige-kettle',
        sellerId: 'seller-6',
        title: 'Prestige 1.5L Stainless Steel Electric Kettle',
        description:
            'Auto shut-off 1500W kettle in clean working condition. Great for hostel tea, coffee, and instant noodles.',
        price: 650.0,
        condition: ListingCondition.good,
        category: 'Hostel Essentials',
        photoUrls: [
          'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Girls Hostel 2 Gate',
        createdAt: now.subtract(const Duration(days: 1, hours: 8)),
        isFeatured: false,
        isNegotiable: false,
        sellerName: 'Simran Kaur',
        sellerHandle: '@simran_bio',
        specs: {
          'Brand': 'Prestige',
          'Capacity': '1.5 Litres',
          'Power': '1500W Auto Cut-off',
          'Meetup Spot': 'Girls Hostel 2 Gate',
        },
      ),
      ListingModel(
        id: 'drafter-set',
        sellerId: 'seller-3',
        title: 'Omega Mini Drafter + Engineering Drawing Sheet Tube',
        description:
            'Complete Engineering Graphics set with calibrated mini drafter, A2 sheet holder tube, and French curves.',
        price: 390.0,
        condition: ListingCondition.good,
        category: 'Lab Gear',
        photoUrls: [
          'https://images.unsplash.com/photo-1513542789411-b6a5d4f31634?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Cafeteria Block',
        createdAt: now.subtract(const Duration(days: 2)),
        isFeatured: false,
        isNegotiable: true,
        sellerName: 'Rohan Thakur',
        sellerHandle: '@rohan_me',
        specs: {
          'Brand': 'Omega',
          'Course': 'Engineering Graphics',
          'Includes': 'Drafter + A2 Tube',
          'Meetup Spot': 'Cafeteria Block',
        },
      ),
      ListingModel(
        id: 'study-chair',
        sellerId: 'seller-5',
        title: 'Foldable Mesh Hostel Study Chair with Back Support',
        description:
            'Compact cushioned study chair that fits neatly under standard hostel desks. Lightweight and easy to carry.',
        price: 1250.0,
        condition: ListingCondition.good,
        category: 'Furniture',
        photoUrls: [
          'https://images.unsplash.com/photo-1580480055273-228ff5388ef8?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Block B Hostel Gate',
        createdAt: now.subtract(const Duration(days: 2, hours: 4)),
        isFeatured: false,
        isNegotiable: true,
        sellerName: 'Kabir Mehta',
        sellerHandle: '@kabir_it',
        specs: {
          'Type': 'Foldable Mesh',
          'Frame': 'Powder-coated Steel',
          'Meetup Spot': 'Block B Hostel Gate',
        },
      ),
      // ── Current User Listings (Active, Reserved, Sold) ───────────────────
      ListingModel(
        id: 'macbook-m1',
        sellerId: 'current-user',
        title: 'MacBook Air M1 (Space Grey, 8GB/256GB, Box & Bill)',
        description:
            'Apple MacBook Air M1 purchased for BTech CSE coursework. 94% battery health, zero dents, original 30W USB-C charger and retail box included.',
        price: 46000.0,
        condition: ListingCondition.likeNew,
        category: 'Electronics',
        photoUrls: [
          'https://images.unsplash.com/photo-1611186871348-b1ce696e52c9?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'CSE Block Atrium',
        createdAt: now.subtract(const Duration(days: 2, hours: 6)),
        isFeatured: true,
        isNegotiable: true,
        sellerName: 'Anurag Jha',
        sellerHandle: '@anurag_buest',
        specs: {
          'Brand': 'Apple',
          'Chip': 'Apple M1',
          'Memory / SSD': '8 GB / 256 GB',
          'Battery Health': '94%',
        },
      ),
      ListingModel(
        id: 'physics-book',
        sellerId: 'current-user',
        title: 'Engineering Physics - Halliday & Resnick (10th Ed.)',
        description:
            'Principles of Physics by Halliday, Resnick, and Walker (10th Edition). Essential for 1st-year BTech students.',
        price: 350.0,
        condition: ListingCondition.good,
        category: 'Books',
        photoUrls: [
          'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=600&q=80',
        ],
        status: ListingStatus.active,
        location: 'Central Library',
        createdAt: now.subtract(const Duration(days: 3)),
        isFeatured: false,
        isNegotiable: true,
        sellerName: 'Anurag Jha',
        sellerHandle: '@anurag_buest',
        specs: {
          'Author': 'Halliday & Resnick',
          'Edition': '10th Edition',
          'Subject': 'Engineering Physics',
        },
      ),
      ListingModel(
        id: 'hoodie-buest',
        sellerId: 'current-user',
        title: 'BUEST TechFest Official Navy Hoodie (Size L)',
        description:
            'Unworn fleece-lined university hoodie in Navy Blue, Size L. Selling because I ordered the wrong size.',
        price: 499.0,
        condition: ListingCondition.newItem,
        category: 'Clothing',
        photoUrls: [
          'https://images.unsplash.com/photo-1556821840-3a63f95609a7?w=600&q=80',
        ],
        status: ListingStatus.reserved,
        location: 'Cafeteria Block',
        createdAt: now.subtract(const Duration(days: 4)),
        isFeatured: false,
        isNegotiable: false,
        sellerName: 'Anurag Jha',
        sellerHandle: '@anurag_buest',
        specs: {
          'Size': 'Large (L)',
          'Fabric': '320 GSM Cotton Fleece',
          'Meetup Spot': 'Cafeteria Block',
        },
      ),
      ListingModel(
        id: 'clrs-algo',
        sellerId: 'current-user',
        title: 'Introduction to Algorithms (CLRS 3rd Edition)',
        description:
            'Classic Cormen algorithms textbook used for 4th-semester DAA and placement prep. Sold to a junior on campus.',
        price: 520.0,
        condition: ListingCondition.fair,
        category: 'Books',
        photoUrls: [
          'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=600&q=80',
        ],
        status: ListingStatus.sold,
        location: 'Central Library',
        createdAt: now.subtract(const Duration(days: 8)),
        isFeatured: false,
        isNegotiable: false,
        sellerName: 'Anurag Jha',
        sellerHandle: '@anurag_buest',
        specs: {
          'Authors': 'Cormen, Leiserson, Rivest, Stein',
          'Edition': '3rd Edition',
          'Subject': 'Algorithms',
        },
      ),
    ]);
  }

  @override
  Stream<List<ListingModel>> getListings({String? category}) {
    List<ListingModel> filter(List<ListingModel> list) {
      return list.where((item) {
        if (item.status == ListingStatus.sold) return false;
        if (category != null && category != 'All' && category.isNotEmpty) {
          return item.category.toLowerCase() == category.toLowerCase();
        }
        return true;
      }).toList();
    }

    return Stream.value(
      filter(_items),
    ).concatWith(_controller.stream.map(filter));
  }

  @override
  Stream<List<ListingModel>> getAllListings() {
    return Stream.value(
      List<ListingModel>.unmodifiable(_items),
    ).concatWith(_controller.stream);
  }

  @override
  Stream<List<ListingModel>> getListingsBySeller(String sellerId) {
    List<ListingModel> filter(List<ListingModel> list) {
      return list.where((item) => item.sellerId == sellerId).toList();
    }

    return Stream.value(
      filter(_items),
    ).concatWith(_controller.stream.map(filter));
  }

  @override
  Future<ListingModel?> getListingById(String id) async {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<String> createListing(ListingModel listing) async {
    final newId = listing.id.isNotEmpty
        ? listing.id
        : 'listing-${DateTime.now().millisecondsSinceEpoch}';
    final saved = listing.copyWith(id: newId);
    _items.insert(0, saved);
    _notify();
    return newId;
  }

  @override
  Future<void> updateListing(ListingModel listing) async {
    final idx = _items.indexWhere((e) => e.id == listing.id);
    if (idx != -1) {
      _items[idx] = listing;
      _notify();
    }
  }

  @override
  Future<void> deleteListing(String id) async {
    _items.removeWhere((e) => e.id == id);
    _notify();
  }

  @override
  Future<void> markAsReserved(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(status: ListingStatus.reserved);
      _notify();
    }
  }

  @override
  Future<void> markAsActive(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(status: ListingStatus.active);
      _notify();
    }
  }

  @override
  Future<void> markAsSold(String id) async {
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(status: ListingStatus.sold);
      _notify();
    }
  }
}

extension _StreamConcat<T> on Stream<T> {
  Stream<T> concatWith(Stream<T> other) async* {
    yield* this;
    yield* other;
  }
}

// ── Firestore implementation (Ready for Firebase Enablement) ──────────────

class FirestoreListingRepository implements ListingRepository {
  FirestoreListingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _listingsRef =>
      _firestore.collection('listings');

  @override
  Stream<List<ListingModel>> getListings({String? category}) {
    Query<Map<String, dynamic>> query = _listingsRef
        .where('status', whereIn: ['active', 'reserved'])
        .orderBy('createdAt', descending: true);

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }

    return query.snapshots().map(
      (snap) => snap.docs
          .map((doc) => ListingModel.fromDocumentSnapshot(doc))
          .toList(),
    );
  }

  @override
  Stream<List<ListingModel>> getAllListings() {
    return _listingsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ListingModel.fromDocumentSnapshot(doc))
              .toList(),
        );
  }

  @override
  Stream<List<ListingModel>> getListingsBySeller(String sellerId) {
    return _listingsRef
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ListingModel.fromDocumentSnapshot(doc))
              .toList(),
        );
  }

  @override
  Future<ListingModel?> getListingById(String id) async {
    final doc = await _listingsRef.doc(id).get();
    if (!doc.exists) return null;
    return ListingModel.fromDocumentSnapshot(doc);
  }

  @override
  Future<String> createListing(ListingModel listing) async {
    final ref = await _listingsRef.add(listing.toMap());
    return ref.id;
  }

  @override
  Future<void> updateListing(ListingModel listing) async {
    await _listingsRef.doc(listing.id).update(listing.toMap());
  }

  @override
  Future<void> deleteListing(String id) async {
    await _listingsRef.doc(id).delete();
  }

  @override
  Future<void> markAsReserved(String id) async {
    await _listingsRef.doc(id).update({'status': ListingStatus.reserved.name});
  }

  @override
  Future<void> markAsActive(String id) async {
    await _listingsRef.doc(id).update({'status': ListingStatus.active.name});
  }

  @override
  Future<void> markAsSold(String id) async {
    await _listingsRef.doc(id).update({'status': ListingStatus.sold.name});
  }
}
