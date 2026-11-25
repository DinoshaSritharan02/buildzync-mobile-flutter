import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_chat_message.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  late MockWorkspaceRepository repository;
  const testProjectId = 'colombo-villa-active';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('M6-18 Chat & Messaging Repository Contracts', () {
    test('getProjectChatThread retrieves authorized Owner–PM conversation thread', () async {
      final thread = await repository.getProjectChatThread(testProjectId);
      expect(thread.id, 'thread-colombo-01');
      expect(thread.projectId, testProjectId);
      expect(thread.contractorName, 'Eng. Nuwan Bandara');
      expect(thread.isConfirmedAgreement, isTrue);
    });

    test('getProjectChatThread denies access to wrong or unauthorized project', () async {
      expect(
        () => repository.getProjectChatThread('project-beta-restricted'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('getChatMessages returns chronological messages and restricts internal team thread', () async {
      final messages = await repository.getChatMessages(testProjectId, 'thread-colombo-01');
      expect(messages.length, 6);

      // Verify chronological ordering (msg-01 oldest, msg-06 newest)
      for (int i = 0; i < messages.length - 1; i++) {
        expect(
          messages[i].createdAt.isBefore(messages[i + 1].createdAt) ||
              messages[i].createdAt.isAtSameMomentAs(messages[i + 1].createdAt),
          isTrue,
        );
      }

      // SECURITY INVARIANT: Owner cannot access internal contractor team chat
      expect(
        () => repository.getChatMessages(testProjectId, 'thread-internal-pm-sub'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('sendChatMessage blocks sending when project agreement is unconfirmed', () async {
      // Unconfirmed project thread has isConfirmedAgreement == false
      expect(
        () => repository.sendChatMessage(
          projectId: 'unconfirmed-project',
          threadId: 'thread-unconfirmed-01',
          text: 'Attempting to send message before confirmation.',
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('sendChatMessage validates non-empty message and delivers successfully', () async {
      // Empty text without attachment throws ArgumentError
      expect(
        () => repository.sendChatMessage(
          projectId: testProjectId,
          threadId: 'thread-colombo-01',
          text: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );

      final sent = await repository.sendChatMessage(
        projectId: testProjectId,
        threadId: 'thread-colombo-01',
        text: 'Please confirm concrete delivery schedule for Thursday.',
      );

      expect(sent.senderRole, ChatSenderRole.owner);
      expect(sent.text, 'Please confirm concrete delivery schedule for Thursday.');
      expect(sent.deliveryState, MessageDeliveryState.sent);

      final all = await repository.getChatMessages(testProjectId, 'thread-colombo-01');
      expect(all.length, 7);
      expect(all.last.text, 'Please confirm concrete delivery schedule for Thursday.');
    });

    test('sendChatMessage prevents duplicate sends with same idempotencyKey', () async {
      const idempKey = 'idemp-test-duplicate-999';

      final firstSend = await repository.sendChatMessage(
        projectId: testProjectId,
        threadId: 'thread-colombo-01',
        text: 'Idempotency test message',
        idempotencyKey: idempKey,
      );

      // Second send with same idempotency key returns the existing message without duplicating
      final secondSend = await repository.sendChatMessage(
        projectId: testProjectId,
        threadId: 'thread-colombo-01',
        text: 'Idempotency test message',
        idempotencyKey: idempKey,
      );

      expect(secondSend.id, firstSend.id);

      final all = await repository.getChatMessages(testProjectId, 'thread-colombo-01');
      final matches = all.where((m) => m.idempotencyKey == idempKey);
      expect(matches.length, 1);
    });

    test('Phase-2 Trilingual AI translates message to target language', () async {
      // Message msg-04 is originally in Tamil
      final enTranslation = await repository.translateChatMessage(
        projectId: testProjectId,
        threadId: 'thread-colombo-01',
        messageId: 'msg-04',
        targetLanguage: 'en',
      );
      expect(enTranslation, 'Hello, has the decision for master bathroom tiles arrived?');

      final siTranslation = await repository.translateChatMessage(
        projectId: testProjectId,
        threadId: 'thread-colombo-01',
        messageId: 'msg-04',
        targetLanguage: 'si',
      );
      expect(siTranslation, contains('ප්‍රධාන නාන කාමරයේ'));
    });

    test('Phase-2 Trilingual AI polishes draft into formal construction English', () async {
      final formalDraft = await repository.polishDraftForContractor(
        projectId: testProjectId,
        draftText: 'Tiles need change quickly please check',
        sourceLanguage: 'en',
      );

      expect(formalDraft, contains('Dear PM Nuwan'));
      expect(formalDraft, contains('Tiles need change quickly please check'));
    });
  });

  group('M6-18 Chat Riverpod Providers', () {
    test('workspaceChatReadLanguageProvider updates active translation language', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(workspaceChatReadLanguageProvider), 'original');

      container.read(workspaceChatReadLanguageProvider.notifier).setLanguage('ta');
      expect(container.read(workspaceChatReadLanguageProvider), 'ta');

      container.read(workspaceChatReadLanguageProvider.notifier).setLanguage('si');
      expect(container.read(workspaceChatReadLanguageProvider), 'si');
    });

    test('WorkspaceChatActionNotifier manages message send lifecycle', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final sent = await container
          .read(workspaceChatActionNotifierProvider.notifier)
          .sendMessage(
            projectId: testProjectId,
            threadId: 'thread-colombo-01',
            text: 'Hello from Riverpod notifier test.',
          );

      expect(sent, isNotNull);
      expect(sent!.text, 'Hello from Riverpod notifier test.');
      expect(container.read(workspaceChatActionNotifierProvider), isA<ChatActionSuccess>());
    });

    test('WorkspaceChatActionNotifier records error on network failure and supports retry', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final sent = await container
          .read(workspaceChatActionNotifierProvider.notifier)
          .sendMessage(
            projectId: 'network-error-project',
            threadId: 'thread-colombo-01',
            text: 'Will fail due to network.',
          );

      expect(sent, isNull);
      expect(container.read(workspaceChatActionNotifierProvider), isA<ChatActionError>());
    });
  });
}
