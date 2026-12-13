import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';

/// Contract for buyer-seller reservation, handoff, and item-received tracking.
abstract class OrderRepository {
  Stream<List<OrderModel>> watchOrdersForUser(String uid);
  Stream<OrderModel?> watchOrderForChat({
    required String listingId,
    required String buyerId,
  });

  Future<OrderModel> reserveListingForBuyer({
    required ListingModel listing,
    required String buyerId,
    required String buyerName,
    String? chatId,
  });

  Future<void> markHandedOverBySeller(OrderModel order, {String? chatId});

  Future<void> confirmReceivedByBuyer(OrderModel order, {String? chatId});

  Future<void> cancelReservation(OrderModel order, {String? chatId});

  void dispose();
}

/// In-memory order store for unit/widget tests.
class MockOrderRepository implements OrderRepository {
  final Map<String, OrderModel> _orders = {};
  final StreamController<List<OrderModel>> _controller =
      StreamController<List<OrderModel>>.broadcast();

  void _emit() {
    if (!_controller.isClosed) {
      final list = _orders.values.toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      _controller.add(list);
    }
  }

  @override
  Stream<List<OrderModel>> watchOrdersForUser(String uid) async* {
    List<OrderModel> filter(List<OrderModel> all) =>
        all.where((o) => o.isParticipant(uid)).toList();

    yield filter(
      _orders.values.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
    );
    yield* _controller.stream.map(filter);
  }

  @override
  Stream<OrderModel?> watchOrderForChat({
    required String listingId,
    required String buyerId,
  }) async* {
    final docId = OrderModel.docIdFor(listingId, buyerId);
    yield _orders[docId];
    yield* _controller.stream.map((_) => _orders[docId]);
  }

  @override
  Future<OrderModel> reserveListingForBuyer({
    required ListingModel listing,
    required String buyerId,
    required String buyerName,
    String? chatId,
  }) async {
    final now = DateTime.now();
    final id = OrderModel.docIdFor(listing.id, buyerId);
    final order = OrderModel(
      id: id,
      listingId: listing.id,
      listingTitle: listing.title,
      listingPrice: listing.price,
      listingPhotoUrl:
          listing.photoUrls.isNotEmpty ? listing.photoUrls.first : '',
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: listing.sellerId,
      sellerName: listing.sellerName,
      meetupSpot: listing.location,
      status: DealOrderStatus.reserved,
      createdAt: now,
      updatedAt: now,
    );
    _orders[id] = order;
    _emit();
    return order;
  }

  @override
  Future<void> markHandedOverBySeller(OrderModel order, {String? chatId}) async {
    final existing = _orders[order.id] ?? order;
    _orders[order.id] = existing.copyWith(
      sellerHandedOver: true,
      status: existing.buyerReceived
          ? DealOrderStatus.completed
          : DealOrderStatus.handedOver,
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  @override
  Future<void> confirmReceivedByBuyer(OrderModel order, {String? chatId}) async {
    final existing = _orders[order.id] ?? order;
    final now = DateTime.now();
    _orders[order.id] = existing.copyWith(
      buyerReceived: true,
      status: DealOrderStatus.completed,
      updatedAt: now,
      completedAt: now,
    );
    _emit();
  }

  @override
  Future<void> cancelReservation(OrderModel order, {String? chatId}) async {
    final existing = _orders[order.id] ?? order;
    _orders[order.id] = existing.copyWith(
      status: DealOrderStatus.cancelled,
      updatedAt: DateTime.now(),
    );
    _emit();
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Live Firestore implementation scoped strictly to related buyer & seller UIDs.
class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _firestore.collection('orders');

  @override
  Stream<List<OrderModel>> watchOrdersForUser(String uid) {
    return _ordersRef
        .where('participants', arrayContains: uid)
        .orderBy('updatedAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  @override
  Stream<OrderModel?> watchOrderForChat({
    required String listingId,
    required String buyerId,
  }) {
    if (listingId.isEmpty || buyerId.isEmpty) {
      return Stream.value(null);
    }
    final id = OrderModel.docIdFor(listingId, buyerId);
    return _ordersRef
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists && doc.data() != null
            ? OrderModel.fromMap(doc.data()!, doc.id)
            : null);
  }

  Future<void> _sendOrderAlert({
    required String recipientUid,
    required String senderUid,
    required String title,
    required String body,
    required String route,
  }) async {
    if (recipientUid.isEmpty || recipientUid == senderUid) return;
    try {
      await _firestore.collection('notifications').add(<String, dynamic>{
        'recipientUid': recipientUid,
        'senderUid': senderUid,
        'title': title.length > 120 ? title.substring(0, 120) : title,
        'body': body.length > 280 ? body.substring(0, 280) : body,
        'type': 'listing',
        'route': route,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  @override
  Future<OrderModel> reserveListingForBuyer({
    required ListingModel listing,
    required String buyerId,
    required String buyerName,
    String? chatId,
  }) async {
    final now = DateTime.now();
    final id = OrderModel.docIdFor(listing.id, buyerId);
    final order = OrderModel(
      id: id,
      listingId: listing.id,
      listingTitle: listing.title,
      listingPrice: listing.price,
      listingPhotoUrl:
          listing.photoUrls.isNotEmpty ? listing.photoUrls.first : '',
      buyerId: buyerId,
      buyerName: buyerName,
      sellerId: listing.sellerId,
      sellerName: listing.sellerName,
      meetupSpot: listing.location,
      status: DealOrderStatus.reserved,
      createdAt: now,
      updatedAt: now,
    );

    final batch = _firestore.batch();
    batch.set(_ordersRef.doc(id), <String, dynamic>{
      ...order.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('listings').doc(listing.id), {
      'status': ListingStatus.reserved.name,
      'reservedBuyerId': buyerId,
    });
    await batch.commit();

    await _sendOrderAlert(
      recipientUid: buyerId,
      senderUid: listing.sellerId,
      title: 'Item Reserved: ${listing.title}',
      body:
          '${listing.sellerName} reserved "${listing.title}" for your meetup at ${listing.location}.',
      route: chatId != null && chatId.isNotEmpty ? '/chat/$chatId' : '/history',
    );
    return order;
  }

  @override
  Future<void> markHandedOverBySeller(
    OrderModel order, {
    String? chatId,
  }) async {
    await _ordersRef.doc(order.id).update(<String, dynamic>{
      'sellerHandedOver': true,
      'status': order.buyerReceived
          ? DealOrderStatus.completed.name
          : DealOrderStatus.handedOver.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _sendOrderAlert(
      recipientUid: order.buyerId,
      senderUid: order.sellerId,
      title: 'Item Handed Over: ${order.listingTitle}',
      body:
          '${order.sellerName} marked this item as handed over. Confirm once received.',
      route: chatId != null && chatId.isNotEmpty ? '/chat/$chatId' : '/history',
    );
  }

  @override
  Future<void> confirmReceivedByBuyer(
    OrderModel order, {
    String? chatId,
  }) async {
    final batch = _firestore.batch();
    batch.update(_ordersRef.doc(order.id), <String, dynamic>{
      'buyerReceived': true,
      'status': DealOrderStatus.completed.name,
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('listings').doc(order.listingId), {
      'status': ListingStatus.sold.name,
    });
    await batch.commit();

    await _sendOrderAlert(
      recipientUid: order.sellerId,
      senderUid: order.buyerId,
      title: 'Item Received: ${order.listingTitle}',
      body:
          '${order.buyerName} confirmed item receipt. You can now rate your deal peer.',
      route: chatId != null && chatId.isNotEmpty ? '/chat/$chatId' : '/history',
    );
  }

  @override
  Future<void> cancelReservation(OrderModel order, {String? chatId}) async {
    final batch = _firestore.batch();
    batch.update(_ordersRef.doc(order.id), <String, dynamic>{
      'status': DealOrderStatus.cancelled.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('listings').doc(order.listingId), {
      'status': ListingStatus.active.name,
      'reservedBuyerId': '',
    });
    await batch.commit();

    await _sendOrderAlert(
      recipientUid: order.buyerId,
      senderUid: order.sellerId,
      title: 'Reservation Cancelled: ${order.listingTitle}',
      body:
          '${order.sellerName} released the reservation on "${order.listingTitle}".',
      route: chatId != null && chatId.isNotEmpty ? '/chat/$chatId' : '/history',
    );
  }

  @override
  void dispose() {}
}
