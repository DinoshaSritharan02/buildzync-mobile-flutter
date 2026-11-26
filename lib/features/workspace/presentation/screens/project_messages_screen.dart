import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../domain/models/project_chat_message.dart';
import '../../domain/models/project_chat_thread.dart';
import '../providers/workspace_providers.dart';
import '../widgets/ai_chat_compose_tools.dart';
import '../widgets/ai_chat_language_filter_bar.dart';
import '../widgets/modern_photo_viewer_modal.dart';
import '../widgets/owner_chat_voice_sheet.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';
import 'access_denied_screen.dart';

/// Screen implementing OWN-SCR-030: Project Messages & Trilingual Execution AI.
/// Provides real-time messaging between Owner and Contractor PM, trilingual translation previews,
/// voice note intake, formalization assistant, and agreement confirmation lock banner.
class ProjectMessagesScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectMessagesScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<ProjectMessagesScreen> createState() => _ProjectMessagesScreenState();
}

class _ProjectMessagesScreenState extends ConsumerState<ProjectMessagesScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isPolishingDraft = false;
  List<MessageAttachment> _pendingAttachments = [];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final threadAsync = ref.watch(workspaceChatThreadProvider(widget.projectId));
    final readLanguage = ref.watch(workspaceChatReadLanguageProvider);
    final chatActionState = ref.watch(workspaceChatActionNotifierProvider);

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: BzAppBar(
        title: 'Project Messages',
        showBackButton: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(workspaceChatThreadProvider(widget.projectId));
            },
          ),
        ],
      ),
      body: threadAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Connecting to project conversation...',
        ),
        error: (err, stack) {
          if (err is ForbiddenException || err.toString().contains('Access denied')) {
            return AccessDeniedScreen(
              attemptedRoute: '/project/${widget.projectId}/actions/messages',
              denialReason: err.toString(),
              currentProjectId: widget.projectId,
            );
          }
          return WorkspaceErrorView(
            title: 'Conversation Unavailable',
            message: err.toString(),
            onRetry: () => ref.invalidate(workspaceChatThreadProvider(widget.projectId)),
          );
        },
        data: (thread) {
          final queryKey = ChatQueryKey(
            projectId: widget.projectId,
            threadId: thread.id,
          );
          final messagesAsync = ref.watch(workspaceChatMessagesProvider(queryKey));

          return Column(
            children: [
              // 1. Contractor PM Context Bar
              _buildContractorHeader(thread),

              // 2. Trilingual Read-Language Filter Bar (AiChatLanguageFilterBar)
              AiChatLanguageFilterBar(
                activeLanguage: readLanguage,
                onLanguageChanged: (lang) {
                  ref.read(workspaceChatReadLanguageProvider.notifier).setLanguage(lang);
                },
              ),
              const Divider(height: 1, color: AppTokens.borderLight),

              // 3. Agreement Confirmation Lock Banner (when isConfirmedAgreement == false)
              if (!thread.isConfirmedAgreement)
                _buildConfirmationLockBanner(),

              // 4. Message History Bubble List
              Expanded(
                child: messagesAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTokens.space16),
                      child: Text(
                        'Failed to load messages: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTokens.dangerRed, fontSize: 13),
                      ),
                    ),
                  ),
                  data: (messages) {
                    if (messages.isEmpty) {
                      return _buildEmptyChatState();
                    }
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space16,
                        vertical: AppTokens.space12,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        return _buildMessageBubble(msg, readLanguage);
                      },
                    );
                  },
                ),
              ),

              // 5. Compose Assistant Bar (AiChatComposeTools)
              if (thread.isConfirmedAgreement)
                AiChatComposeTools(
                  isEnabled: thread.isConfirmedAgreement,
                  isPolishing: _isPolishingDraft,
                  onVoiceNoteTap: () => _openVoiceNoteSheet(),
                  onFormalizeEnTap: () => _translateAndFormalizeDraft(),
                ),

              // 6. Pending attachments strip
              if (_pendingAttachments.isNotEmpty)
                _buildPendingAttachmentsStrip(),

              // 7. Message Composer Input
              _buildComposer(thread, chatActionState),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContractorHeader(ProjectChatThread thread) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppTokens.surfaceWhite,
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTokens.navyPrimary.withValues(alpha: 0.1),
            child: const Icon(Icons.person, color: AppTokens.navyPrimary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  thread.contractorName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                Text(
                  '${thread.contractorRole} · Official Channel',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppTokens.successGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTokens.radius8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 3, backgroundColor: AppTokens.successGreen),
                SizedBox(width: 4),
                Text(
                  'Authorized PM',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.successGreen,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationLockBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.space12),
      color: AppTokens.amberDark.withValues(alpha: 0.15),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, color: AppTokens.amberDark, size: 18),
          SizedBox(width: AppTokens.space8),
          Expanded(
            child: Text(
              'Messaging Locked: Formal project chat unlocks once the Owner and Contractor construction agreement is mutually confirmed.',
              style: TextStyle(
                fontSize: 11,
                color: AppTokens.navyPrimary,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 48,
              color: AppTokens.navyPrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            const Text(
              'No Messages Yet',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTokens.navyPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Send a project note or request to your Contractor Project Manager below.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ProjectChatMessage msg, String readLanguage) {
    final isOwner = msg.isFromOwner;
    final formattedTime = '${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}';

    // Trilingual translation preview lookup
    String? translationPreview;
    if (readLanguage != 'original') {
      translationPreview = msg.translations[readLanguage];
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: Column(
        crossAxisAlignment: isOwner ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender name & timestamp
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              '${msg.senderName} · $formattedTime',
              style: const TextStyle(fontSize: 10, color: AppTokens.textSecondary),
            ),
          ),

          // Main Bubble Container
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: isOwner ? AppTokens.navyPrimary : AppTokens.surfaceWhite,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(AppTokens.radius12),
                topRight: const Radius.circular(AppTokens.radius12),
                bottomLeft: Radius.circular(isOwner ? AppTokens.radius12 : 2),
                bottomRight: Radius.circular(isOwner ? 2 : AppTokens.radius12),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Verbatim original message
                Text(
                  msg.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: isOwner ? AppTokens.surfaceWhite : AppTokens.textPrimary,
                    height: 1.35,
                  ),
                ),

                // Trilingual translated preview line (if active and available)
                if (translationPreview != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isOwner
                          ? Colors.white.withValues(alpha: 0.12)
                          : AppTokens.backgroundLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Preview (${readLanguage.toUpperCase()}):',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: isOwner ? AppTokens.constructionOrange : AppTokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          translationPreview,
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: isOwner ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Attachments preview
                if (msg.attachments.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...msg.attachments.map((att) => _buildAttachmentBubble(att, isOwner)),
                ],
              ],
            ),
          ),

          // Delivery state indicator for Owner messages
          if (isOwner)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 4),
              child: _buildDeliveryStateIndicator(msg),
            ),
        ],
      ),
    );
  }

  Widget _buildAttachmentBubble(MessageAttachment att, bool isOwner) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isOwner ? Colors.white.withValues(alpha: 0.15) : AppTokens.backgroundLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: InkWell(
        onTap: () {
          if (att.isImage) {
            ModernPhotoViewerModal.show(
              context,
              imagePath: att.url,
              title: att.name,
            );
          }
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              att.isImage ? Icons.image_outlined : Icons.picture_as_pdf_outlined,
              size: 16,
              color: isOwner ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                att.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isOwner ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryStateIndicator(ProjectChatMessage msg) {
    switch (msg.deliveryState) {
      case MessageDeliveryState.sending:
        return const SizedBox(
          width: 10,
          height: 10,
          child: CircularProgressIndicator(strokeWidth: 1.5, color: AppTokens.textSecondary),
        );
      case MessageDeliveryState.sent:
        return const Icon(Icons.check, size: 12, color: AppTokens.textSecondary);
      case MessageDeliveryState.failed:
        return InkWell(
          onTap: () => _retrySend(msg),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 12, color: AppTokens.dangerRed),
              SizedBox(width: 2),
              Text('Retry', style: TextStyle(fontSize: 10, color: AppTokens.dangerRed)),
            ],
          ),
        );
      case MessageDeliveryState.read:
      case MessageDeliveryState.received:
        return const Icon(Icons.done_all, size: 12, color: AppTokens.infoBlue);
    }
  }

  Widget _buildPendingAttachmentsStrip() {
    return Container(
      color: AppTokens.surfaceWhite,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: _pendingAttachments.map((att) {
          return Chip(
            avatar: const Icon(Icons.attachment, size: 14),
            label: Text(att.name, style: const TextStyle(fontSize: 11)),
            onDeleted: () {
              setState(() {
                _pendingAttachments.remove(att);
              });
            },
            visualDensity: VisualDensity.compact,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildComposer(ProjectChatThread thread, ChatActionState actionState) {
    final isLocked = !thread.isConfirmedAgreement;
    final isSending = actionState is ChatActionSending;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: AppTokens.surfaceWhite,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Attachment icon button
            IconButton(
              icon: const Icon(Icons.attach_file, color: AppTokens.navyPrimary),
              onPressed: isLocked ? null : () => _showAttachmentPicker(),
            ),

            // Message text input
            Expanded(
              child: TextField(
                controller: _messageController,
                enabled: !isLocked,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: isLocked
                      ? 'Messaging locked until agreement confirmed'
                      : 'Type a message to contractor...',
                  hintStyle: const TextStyle(fontSize: 13, color: AppTokens.textSecondary),
                  filled: true,
                  fillColor: isLocked ? AppTokens.borderLight.withValues(alpha: 0.3) : AppTokens.backgroundLight,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send icon button
            IconButton(
              onPressed: (isLocked || isSending) ? null : () => _onSendMessage(thread),
              icon: isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppTokens.constructionOrange),
                    )
                  : const Icon(Icons.send, color: AppTokens.constructionOrange),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSendMessage(ProjectChatThread thread) async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingAttachments.isEmpty) {
      return;
    }

    final idempKey = 'idemp-${DateTime.now().millisecondsSinceEpoch}';
    final attachments = List<MessageAttachment>.from(_pendingAttachments);

    _messageController.clear();
    setState(() {
      _pendingAttachments = [];
    });

    final sent = await ref.read(workspaceChatActionNotifierProvider.notifier).sendMessage(
          projectId: widget.projectId,
          threadId: thread.id,
          text: text,
          idempotencyKey: idempKey,
          attachments: attachments.isNotEmpty ? attachments : null,
        );

    if (sent != null) {
      _scrollToBottom();
    }
  }

  Future<void> _retrySend(ProjectChatMessage msg) async {
    await ref.read(workspaceChatActionNotifierProvider.notifier).sendMessage(
          projectId: widget.projectId,
          threadId: msg.threadId,
          text: msg.text,
          idempotencyKey: msg.idempotencyKey ?? 'idemp-${msg.id}',
          attachments: msg.attachments.isNotEmpty ? msg.attachments : null,
        );
  }

  void _openVoiceNoteSheet() {
    OwnerChatVoiceSheet.show(
      context,
      onApplyDraft: (draft) {
        setState(() {
          _messageController.text = draft;
        });
      },
    );
  }

  Future<void> _translateAndFormalizeDraft() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please type draft notes first to translate/formalize.')),
      );
      return;
    }

    setState(() => _isPolishingDraft = true);
    final formalized = await ref
        .read(workspaceChatActionNotifierProvider.notifier)
        .polishDraftForContractor(
          projectId: widget.projectId,
          draftText: text,
          sourceLanguage: 'auto',
        );

    setState(() => _isPolishingDraft = false);

    if (formalized != null && mounted) {
      setState(() {
        _messageController.text = formalized;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Polished English draft inserted into composer. Please review before sending.'),
          backgroundColor: AppTokens.infoBlue,
        ),
      );
    }
  }

  void _showAttachmentPicker() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTokens.navyPrimary),
              title: const Text('Add Permitted Site Photo'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _pendingAttachments.add(
                    MessageAttachment(
                      id: 'att-${DateTime.now().millisecondsSinceEpoch}',
                      name: 'site_photo_floor.jpg',
                      fileType: 'image/jpeg',
                      fileSizeBytes: 1200000,
                      url: 'assets/images/tile_statuario.jpg',
                    ),
                  );
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: AppTokens.navyPrimary),
              title: const Text('Add Document Reference'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _pendingAttachments.add(
                    MessageAttachment(
                      id: 'att-${DateTime.now().millisecondsSinceEpoch}',
                      name: 'spec_clarification.pdf',
                      fileType: 'application/pdf',
                      fileSizeBytes: 850000,
                      url: 'https://storage.buildzync.lk/docs/clarification.pdf',
                    ),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
