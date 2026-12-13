import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/core/widgets/widgets.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/chat/data/message_model.dart';
import 'package:campus_kart/src/features/chat/presentation/providers/chat_providers.dart';
import 'package:campus_kart/src/features/chat/presentation/widgets/smart_reply_chips.dart';
import 'package:campus_kart/src/features/listings/data/ai_service.dart';
import 'package:campus_kart/src/features/listings/data/listing_model.dart';
import 'package:campus_kart/src/features/listings/presentation/providers/listing_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/listing_card.dart';
import 'package:campus_kart/src/features/orders/data/order_model.dart';
import 'package:campus_kart/src/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_kart/src/features/orders/presentation/widgets/rate_peer_dialog.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.chatId});

  final String? chatId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _lastSeenSyncSignature = '';
  bool _isUpdatingOrder = false;

  String get _effectiveChatId => widget.chatId ?? '';

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({
    String? customText,
    bool isAiSuggested = false,
  }) async {
    final text = (customText ?? _messageController.text).trim();
    if (text.isEmpty || _effectiveChatId.isEmpty) return;

    if (customText == null) {
      _messageController.clear();
    }

    final activeUid = ref.read(activeUserIdProvider);
    final simulateReply = ref.read(simulatePeerReplyProvider);

    await ref.read(chatRepositoryProvider).sendMessage(
          chatId: _effectiveChatId,
          message: MessageModel(
            messageId: '',
            senderId: activeUid,
            text: text,
            timestamp: DateTime.now(),
            isAiSuggested: isAiSuggested,
          ),
          simulatePeerReply: simulateReply,
        );

    _scrollToBottom();
  }

  Future<void> _showAiSummary(
    ChatModel chat,
    List<MessageModel> messages,
    String activeUid,
  ) async {
    final payload = messages
        .map(
          (m) => {
            'sender': m.senderId == activeUid
                ? 'You'
                : chat.otherName(activeUid),
            'text': m.text,
          },
        )
        .toList();

    final summary = await AiService.summarizeChat(
      itemTitle: chat.listingTitle.isNotEmpty ? chat.listingTitle : 'Item',
      messages: payload,
      listingPriceInr: chat.listingPrice > 0 ? chat.listingPrice : null,
    );

    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.summarize_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Deal Summary (CampusKart AI)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  summary.summary,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF334155),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                if (summary.agreedPriceInr != null)
                  _SummaryInfoRow(
                    icon: Icons.currency_rupee_rounded,
                    label: 'Target Price',
                    value: formatInr(summary.agreedPriceInr!),
                  ),
                if (summary.suggestedMeetupSpot != null) ...[
                  const SizedBox(height: 8),
                  _SummaryInfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Suggested Meetup',
                    value: summary.suggestedMeetupSpot!,
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatMsgTime(DateTime time) {
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final min = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final activeUid = ref.watch(activeUserIdProvider);
    final chatAsync = ref.watch(chatDetailProvider(_effectiveChatId));
    final messagesAsync = ref.watch(chatStreamProvider(_effectiveChatId));
    final simulateReply = ref.watch(simulatePeerReplyProvider);
    final chat = chatAsync.valueOrNull;
    final peerName = chat?.otherName(activeUid) ?? 'Campus Student';
    final peerInitial = peerName.isNotEmpty ? peerName[0].toUpperCase() : 'S';
    final isSeller = chat != null && chat.sellerId == activeUid;
    final itemTitle = (chat?.listingTitle.isNotEmpty ?? false)
        ? chat!.listingTitle
        : 'Campus Item';
    final itemPrice = (chat != null && chat.listingPrice > 0)
        ? chat.listingPrice
        : 500.0;
    final messages = messagesAsync.valueOrNull ?? const <MessageModel>[];
    final latestMsgText = messages.isNotEmpty
        ? messages.last.text
        : 'Is this still available?';
    final viewerName =
        (ref.watch(currentUserDisplayNameProvider) ?? '').trim().isNotEmpty
        ? ref.watch(currentUserDisplayNameProvider)!.trim()
        : (chat != null
              ? (isSeller ? chat.sellerName : chat.buyerName)
              : 'Campus Peer');

    final unseenIncomingIds = messages
        .where((m) => m.senderId != activeUid && !m.isSeen)
        .map((m) => m.messageId)
        .join(',');
    final needsReadReset =
        chat != null && chat.unreadCountFor(activeUid) > 0;
    final currentSyncSignature = '$_effectiveChatId|$unseenIncomingIds|$needsReadReset';

    if (_effectiveChatId.isNotEmpty &&
        (unseenIncomingIds.isNotEmpty || needsReadReset) &&
        _lastSeenSyncSignature != currentSyncSignature) {
      _lastSeenSyncSignature = currentSyncSignature;
      final messenger = ScaffoldMessenger.of(context);
      Future.microtask(() async {
        final markedAny = await ref
            .read(chatRepositoryProvider)
            .markMessagesAsSeen(
              chatId: _effectiveChatId,
              viewerUid: activeUid,
              viewerName: viewerName,
              chat: chat,
            );
        if (markedAny && mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('Messages from $peerName marked as seen.'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });
    }

    final listing = (chat != null && chat.listingId.isNotEmpty)
        ? ref.watch(listingByIdProvider(chat.listingId))
        : null;
    final orderAsync = (chat != null && chat.listingId.isNotEmpty)
        ? ref.watch(
            chatOrderStreamProvider((
              listingId: chat.listingId,
              buyerId: chat.buyerId,
            )),
          )
        : const AsyncValue<OrderModel?>.data(null);
    final activeOrder = orderAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/inbox');
            }
          },
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFF0F172A),
              child: Text(
                peerInitial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          peerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: Color(0xFF059669),
                      ),
                    ],
                  ),
                  Text(
                    chat?.meetupSpot.isNotEmpty == true
                        ? 'BUEST • ${chat!.meetupSpot}'
                        : 'Verified BUEST Student',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (chat != null)
            IconButton(
              tooltip: 'AI Deal Summary',
              icon: const Icon(
                Icons.summarize_outlined,
                color: Color(0xFF0F172A),
                size: 20,
              ),
              onPressed: () => _showAiSummary(chat, messages, activeUid),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF0F172A)),
            onSelected: (val) {
              if (val == 'toggle_reply') {
                ref.read(simulatePeerReplyProvider.notifier).state =
                    !simulateReply;
              }
            },
            itemBuilder: (ctx) => [
              CheckedPopupMenuItem<String>(
                value: 'toggle_reply',
                checked: simulateReply,
                child: const Text(
                  'Simulate peer auto-reply',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 820,
        child: Column(
          children: [
            // ── Listing Context Strip ──────────────────────────────────
            if (chat != null && chat.listingId.isNotEmpty)
              InkWell(
                onTap: () => context.push('/listing/${chat.listingId}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: chat.listingPhotoUrl.isNotEmpty
                            ? SmartListingImage(
                                source: chat.listingPhotoUrl,
                                fit: BoxFit.cover,
                                errorWidget: const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                  color: Color(0xFF64748B),
                                ),
                              )
                            : const Icon(
                                Icons.inventory_2_outlined,
                                size: 18,
                                color: Color(0xFF64748B),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              itemTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              formatInr(itemPrice),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'View Item',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),

            if (chat != null && chat.listingId.isNotEmpty)
              _ChatOrderTrackerCard(
                chat: chat,
                listing: listing,
                order: activeOrder,
                isSeller: isSeller,
                activeUid: activeUid,
                isBusy: _isUpdatingOrder,
                onReserve: () async {
                  if (listing == null || _isUpdatingOrder) return;
                  setState(() => _isUpdatingOrder = true);
                  try {
                    await ref
                        .read(orderRepositoryProvider)
                        .reserveListingForBuyer(
                          listing: listing,
                          buyerId: chat.buyerId,
                          buyerName: chat.buyerName,
                          chatId: chat.chatId,
                        );
                  } finally {
                    if (mounted) setState(() => _isUpdatingOrder = false);
                  }
                },
                onMarkHandedOver: () async {
                  if (activeOrder == null || _isUpdatingOrder) return;
                  setState(() => _isUpdatingOrder = true);
                  try {
                    await ref
                        .read(orderRepositoryProvider)
                        .markHandedOverBySeller(
                          activeOrder,
                          chatId: chat.chatId,
                        );
                  } finally {
                    if (mounted) setState(() => _isUpdatingOrder = false);
                  }
                },
                onConfirmReceived: () async {
                  if (activeOrder == null || _isUpdatingOrder) return;
                  setState(() => _isUpdatingOrder = true);
                  try {
                    await ref
                        .read(orderRepositoryProvider)
                        .confirmReceivedByBuyer(
                          activeOrder,
                          chatId: chat.chatId,
                        );
                  } finally {
                    if (mounted) setState(() => _isUpdatingOrder = false);
                  }
                },
                onCancelReserve: () async {
                  if (activeOrder == null || _isUpdatingOrder) return;
                  setState(() => _isUpdatingOrder = true);
                  try {
                    await ref
                        .read(orderRepositoryProvider)
                        .cancelReservation(activeOrder, chatId: chat.chatId);
                  } finally {
                    if (mounted) setState(() => _isUpdatingOrder = false);
                  }
                },
                onRatePeer: () {
                  if (activeOrder == null) return;
                  showRatePeerDialog(
                    context: context,
                    ref: ref,
                    order: activeOrder,
                    currentUid: activeUid,
                  );
                },
              ),

            // ── Messages Stream ────────────────────────────────────────
            Expanded(
              child: messagesAsync.when(
                data: (msgs) {
                  if (msgs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Text(
                          'No messages yet. Write a message below or tap a smart reply to message $peerName.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: msgs.length,
                    itemBuilder: (context, index) => _MessageBubble(
                      message: msgs[index],
                      isSent: msgs[index].senderId == activeUid,
                      senderLabel: msgs[index].senderId == activeUid
                          ? 'You (${isSeller ? "Seller" : "Buyer"})'
                          : '$peerName (${isSeller ? "Buyer" : "Seller"})',
                      formattedTime: _formatMsgTime(msgs[index].timestamp),
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Failed to load messages: $err')),
              ),
            ),

            // ── Smart Reply Chips ──────────────────────────────────────
            SmartReplyChips(
              itemTitle: itemTitle,
              itemPrice: itemPrice,
              lastMessage: latestMsgText,
              isSeller: isSeller,
              onReplySelected: (reply) =>
                  _sendMessage(customText: reply, isAiSuggested: true),
            ),
            const SizedBox(height: 6),

            // ── Input Composer ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          onSubmitted: (_) => _sendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Write a message (no phone numbers)...',
                            hintStyle: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13.5,
                            ),
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _sendMessage(),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F172A),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isSent,
    required this.senderLabel,
    required this.formattedTime,
  });

  final MessageModel message;
  final bool isSent;
  final String senderLabel;
  final String formattedTime;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isSent
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: isSent
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 3, left: 4, right: 4),
                child: Text(
                  senderLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isSent
                        ? AppColors.primaryDark
                        : const Color(0xFF475569),
                  ),
                ),
              ),
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.72,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSent ? const Color(0xFF0F172A) : Colors.white,
                  border: isSent
                      ? null
                      : Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(isSent ? 14 : 3),
                    bottomRight: Radius.circular(isSent ? 3 : 14),
                  ),
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                    color: isSent ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.isAiSuggested) ...[
                    const Icon(
                      Icons.auto_awesome_outlined,
                      size: 11,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 3),
                    const Text(
                      'Smart reply • ',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  Text(
                    formattedTime,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (isSent) ...[
                    const SizedBox(width: 5),
                    Icon(
                      message.isSeen
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 13,
                      color: message.isSeen
                          ? AppColors.primary
                          : const Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      message.isSeen ? 'Seen' : 'Sent',
                      style: TextStyle(
                        color: message.isSeen
                            ? AppColors.primary
                            : const Color(0xFF94A3B8),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatOrderTrackerCard extends StatelessWidget {
  const _ChatOrderTrackerCard({
    required this.chat,
    required this.listing,
    required this.order,
    required this.isSeller,
    required this.activeUid,
    required this.isBusy,
    required this.onReserve,
    required this.onMarkHandedOver,
    required this.onConfirmReceived,
    required this.onCancelReserve,
    required this.onRatePeer,
  });

  final ChatModel chat;
  final ListingModel? listing;
  final OrderModel? order;
  final bool isSeller;
  final String activeUid;
  final bool isBusy;
  final VoidCallback onReserve;
  final VoidCallback onMarkHandedOver;
  final VoidCallback onConfirmReceived;
  final VoidCallback onCancelReserve;
  final VoidCallback onRatePeer;

  @override
  Widget build(BuildContext context) {
    final currentOrder = order;
    final reservedOther =
        listing != null &&
        listing!.status == ListingStatus.reserved &&
        listing!.reservedBuyerId.isNotEmpty &&
        listing!.reservedBuyerId != chat.buyerId;

    if (reservedOther) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: const Color(0xFFF8FAFC),
        child: const Text(
          'This item is currently reserved with another student.',
          style: TextStyle(
            fontSize: 11.5,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    if (currentOrder == null || currentOrder.status == DealOrderStatus.cancelled) {
      if (!isSeller || listing == null || listing!.status != ListingStatus.active) {
        return const SizedBox.shrink();
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: const BoxDecoration(
          color: Color(0xFFEFF6FF),
          border: Border(bottom: BorderSide(color: Color(0xFFBFDBFE))),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.bookmark_add_outlined,
              size: 17,
              color: AppColors.primaryDark,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ready to lock meetup with ${chat.buyerName}?',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            FilledButton(
              onPressed: isBusy ? null : onReserve,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Reserve for ${chat.buyerName.split(' ').first}',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }

    final isBuyer = currentOrder.buyerId == activeUid;
    final canRate =
        currentOrder.status == DealOrderStatus.completed &&
        (isBuyer ? !currentOrder.buyerRatedSeller : !currentOrder.sellerRatedBuyer);
    final alreadyRated =
        currentOrder.status == DealOrderStatus.completed &&
        (isBuyer ? currentOrder.buyerRatedSeller : currentOrder.sellerRatedBuyer);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: currentOrder.status == DealOrderStatus.completed
            ? const Color(0xFFECFDF5)
            : const Color(0xFFFFFBEB),
        border: Border(
          bottom: BorderSide(
            color: currentOrder.status == DealOrderStatus.completed
                ? const Color(0xFFA7F3D0)
                : const Color(0xFFFDE68A),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            currentOrder.status == DealOrderStatus.completed
                ? Icons.verified_rounded
                : Icons.handshake_outlined,
            size: 18,
            color: currentOrder.status == DealOrderStatus.completed
                ? const Color(0xFF047857)
                : const Color(0xFF92400E),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  switch (currentOrder.status) {
                    DealOrderStatus.reserved =>
                      'Reserved between ${currentOrder.buyerName} & ${currentOrder.sellerName}',
                    DealOrderStatus.handedOver =>
                      'Seller marked handed over • Awaiting buyer receipt',
                    DealOrderStatus.completed =>
                      'Item Received • Deal Completed',
                    DealOrderStatus.cancelled => 'Reservation cancelled',
                  },
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: currentOrder.status == DealOrderStatus.completed
                        ? const Color(0xFF065F46)
                        : const Color(0xFF92400E),
                  ),
                ),
                if (alreadyRated)
                  const Text(
                    'Rating submitted',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF047857),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          if (isSeller && currentOrder.status == DealOrderStatus.reserved) ...[
            TextButton(
              onPressed: isBusy ? null : onCancelReserve,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Release', style: TextStyle(fontSize: 11.5)),
            ),
            const SizedBox(width: 4),
            FilledButton(
              onPressed: isBusy ? null : onMarkHandedOver,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Handed Over',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
          if (isBuyer &&
              (currentOrder.status == DealOrderStatus.reserved ||
                  currentOrder.status == DealOrderStatus.handedOver))
            FilledButton(
              onPressed: isBusy ? null : onConfirmReceived,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Confirm Received',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          if (canRate)
            FilledButton.icon(
              onPressed: onRatePeer,
              icon: const Icon(Icons.star_rounded, size: 14),
              label: Text(
                'Rate ${isBuyer ? 'Seller' : 'Buyer'}',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryInfoRow extends StatelessWidget {
  const _SummaryInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
