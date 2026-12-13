import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/utils/formatters.dart';
import 'package:campus_kart/src/core/utils/responsive.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/chat/presentation/providers/chat_providers.dart';
import 'package:campus_kart/src/features/listings/presentation/widgets/listing_card.dart';

class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  String _selectedTab = 'All'; // 'All', 'Buying', 'Selling'
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRelativeTime(DateTime timestamp) =>
      AppFormatters.relativeTime(timestamp);

  @override
  Widget build(BuildContext context) {
    final activeUid = ref.watch(activeUserIdProvider);
    final chatsAsync = ref.watch(inboxStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        shape: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        title: const Text(
          'Chats',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: ResponsiveContainer(
        maxWidth: 760,
        child: chatsAsync.when(
          data: (allChats) {
            final buyingUnread = allChats
                .where((c) => c.buyerId == activeUid)
                .fold(0, (s, c) => s + c.unreadCountFor(activeUid));
            final sellingUnread = allChats
                .where((c) => c.sellerId == activeUid)
                .fold(0, (s, c) => s + c.unreadCountFor(activeUid));
            final totalUnread = buyingUnread + sellingUnread;

            final filteredThreads = allChats.where((thread) {
              final isBuying = thread.buyerId == activeUid;
              final isSelling = thread.sellerId == activeUid;

              if (_selectedTab == 'Buying' && !isBuying) return false;
              if (_selectedTab == 'Selling' && !isSelling) return false;

              if (_searchQuery.isNotEmpty) {
                final q = _searchQuery.toLowerCase();
                final peerName = thread.otherName(activeUid).toLowerCase();
                return peerName.contains(q) ||
                    thread.listingTitle.toLowerCase().contains(q) ||
                    thread.lastMessage.toLowerCase().contains(q);
              }
              return true;
            }).toList();

            return Column(
              children: [
                // ── Search & Filter Header ───────────────────────────────
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 13.5,
                          ),
                          onChanged: (val) =>
                              setState(() => _searchQuery = val.trim()),
                          decoration: InputDecoration(
                            hintText: 'Search by student, item, or message...',
                            hintStyle: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: Color(0xFF64748B),
                              size: 20,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _FilterTab(
                            label: 'All',
                            unreadCount: totalUnread,
                            selected: _selectedTab == 'All',
                            onTap: () => setState(() => _selectedTab = 'All'),
                          ),
                          const SizedBox(width: 8),
                          _FilterTab(
                            label: 'Buying',
                            unreadCount: buyingUnread,
                            selected: _selectedTab == 'Buying',
                            onTap: () =>
                                setState(() => _selectedTab = 'Buying'),
                          ),
                          const SizedBox(width: 8),
                          _FilterTab(
                            label: 'Selling',
                            unreadCount: sellingUnread,
                            selected: _selectedTab == 'Selling',
                            onTap: () =>
                                setState(() => _selectedTab = 'Selling'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                // ── Chat Threads List ────────────────────────────────────
                Expanded(
                  child: filteredThreads.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 44,
                                  color: Color(0xFF94A3B8),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No chats matching "$_searchQuery"'
                                      : 'No conversations in $_selectedTab yet',
                                  style: const TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Open any listing and tap Message Seller to start negotiating.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: filteredThreads.length,
                          separatorBuilder: (context, index) => const Divider(
                            height: 1,
                            indent: 72,
                            endIndent: 16,
                            color: Color(0xFFF1F5F9),
                          ),
                          itemBuilder: (context, index) {
                            final thread = filteredThreads[index];
                            return _ChatThreadTile(
                              thread: thread,
                              activeUid: activeUid,
                              relativeTime: _formatRelativeTime(
                                thread.lastTimestamp,
                              ),
                              onTap: () async {
                                await ref
                                    .read(chatRepositoryProvider)
                                    .markAsRead(
                                      chatId: thread.chatId,
                                      uid: activeUid,
                                    );
                                if (context.mounted) {
                                  context.push('/chat/${thread.chatId}');
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 32,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Unable to load chats',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$err',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatThreadTile extends StatelessWidget {
  const _ChatThreadTile({
    required this.thread,
    required this.activeUid,
    required this.relativeTime,
    required this.onTap,
  });

  final ChatModel thread;
  final String activeUid;
  final String relativeTime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isBuying = thread.buyerId == activeUid;
    final peerName = thread.otherName(activeUid);
    final unread = thread.unreadCountFor(activeUid);

    return Material(
      color: unread > 0 ? const Color(0xFFF8FAFC) : Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isBuying
                    ? AppColors.primarySurface
                    : const Color(0xFFECFDF5),
                child: Text(
                  peerName.isNotEmpty ? peerName[0].toUpperCase() : 'S',
                  style: TextStyle(
                    color: isBuying
                        ? AppColors.primary
                        : const Color(0xFF059669),
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isBuying
                                ? AppColors.buyingBadgeBg
                                : AppColors.sellingBadgeBg,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            isBuying ? 'Buying' : 'Selling',
                            style: TextStyle(
                              color: isBuying
                                  ? AppColors.buyingBadgeText
                                  : AppColors.sellingBadgeText,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (thread.listingTitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${thread.listingTitle} • ${formatInr(thread.listingPrice)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      thread.lastMessage.isNotEmpty
                          ? thread.lastMessage
                          : 'Tap to start messaging ${peerName.split(' ').first}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: unread > 0
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF64748B),
                        fontSize: 12.5,
                        fontStyle: thread.lastMessage.isEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                        fontWeight: unread > 0
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    relativeTime,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (unread > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const Icon(
                      Icons.done_all_rounded,
                      size: 15,
                      color: AppColors.primary,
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

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.unreadCount,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int unreadCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF0F172A)
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF475569),
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
