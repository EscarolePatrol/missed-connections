import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/messaging_repository.dart';
import '../domain/conversation.dart';
import '../domain/message.dart';

final messagingRepositoryProvider = Provider<MessagingRepository>((ref) {
  return MessagingRepository();
});

final conversationsProvider =
    StreamProvider.family<List<Conversation>, String>((ref, userId) {
  return ref.watch(messagingRepositoryProvider).getConversations(userId);
});

final messagesProvider =
    StreamProvider.family<List<Message>, String>((ref, conversationId) {
  return ref.watch(messagingRepositoryProvider).getMessages(conversationId);
});

final conversationDetailProvider =
    FutureProvider.family<Conversation?, String>((ref, conversationId) {
  return ref.watch(messagingRepositoryProvider).getConversation(conversationId);
});
