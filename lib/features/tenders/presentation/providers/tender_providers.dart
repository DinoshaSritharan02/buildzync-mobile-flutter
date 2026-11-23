import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../data/repositories/fake_tender_repository.dart';
import '../../data/repositories/i_tender_repository.dart';
import '../../data/repositories/tender_repository_impl.dart';
import '../../domain/models/project_tender.dart';
import '../../domain/models/tender_invitation.dart';

/// Provider checking whether Tender operations run in mock mode.
final isMockTendersEnabledProvider = Provider<bool>((ref) {
  return ref.watch(isMockAuthEnabledProvider);
});

/// Shared in-memory fake repository for Tenders & Tracking.
final fakeTenderRepositoryProvider = Provider<FakeTenderRepository>((ref) {
  return FakeTenderRepository(seedInitialData: true);
});

/// Tender Repository Provider.
final tenderRepositoryProvider = Provider<ITenderRepository>((ref) {
  final isMock = ref.watch(isMockTendersEnabledProvider);
  if (isMock) {
    return ref.watch(fakeTenderRepositoryProvider);
  }
  final dio = ref.watch(dioProvider);
  return TenderRepositoryImpl(dio);
});

/// Riverpod 3 Notifier managing Tender Tracking by projectId.
class TenderTrackingNotifier
    extends Notifier<AsyncValue<ProjectTender?>> {
  final String projectId;

  TenderTrackingNotifier(this.projectId);

  @override
  AsyncValue<ProjectTender?> build() {
    final repository = ref.read(tenderRepositoryProvider);
    if (repository is FakeTenderRepository) {
      final syncData = repository.getTenderByProjectIdSync(projectId);
      if (syncData != null) {
        return AsyncValue.data(syncData);
      }
    }
    _loadTender();
    return const AsyncValue.loading();
  }

  Future<void> _loadTender() async {
    final repository = ref.read(tenderRepositoryProvider);
    try {
      final tender = await repository.getTenderByProjectId(projectId);
      if (!ref.mounted) return;
      state = AsyncValue.data(tender);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadTender();
  }

  Future<bool> issueAddendum(String notes) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      final updated = await repository.issueAddendum(
        tenderId: currentTender.id,
        notes: notes,
      );
      if (!ref.mounted) return true;
      state = AsyncValue.data(updated);
      return true;
    } catch (e, st) {
      if (!ref.mounted) return false;
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> cancelInvitation(String invitationId, String reason) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      final updated = await repository.cancelInvitation(
        tenderId: currentTender.id,
        invitationId: invitationId,
        reason: reason,
      );
      if (!ref.mounted) return true;
      state = AsyncValue.data(updated);
      return true;
    } catch (e, st) {
      if (!ref.mounted) return false;
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> cancelTender(String reason) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      final updated = await repository.cancelTender(
        tenderId: currentTender.id,
        reason: reason,
      );
      if (!ref.mounted) return true;
      state = AsyncValue.data(updated);
      return true;
    } catch (e, st) {
      if (!ref.mounted) return false;
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final tenderTrackingProvider = NotifierProvider.family<
    TenderTrackingNotifier, AsyncValue<ProjectTender?>, String>(
  (projectId) => TenderTrackingNotifier(projectId),
);

/// State model for OWN-SCR-013 Tender Composer.
class TenderComposerState {
  final Set<String> selectedContractorIds;
  final Set<String> selectedAttachmentIds;
  final bool isSubmitting;
  final String? errorMessage;
  final String? validationWarning;

  const TenderComposerState({
    this.selectedContractorIds = const {},
    this.selectedAttachmentIds = const {},
    this.isSubmitting = false,
    this.errorMessage,
    this.validationWarning,
  });

  bool get canSendTender =>
      selectedContractorIds.length >= 2 && selectedContractorIds.length <= 3;

  int get selectedContractorsCount => selectedContractorIds.length;

  TenderComposerState copyWith({
    Set<String>? selectedContractorIds,
    Set<String>? selectedAttachmentIds,
    bool? isSubmitting,
    String? errorMessage,
    String? validationWarning,
    bool clearError = false,
  }) {
    return TenderComposerState(
      selectedContractorIds:
          selectedContractorIds ?? this.selectedContractorIds,
      selectedAttachmentIds:
          selectedAttachmentIds ?? this.selectedAttachmentIds,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      validationWarning: validationWarning ?? this.validationWarning,
    );
  }
}

/// Riverpod 3 Notifier for Tender Composer (OWN-SCR-013).
class TenderComposerNotifier extends Notifier<TenderComposerState> {
  @override
  TenderComposerState build() => const TenderComposerState();

  void initFromDraft(ProjectDraft draft) {
    // By default, select all available project attachments for convenience
    final allAttIds = draft.attachments.map((a) => a.id).toSet();
    state = state.copyWith(
      selectedAttachmentIds: allAttIds,
      clearError: true,
    );
  }

  void toggleContractorSelection(String contractorId) {
    final updated = Set<String>.from(state.selectedContractorIds);
    String? warning;

    if (updated.contains(contractorId)) {
      updated.remove(contractorId);
      if (updated.length < 2) {
        warning = 'Competitive tender requires at least 2 distinct contractors.';
      }
    } else {
      if (updated.length >= 3) {
        // Enforce maximum 3 contractors
        state = state.copyWith(
          errorMessage: 'Maximum 3 contractors allowed for private tender.',
        );
        return;
      }
      updated.add(contractorId);
      if (updated.length < 2) {
        warning = 'Select 1 more contractor to reach the 2-firm minimum.';
      }
    }

    state = state.copyWith(
      selectedContractorIds: updated,
      validationWarning: warning,
      clearError: true,
    );
  }

  void toggleAttachmentSelection(String attachmentId) {
    final updated = Set<String>.from(state.selectedAttachmentIds);
    if (updated.contains(attachmentId)) {
      updated.remove(attachmentId);
    } else {
      updated.add(attachmentId);
    }
    state = state.copyWith(selectedAttachmentIds: updated, clearError: true);
  }

  Future<ProjectTender?> sendTenderInvitations({
    required ProjectDraft draft,
  }) async {
    if (!state.canSendTender) {
      state = state.copyWith(
        errorMessage: 'Select between 2 and 3 contractors before sending.',
      );
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    final repository = ref.read(tenderRepositoryProvider);
    final contractorRepo = ref.read(contractorRepositoryProvider);

    try {
      final now = DateTime.now();
      final tenderId = 'tender_${now.millisecondsSinceEpoch}';

      final invitations = <TenderInvitation>[];
      for (final cid in state.selectedContractorIds) {
        final contractor = await contractorRepo.getContractorById(cid);
        invitations.add(
          TenderInvitation(
            id: 'inv_${now.millisecondsSinceEpoch}_$cid',
            tenderId: tenderId,
            projectId: draft.id,
            contractorId: cid,
            contractorName:
                contractor?.companyName ?? 'CIDA Registered Contractor',
            contractorLogo: contractor?.logoAsset ??
                'assets/images/phase1/contractor_logo.png',
            contractorGrade: contractor?.cidaGrade ?? 'CIDA C2',
            status: TenderInvitationStatus.invited,
            invitedAt: now,
            addendumVersionAcknowledged: 1,
          ),
        );
      }

      final sharedAttNames = draft.attachments
          .where((a) => state.selectedAttachmentIds.contains(a.id))
          .map((a) => a.name)
          .toList();

      final newTender = ProjectTender(
        id: tenderId,
        projectId: draft.id,
        projectTitle: draft.title,
        projectDistrict: draft.district,
        isDirect: false,
        roundReference: 'Round 1 — Private Competitive Tender',
        status: 'INVITATIONS_SENT',
        addendumVersion: 1,
        targetBudgetDisclosed: draft.targetBudgetDisclosed,
        sharedAttachmentIds: state.selectedAttachmentIds.toList(),
        sharedAttachmentNames: sharedAttNames,
        invitations: invitations,
        createdAt: now,
        updatedAt: now,
      );

      final result = await repository.createTender(newTender);
      if (!ref.mounted) return result;
      state = state.copyWith(isSubmitting: false);

      // Refresh tender tracking provider
      ref.read(tenderTrackingProvider(draft.id).notifier).refresh();
      return result;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to dispatch tender invitations: $e',
      );
      return null;
    }
  }
}

final tenderComposerProvider =
    NotifierProvider<TenderComposerNotifier, TenderComposerState>(
  TenderComposerNotifier.new,
);

/// Riverpod 3 Notifier for Direct Contractor Intake (OWN-SCR-008).
class DirectIntakeState {
  final String? selectedDraftId;
  final Set<String> selectedAttachmentIds;
  final bool isSubmitting;
  final String? errorMessage;

  const DirectIntakeState({
    this.selectedDraftId,
    this.selectedAttachmentIds = const {},
    this.isSubmitting = false,
    this.errorMessage,
  });

  DirectIntakeState copyWith({
    String? selectedDraftId,
    Set<String>? selectedAttachmentIds,
    bool? isSubmitting,
    String? errorMessage,
    bool clearDraft = false,
    bool clearError = false,
  }) {
    return DirectIntakeState(
      selectedDraftId:
          clearDraft ? null : (selectedDraftId ?? this.selectedDraftId),
      selectedAttachmentIds:
          selectedAttachmentIds ?? this.selectedAttachmentIds,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DirectIntakeNotifier extends Notifier<DirectIntakeState> {
  @override
  DirectIntakeState build() => const DirectIntakeState();

  void selectDraft(ProjectDraft draft) {
    state = state.copyWith(
      selectedDraftId: draft.id,
      selectedAttachmentIds: draft.attachments.map((a) => a.id).toSet(),
      clearError: true,
    );
  }

  void deselectDraft() {
    state = state.copyWith(clearDraft: true, clearError: true);
  }

  void toggleAttachmentSelection(String attachmentId) {
    final updated = Set<String>.from(state.selectedAttachmentIds);
    if (updated.contains(attachmentId)) {
      updated.remove(attachmentId);
    } else {
      updated.add(attachmentId);
    }
    state = state.copyWith(selectedAttachmentIds: updated, clearError: true);
  }

  Future<ProjectTender?> dispatchDirectQuotationRequest({
    required ProjectDraft draft,
    required String contractorId,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final repository = ref.read(tenderRepositoryProvider);
    final contractorRepo = ref.read(contractorRepositoryProvider);

    try {
      final now = DateTime.now();
      final tenderId = 'direct_tender_${now.millisecondsSinceEpoch}';
      final contractor = await contractorRepo.getContractorById(contractorId);

      // Exactly ONE recipient contractor for direct RFQ
      final singleInvitation = TenderInvitation(
        id: 'direct_inv_${now.millisecondsSinceEpoch}',
        tenderId: tenderId,
        projectId: draft.id,
        contractorId: contractorId,
        contractorName: contractor?.companyName ?? 'Direct Contractor',
        contractorLogo: contractor?.logoAsset ??
            'assets/images/phase1/contractor_logo.png',
        contractorGrade: contractor?.cidaGrade ?? 'CIDA C1',
        status: TenderInvitationStatus.invited,
        invitedAt: now,
        addendumVersionAcknowledged: 1,
      );

      final sharedAttNames = draft.attachments
          .where((a) => state.selectedAttachmentIds.contains(a.id))
          .map((a) => a.name)
          .toList();

      final directTender = ProjectTender(
        id: tenderId,
        projectId: draft.id,
        projectTitle: draft.title,
        projectDistrict: draft.district,
        isDirect: true,
        roundReference: 'Direct Quotation Request',
        status: 'INVITATIONS_SENT',
        addendumVersion: 1,
        targetBudgetDisclosed: draft.targetBudgetDisclosed,
        sharedAttachmentIds: state.selectedAttachmentIds.toList(),
        sharedAttachmentNames: sharedAttNames,
        invitations: [singleInvitation],
        createdAt: now,
        updatedAt: now,
      );

      final result = await repository.createTender(directTender);
      if (!ref.mounted) return result;
      state = state.copyWith(isSubmitting: false);

      // Refresh tender tracking provider
      ref.read(tenderTrackingProvider(draft.id).notifier).refresh();
      return result;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Failed to send direct quote request: $e',
      );
      return null;
    }
  }
}

final directIntakeProvider =
    NotifierProvider<DirectIntakeNotifier, DirectIntakeState>(
  DirectIntakeNotifier.new,
);
