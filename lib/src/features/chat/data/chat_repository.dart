import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/chat/data/message_model.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';

// ── Abstract contract ─────────────────────────────────────────────────────

/// Repository interface for all chat / messaging operations.
abstract class ChatRepository {
  /// Stream of all chat threads for the current user [uid].
  Stream<List<ChatModel>> getChats(String uid);

  /// Stream of a single chat thread metadata by [chatId].
  Stream<ChatModel?> watchChatById(String chatId);

  /// Fetch a single chat thread once by [chatId].
  Future<ChatModel?> getChatById(String chatId);

  /// Stream of messages for a specific [chatId], ordered by timestamp.
  Stream<List<MessageModel>> getMessages(String chatId);

  /// Send a [message] to the given [chatId].
  Future<void> sendMessage({
    required String chatId,
    required MessageModel message,
    bool simulatePeerReply = false,
  });

  /// Mark all messages as read for [uid] in [chatId].
  Future<void> markAsRead({required String chatId, required String uid});

  /// Mark peer messages in [chatId] as seen by [viewerUid] and send a
  /// one-time seen alert if unseen peer messages were transitioned.
  Future<bool> markMessagesAsSeen({
    required String chatId,
    required String viewerUid,
    required String viewerName,
    ChatModel? chat,
  });

  /// Create a new chat thread. Returns the generated chatId.
  Future<String> createChat(ChatModel chat);

  /// Finds an existing thread for [listing] and [buyerId] or creates one.
  Future<String> createOrGetChat({
    required ListingModel listing,
    required String buyerId,
    String buyerName = 'Anurag Jha',
  });
}

// ── In-Memory Mock Implementation (Customer-to-Customer Messaging) ────────

class MockChatRepository implements ChatRepository {
  MockChatRepository() {
    _seedChats();
  }

  final List<ChatModel> _chats = [];
  final Map<String, List<MessageModel>> _messages = {};
  final Set<Timer> _pendingTimers = {};

  final StreamController<List<ChatModel>> _chatsController =
      StreamController<List<ChatModel>>.broadcast();
  final Map<String, StreamController<List<MessageModel>>> _messageControllers =
      {};

  void dispose() {
    for (final t in _pendingTimers) {
      t.cancel();
    }
    _pendingTimers.clear();
    _chatsController.close();
    for (final c in _messageControllers.values) {
      c.close();
    }
    _messageControllers.clear();
  }

  void _notifyChats() {
    if (!_chatsController.isClosed) {
      _chatsController.add(List.unmodifiable(_chats));
    }
  }

  void _notifyMessages(String chatId) {
    final controller = _messageControllers[chatId];
    if (controller != null && !controller.isClosed) {
      controller.add(List.unmodifiable(_messages[chatId] ?? const []));
    }
  }

  void _seedChats() {
    final now = DateTime.now();

    _chats.addAll([
      ChatModel(
        chatId: 'chat-calc-aarav',
        buyerId: 'current-user',
        sellerId: 'seller-1',
        listingId: 'calc-fx991ex',
        listingTitle: 'Casio fx-991EX Classwiz Scientific Calculator',
        listingPrice: 950,
        listingPhotoUrl:
            'https://images.unsplash.com/photo-1587145820266-a5951ee6f620?w=400&q=80',
        buyerName: 'Anurag Jha',
        sellerName: 'Aarav Sharma',
        meetupSpot: 'Central Library',
        lastMessage:
            'Yes, original slide cover is included. Can meet at Central Library at 4 PM.',
        lastTimestamp: now.subtract(const Duration(minutes: 14)),
        unreadCounts: const {'current-user': 1, 'seller-1': 0},
      ),
      ChatModel(
        chatId: 'chat-macbook-priya',
        buyerId: 'seller-2',
        sellerId: 'current-user',
        listingId: 'macbook-m1',
        listingTitle: 'MacBook Air M1 (Space Grey, 8GB/256GB, Box & Bill)',
        listingPrice: 46000,
        listingPhotoUrl:
            'https://images.unsplash.com/photo-1611186871348-b1ce696e52c9?w=400&q=80',
        buyerName: 'Priya Verma',
        sellerName: 'Anurag Jha',
        meetupSpot: 'CSE Block Atrium',
        lastMessage:
            'Can we check the battery cycle count at CSE Block Atrium tomorrow?',
        lastTimestamp: now.subtract(const Duration(hours: 2)),
        unreadCounts: const {'current-user': 2, 'seller-2': 0},
      ),
      ChatModel(
        chatId: 'chat-cycle-rohan',
        buyerId: 'current-user',
        sellerId: 'seller-3',
        listingId: 'hero-cycle',
        listingTitle: 'Hero Sprint Pro 26T Campus Bicycle with Lock',
        listingPrice: 4600,
        listingPhotoUrl:
            'https://images.unsplash.com/photo-1485965120184-e220f721d03e?w=400&q=80',
        buyerName: 'Anurag Jha',
        sellerName: 'Rohan Thakur',
        meetupSpot: 'Block A Hostel Gate',
        lastMessage:
            'Brakes were serviced last week. Let me know when you want a test ride.',
        lastTimestamp: now.subtract(const Duration(hours: 8)),
        unreadCounts: const {'current-user': 0, 'seller-3': 0},
      ),
      ChatModel(
        chatId: 'chat-physics-kabir',
        buyerId: 'seller-5',
        sellerId: 'current-user',
        listingId: 'physics-book',
        listingTitle: 'Engineering Physics - Halliday & Resnick (10th Ed.)',
        listingPrice: 350,
        listingPhotoUrl:
            'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=400&q=80',
        buyerName: 'Kabir Mehta',
        sellerName: 'Anurag Jha',
        meetupSpot: 'Cafeteria Block',
        lastMessage:
            'I can pick it up near Cafeteria Block after the 2 PM lecture.',
        lastTimestamp: now.subtract(const Duration(days: 1)),
        unreadCounts: const {'current-user': 0, 'seller-5': 0},
      ),
    ]);

    _messages['chat-calc-aarav'] = [
      MessageModel(
        messageId: 'm1',
        senderId: 'current-user',
        text: 'Hi Aarav, is the Casio fx-991EX still available?',
        timestamp: now.subtract(const Duration(minutes: 32)),
        isAiSuggested: false,
      ),
      MessageModel(
        messageId: 'm2',
        senderId: 'seller-1',
        text: 'Yes it is! Works cleanly in exam mode.',
        timestamp: now.subtract(const Duration(minutes: 25)),
        isAiSuggested: false,
      ),
      MessageModel(
        messageId: 'm3',
        senderId: 'current-user',
        text: 'Great, does it have the slide cover? Can you do ₹900?',
        timestamp: now.subtract(const Duration(minutes: 20)),
        isAiSuggested: true,
      ),
      MessageModel(
        messageId: 'm4',
        senderId: 'seller-1',
        text:
            'Yes, original slide cover is included. Can meet at Central Library at 4 PM.',
        timestamp: now.subtract(const Duration(minutes: 14)),
        isAiSuggested: false,
      ),
    ];

    _messages['chat-macbook-priya'] = [
      MessageModel(
        messageId: 'm5',
        senderId: 'seller-2',
        text: 'Hi Anurag, interested in your MacBook Air M1.',
        timestamp: now.subtract(const Duration(hours: 3)),
        isAiSuggested: false,
      ),
      MessageModel(
        messageId: 'm6',
        senderId: 'seller-2',
        text:
            'Can we check the battery cycle count at CSE Block Atrium tomorrow?',
        timestamp: now.subtract(const Duration(hours: 2)),
        isAiSuggested: false,
      ),
    ];

    _messages['chat-cycle-rohan'] = [
      MessageModel(
        messageId: 'm7',
        senderId: 'current-user',
        text: 'Is the cycle still available near Block A?',
        timestamp: now.subtract(const Duration(hours: 9)),
        isAiSuggested: false,
      ),
      MessageModel(
        messageId: 'm8',
        senderId: 'seller-3',
        text:
            'Brakes were serviced last week. Let me know when you want a test ride.',
        timestamp: now.subtract(const Duration(hours: 8)),
        isAiSuggested: false,
      ),
    ];

    _messages['chat-physics-kabir'] = [
      MessageModel(
        messageId: 'm9',
        senderId: 'seller-5',
        text: 'Hi, I need Halliday & Resnick for Sem 2.',
        timestamp: now.subtract(const Duration(days: 1, hours: 1)),
        isAiSuggested: false,
      ),
      MessageModel(
        messageId: 'm10',
        senderId: 'current-user',
        text: 'Sure, ₹350 and available today on campus.',
        timestamp: now.subtract(const Duration(days: 1, minutes: 30)),
        isAiSuggested: true,
      ),
      MessageModel(
        messageId: 'm11',
        senderId: 'seller-5',
        text: 'I can pick it up near Cafeteria Block after the 2 PM lecture.',
        timestamp: now.subtract(const Duration(days: 1)),
        isAiSuggested: false,
      ),
    ];
  }

  List<ChatModel> _filterAndSortForUser(String uid) {
    final list = _chats
        .where((c) => c.buyerId == uid || c.sellerId == uid)
        .toList();
    list.sort((a, b) => b.lastTimestamp.compareTo(a.lastTimestamp));
    return list;
  }

  @override
  Stream<List<ChatModel>> getChats(String uid) {
    return Stream.value(
      _filterAndSortForUser(uid),
    ).concatWith(_chatsController.stream.map((_) => _filterAndSortForUser(uid)));
  }

  @override
  Future<ChatModel?> getChatById(String chatId) async {
    for (final c in _chats) {
      if (c.chatId == chatId) return c;
    }
    return null;
  }

  @override
  Stream<ChatModel?> watchChatById(String chatId) {
    return Stream.value(
      _chats.where((c) => c.chatId == chatId).firstOrNull,
    ).concatWith(
      _chatsController.stream.map(
        (list) => list.where((c) => c.chatId == chatId).firstOrNull,
      ),
    );
  }

  @override
  Stream<List<MessageModel>> getMessages(String chatId) {
    final controller = _messageControllers.putIfAbsent(
      chatId,
      () => StreamController<List<MessageModel>>.broadcast(),
    );
    final initial = List<MessageModel>.unmodifiable(
      _messages[chatId] ?? const [],
    );
    return Stream.value(initial).concatWith(controller.stream);
  }

  @override
  Future<void> sendMessage({
    required String chatId,
    required MessageModel message,
    bool simulatePeerReply = false,
  }) async {
    final list = _messages.putIfAbsent(chatId, () => []);
    final savedMsg = message.messageId.isEmpty
        ? message.copyWith(
            messageId: 'msg-${DateTime.now().microsecondsSinceEpoch}',
          )
        : message;
    list.add(savedMsg);
    _notifyMessages(chatId);

    final idx = _chats.indexWhere((c) => c.chatId == chatId);
    if (idx != -1) {
      final chat = _chats[idx];
      final otherId = chat.otherUid(savedMsg.senderId);
      final updatedUnreads = Map<String, int>.from(chat.unreadCounts);
      updatedUnreads[savedMsg.senderId] = 0;
      if (otherId.isNotEmpty) {
        updatedUnreads[otherId] = (updatedUnreads[otherId] ?? 0) + 1;
      }

      _chats[idx] = chat.copyWith(
        lastMessage: savedMsg.text,
        lastTimestamp: savedMsg.timestamp,
        unreadCounts: updatedUnreads,
      );
      _notifyChats();

      if (simulatePeerReply && otherId.isNotEmpty) {
        _scheduleSimulatedReply(chatId, otherId, savedMsg.senderId, savedMsg.text, chat);
      }
    }
  }

  void _scheduleSimulatedReply(
    String chatId,
    String peerId,
    String currentUid,
    String incomingText,
    ChatModel chat,
  ) {
    late final Timer timer;
    timer = Timer(const Duration(milliseconds: 650), () {
      _pendingTimers.remove(timer);
      final replyText = _buildContextualReply(incomingText, chat);
      final reply = MessageModel(
        messageId: 'msg-reply-${DateTime.now().microsecondsSinceEpoch}',
        senderId: peerId,
        text: replyText,
        timestamp: DateTime.now(),
        isAiSuggested: false,
      );
      final list = _messages.putIfAbsent(chatId, () => []);
      list.add(reply);
      _notifyMessages(chatId);

      final idx = _chats.indexWhere((c) => c.chatId == chatId);
      if (idx != -1) {
        final currentChat = _chats[idx];
        final updatedUnreads = Map<String, int>.from(currentChat.unreadCounts);
        updatedUnreads[currentUid] = (updatedUnreads[currentUid] ?? 0) + 1;
        _chats[idx] = currentChat.copyWith(
          lastMessage: reply.text,
          lastTimestamp: reply.timestamp,
          unreadCounts: updatedUnreads,
        );
        _notifyChats();
      }
    });
    _pendingTimers.add(timer);
  }

  String _buildContextualReply(String incomingText, ChatModel chat) {
    final lower = incomingText.toLowerCase();
    final spot = chat.meetupSpot.isNotEmpty ? chat.meetupSpot : 'Central Library';
    if (lower.contains('deal proposal') || lower.contains('meetup')) {
      return 'Received your meetup request for $spot. Works for me, see you on campus.';
    }
    if (lower.contains('price') || lower.contains('₹') || lower.contains('negotiable')) {
      return 'We can review it together at $spot and agree on a fair student price.';
    }
    if (lower.contains('available')) {
      return 'Yes, still available on campus. When works best to meet near $spot?';
    }
    return 'Sounds good. Let us meet near $spot during campus hours to inspect the item.';
  }

  @override
  Future<void> markAsRead({required String chatId, required String uid}) async {
    final idx = _chats.indexWhere((c) => c.chatId == chatId);
    if (idx != -1) {
      final chat = _chats[idx];
      if ((chat.unreadCounts[uid] ?? 0) == 0) return;
      final updated = Map<String, int>.from(chat.unreadCounts);
      updated[uid] = 0;
      _chats[idx] = chat.copyWith(unreadCounts: updated);
      _notifyChats();
    }
  }

  @override
  Future<bool> markMessagesAsSeen({
    required String chatId,
    required String viewerUid,
    required String viewerName,
    ChatModel? chat,
  }) async {
    final list = _messages[chatId];
    var changed = false;
    if (list != null) {
      final now = DateTime.now();
      for (var i = 0; i < list.length; i++) {
        if (list[i].senderId != viewerUid && !list[i].isSeen) {
          list[i] = list[i].copyWith(isSeen: true, seenAt: now);
          changed = true;
        }
      }
      if (changed) {
        _notifyMessages(chatId);
      }
    }
    await markAsRead(chatId: chatId, uid: viewerUid);
    return changed;
  }

  @override
  Future<String> createChat(ChatModel chat) async {
    final newId = chat.chatId.isNotEmpty
        ? chat.chatId
        : 'chat-${DateTime.now().millisecondsSinceEpoch}';
    final saved = chat.copyWith(chatId: newId);
    _chats.insert(0, saved);
    _messages.putIfAbsent(newId, () => []);
    _notifyChats();
    return newId;
  }

  @override
  Future<String> createOrGetChat({
    required ListingModel listing,
    required String buyerId,
    String buyerName = 'BUEST Student',
  }) async {
    for (final existing in _chats) {
      if (existing.listingId == listing.id &&
          existing.buyerId == buyerId &&
          existing.sellerId == listing.sellerId) {
        return existing.chatId;
      }
    }

    final newId = 'chat-${listing.id}-$buyerId';
    final now = DateTime.now();
    final thread = ChatModel(
      chatId: newId,
      buyerId: buyerId,
      sellerId: listing.sellerId,
      listingId: listing.id,
      listingTitle: listing.title,
      listingPrice: listing.price,
      listingPhotoUrl: listing.photoUrls.isNotEmpty ? listing.photoUrls.first : '',
      buyerName: buyerName,
      sellerName: listing.sellerName,
      meetupSpot: listing.location,
      lastMessage: '',
      lastTimestamp: now,
      unreadCounts: {buyerId: 0, listing.sellerId: 0},
    );

    _chats.insert(0, thread);
    _messages[newId] = [];
    _notifyChats();
    _notifyMessages(newId);
    return newId;
  }
}

extension _ChatStreamConcat<T> on Stream<T> {
  Stream<T> concatWith(Stream<T> other) async* {
    yield* this;
    yield* other;
  }
}

// ── Firestore implementation ──────────────────────────────────────────────

class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _chatsRef =>
      _firestore.collection('chats');

  CollectionReference<Map<String, dynamic>> _messagesRef(String chatId) =>
      _chatsRef.doc(chatId).collection('messages');

  @override
  Stream<List<ChatModel>> getChats(String uid) {
    return _chatsRef
        .where('participants', arrayContains: uid)
        .orderBy('lastTimestamp', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatModel.fromDocumentSnapshot(doc))
              .toList(),
        );
  }

  @override
  Future<ChatModel?> getChatById(String chatId) async {
    final doc = await _chatsRef.doc(chatId).get();
    if (!doc.exists) return null;
    return ChatModel.fromDocumentSnapshot(doc);
  }

  @override
  Stream<ChatModel?> watchChatById(String chatId) {
    return _chatsRef
        .doc(chatId)
        .snapshots()
        .map((doc) => doc.exists ? ChatModel.fromDocumentSnapshot(doc) : null);
  }

  @override
  Stream<List<MessageModel>> getMessages(String chatId) {
    return _messagesRef(chatId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MessageModel.fromDocumentSnapshot(doc))
              .toList(),
        );
  }

  @override
  Future<void> sendMessage({
    required String chatId,
    required MessageModel message,
    bool simulatePeerReply = false,
  }) async {
    final chatRef = _chatsRef.doc(chatId);
    final chatSnap = await chatRef.get();
    String? recipientUid;
    String senderDisplayName = 'CampusKart Peer';
    String listingTitle = 'Campus Listing';
    if (chatSnap.exists) {
      final chat = ChatModel.fromDocumentSnapshot(chatSnap);
      recipientUid = chat.otherUid(message.senderId);
      senderDisplayName = message.senderId == chat.buyerId
          ? chat.buyerName
          : chat.sellerName;
      if (chat.listingTitle.isNotEmpty) {
        listingTitle = chat.listingTitle;
      }
    }

    final batch = _firestore.batch();
    final msgRef = _messagesRef(chatId).doc();
    batch.set(msgRef, message.toMap());

    final updateData = <String, dynamic>{
      'lastMessage': message.text,
      'lastTimestamp': Timestamp.fromDate(message.timestamp),
    };
    if (recipientUid != null && recipientUid.isNotEmpty) {
      updateData['unreadCounts.$recipientUid'] = FieldValue.increment(1);
    }
    batch.update(chatRef, updateData);

    await batch.commit();

    if (recipientUid != null && recipientUid.isNotEmpty) {
      final safeTitle = 'Message from $senderDisplayName';
      final rawBody = '$listingTitle: ${message.text}';
      try {
        await _firestore.collection('notifications').add({
          'recipientUid': recipientUid,
          'senderUid': message.senderId,
          'title': safeTitle.length > 120
              ? safeTitle.substring(0, 120)
              : safeTitle,
          'body': rawBody.length > 280 ? rawBody.substring(0, 280) : rawBody,
          'type': 'message',
          'route': '/chat/$chatId',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
  }

  @override
  Future<void> markAsRead({required String chatId, required String uid}) async {
    await _chatsRef.doc(chatId).update({'unreadCounts.$uid': 0});
  }

  @override
  Future<bool> markMessagesAsSeen({
    required String chatId,
    required String viewerUid,
    required String viewerName,
    ChatModel? chat,
  }) async {
    if (chatId.isEmpty || viewerUid.isEmpty) return false;

    final snap = await _messagesRef(chatId)
        .orderBy('timestamp', descending: true)
        .limit(30)
        .get();

    final unseenDocs = snap.docs.where((doc) {
      final data = doc.data();
      final senderId = data['senderId'] as String? ?? '';
      return senderId.isNotEmpty &&
          senderId != viewerUid &&
          data['isSeen'] != true;
    }).toList();

    final batch = _firestore.batch();
    for (final doc in unseenDocs) {
      batch.update(doc.reference, {
        'isSeen': true,
        'seenAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_chatsRef.doc(chatId), {'unreadCounts.$viewerUid': 0});
    await batch.commit();

    if (unseenDocs.isEmpty) return false;

    final peerUid = (chat != null && chat.otherUid(viewerUid).isNotEmpty)
        ? chat.otherUid(viewerUid)
        : (unseenDocs.first.data()['senderId'] as String? ?? '');
    if (peerUid.isNotEmpty && peerUid != viewerUid) {
      final itemTitle = (chat?.listingTitle.isNotEmpty ?? false)
          ? chat!.listingTitle
          : 'your listing';
      final safeViewer = viewerName.trim().isEmpty ? 'Campus Peer' : viewerName;
      final rawTitle = 'Message seen by $safeViewer';
      final rawBody = '$safeViewer viewed your message on "$itemTitle".';
      try {
        await _firestore.collection('notifications').add({
          'recipientUid': peerUid,
          'senderUid': viewerUid,
          'title': rawTitle.length > 120
              ? rawTitle.substring(0, 120)
              : rawTitle,
          'body': rawBody.length > 280 ? rawBody.substring(0, 280) : rawBody,
          'type': 'message',
          'route': '/chat/$chatId',
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
    return true;
  }

  @override
  Future<String> createChat(ChatModel chat) async {
    final ref = await _chatsRef.add(chat.toMap());
    return ref.id;
  }

  @override
  Future<String> createOrGetChat({
    required ListingModel listing,
    required String buyerId,
    String buyerName = 'BUEST Student',
  }) async {
    // Must filter by participants arrayContains to satisfy Firestore Security Rules
    final query = await _chatsRef
        .where('participants', arrayContains: buyerId)
        .where('listingId', isEqualTo: listing.id)
        .limit(5)
        .get();

    for (final doc in query.docs) {
      final existing = ChatModel.fromDocumentSnapshot(doc);
      if (existing.buyerId == buyerId && existing.sellerId == listing.sellerId) {
        return existing.chatId;
      }
    }

    final now = DateTime.now();
    final chatRef = await _chatsRef.add(
      ChatModel(
        chatId: '',
        buyerId: buyerId,
        sellerId: listing.sellerId,
        listingId: listing.id,
        listingTitle: listing.title,
        listingPrice: listing.price,
        listingPhotoUrl:
            listing.photoUrls.isNotEmpty ? listing.photoUrls.first : '',
        buyerName: buyerName,
        sellerName: listing.sellerName,
        meetupSpot: listing.location,
        lastMessage: '',
        lastTimestamp: now,
        unreadCounts: {buyerId: 0, listing.sellerId: 0},
      ).toMap(),
    );

    return chatRef.id;
  }
}
