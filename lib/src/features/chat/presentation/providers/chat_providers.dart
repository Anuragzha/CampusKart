import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_kart/src/core/services/firebase_runtime.dart';
import 'package:campus_kart/src/features/auth/presentation/providers/auth_providers.dart';
import 'package:campus_kart/src/features/chat/data/chat_model.dart';
import 'package:campus_kart/src/features/chat/data/chat_repository.dart';
import 'package:campus_kart/src/features/chat/data/message_model.dart';

// ── Repository provider ───────────────────────────────────────────────────

final _sharedMockChatRepo = MockChatRepository();

/// Provides the active [ChatRepository] singleton:
/// uses [FirestoreChatRepository] in live Firebase mode and [MockChatRepository]
/// in offline demo / widget test mode.
final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isFirebaseReady && !isDemo) {
    return FirestoreChatRepository();
  }
  return _sharedMockChatRepo;
});

/// Controls whether sending a message in mock mode triggers a simulated peer reply.
final simulatePeerReplyProvider = StateProvider<bool>((ref) => true);

// ── Stream providers ──────────────────────────────────────────────────────

/// Streams all chat threads for the active user.
final inboxStreamProvider = StreamProvider.autoDispose<List<ChatModel>>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  final uid = isDemo
      ? ref.watch(activeUserIdProvider)
      : ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);

  final repo = ref.watch(chatRepositoryProvider);
  return repo.getChats(uid);
});

/// Streams metadata for a single chat thread identified by [chatId].
final chatDetailProvider = StreamProvider.autoDispose.family<ChatModel?, String>((
  ref,
  chatId,
) {
  final repo = ref.watch(chatRepositoryProvider);
  return repo.watchChatById(chatId);
});

/// Streams all messages for a specific chat, identified by [chatId].
final chatStreamProvider = StreamProvider.autoDispose
    .family<List<MessageModel>, String>((ref, chatId) {
      final repo = ref.watch(chatRepositoryProvider);
      return repo.getMessages(chatId);
    });

// ── Derived providers ─────────────────────────────────────────────────────

/// Total unread message count across all chats for the current user.
final totalUnreadCountProvider = Provider.autoDispose<int>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  final uid = isDemo
      ? ref.watch(activeUserIdProvider)
      : ref.watch(currentUserIdProvider);
  if (uid == null) return 0;

  final chatsAsync = ref.watch(inboxStreamProvider);
  return chatsAsync.when(
    data: (chats) =>
        chats.fold(0, (sum, chat) => sum + chat.unreadCountFor(uid)),
    loading: () => 0,
    error: (e, st) => 0,
  );
});
