import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/word_filter.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/domain/auth_providers.dart';
import '../../map/domain/map_providers.dart';
import '../domain/conversation.dart';
import '../domain/message.dart';
import '../domain/messaging_providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (WordFilter.containsBannedContent(text)) {
      AppSnackbar.error(context, 'Please remove inappropriate language.');
      return;
    }

    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid == null) return;

    _messageController.clear();

    final result =
        await ref.read(messagingRepositoryProvider).sendMessage(
              conversationId: widget.conversationId,
              senderId: uid,
              text: text,
            );

    result.fold(
      (failure) {
        if (mounted) AppSnackbar.error(context, failure.message);
      },
      (_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 80,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      },
    );
  }

  void _showNotMyMatchDialog(Conversation conversation) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Not your match?',
          style: GoogleFonts.caveat(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppColors.warmBrown,
          ),
        ),
        content: Text(
          "That's okay! Would you like to keep your note on the map so "
          'someone else can find you, or remove it?',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _dismissConnection(conversation, deletePost: false);
            },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Keep Note'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _dismissConnection(conversation, deletePost: true);
            },
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Remove Note'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _dismissConnection(
    Conversation conversation, {
    required bool deletePost,
  }) async {
    final result =
        await ref.read(messagingRepositoryProvider).dismissConnection(
              conversationId: conversation.id,
              postId: conversation.postId,
              deletePost: deletePost,
            );

    if (!mounted) return;

    result.fold(
      (failure) => AppSnackbar.error(context, failure.message),
      (_) {
        final message = deletePost
            ? 'Note removed. Good luck out there!'
            : 'Note reactivated. Someone else might be your match!';
        AppSnackbar.success(context, message);
        context.go('/conversations');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync =
        ref.watch(messagesProvider(widget.conversationId));
    final conversationAsync =
        ref.watch(conversationDetailProvider(widget.conversationId));
    final currentUserId = ref.watch(authStateProvider).valueOrNull?.uid;

    // Check if this conversation has been dismissed
    final isDismissed =
        conversationAsync.valueOrNull?.isDismissed ?? false;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        title: Text(isDismissed ? 'Connection (Closed)' : 'Connection'),
        actions: [
          if (!isDismissed)
            PopupMenuButton<String>(
              itemBuilder: (context) {
                final items = <PopupMenuEntry<String>>[
                  const PopupMenuItem(
                    value: 'block',
                    child: Text(AppStrings.blockUser),
                  ),
                  const PopupMenuItem(
                    value: 'report',
                    child: Text(AppStrings.reportContent),
                  ),
                ];

                // Show "Not my match" only to post author
                final conversation = conversationAsync.valueOrNull;
                if (conversation != null && currentUserId != null) {
                  final postAsync =
                      ref.read(postDetailProvider(conversation.postId));
                  final post = postAsync.valueOrNull;
                  if (post != null && post.authorId == currentUserId) {
                    items.insert(
                      0,
                      const PopupMenuItem(
                        value: 'not_my_match',
                        child: Text('Not My Match'),
                      ),
                    );
                    items.insert(1, const PopupMenuDivider());
                  }
                }

                return items;
              },
              onSelected: (value) {
                if (value == 'not_my_match') {
                  final conversation = conversationAsync.valueOrNull;
                  if (conversation != null) {
                    _showNotMyMatchDialog(conversation);
                  }
                } else {
                  AppSnackbar.show(context, 'Action submitted.');
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Dismissed banner
          if (isDismissed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: AppColors.surfaceVariant,
              child: Text(
                'This connection has been closed.',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          // Messages list
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(48),
                      child: Text(
                        'Say hello! This is the start of your connection.',
                        style: GoogleFonts.caveat(
                          fontSize: 22,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.senderId == currentUserId;
                    return _MessageBubble(message: message, isMe: isMe);
                  },
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.warmBrown),
              ),
              error: (_, _) => Center(child: Text(AppStrings.genericError)),
            ),
          ),

          // Message input (hidden if dismissed)
          if (!isDismissed)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.cardShadow,
                    blurRadius: 4,
                    offset: const Offset(0, -1),
                  ),
                ],
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 8,
                top: 8,
                bottom: MediaQuery.of(context).padding.bottom + 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      maxLines: 3,
                      minLines: 1,
                      decoration: InputDecoration(
                        hintText: AppStrings.typeMessage,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: AppColors.parchment,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sendMessage,
                    icon: const Icon(Icons.send_rounded),
                    color: AppColors.terracotta,
                    style: IconButton.styleFrom(
                      backgroundColor:
                          AppColors.terracotta.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final Message message;
  final bool isMe;

  const _MessageBubble({
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat.jm();
    final bgColor = isMe ? AppColors.stickyYellow : AppColors.surface;
    final alignment =
        isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: isMe
                    ? const Radius.circular(16)
                    : const Radius.circular(4),
                bottomRight: isMe
                    ? const Radius.circular(4)
                    : const Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              message.text,
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              timeFormat.format(message.createdAt),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
