import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../../projects/data/services/project_file_upload_service.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../workspace/presentation/providers/workspace_providers.dart';
import '../../data/repositories/i_tender_repository.dart';
import '../../data/repositories/tender_repository_impl.dart';
import '../../domain/models/project_tender.dart';
import '../../domain/models/tender_invitation.dart';

/// Production HTTP Tender Repository Provider.
final tenderRepositoryProvider = Provider<ITenderRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return TenderRepositoryImpl(dio);
});

final projectFileUploadServiceProvider = Provider<ProjectFileUploadService>((
  ref,
) {
  return ProjectFileUploadService(ref.watch(dioProvider));
});

/// Riverpod 3 AsyncNotifier listing all Owner Tenders (both Direct Requests & Competitive Tenders).
class OwnerTendersNotifier extends AsyncNotifier<List<ProjectTender>> {
  @override
  Future<List<ProjectTender>> build() async {
    final repository = ref.watch(tenderRepositoryProvider);
    final tenders = await repository.getTenders();
    return tenders.where((t) => !t.isExpired).toList();
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      state = const AsyncValue.loading();
    }
    try {
      final repository = ref.read(tenderRepositoryProvider);
      final tenders = await repository.getTenders();
      if (!ref.mounted) return;
      state = AsyncValue.data(tenders.where((t) => !t.isExpired).toList());
    } catch (e, st) {
      if (!ref.mounted) return;
      if (!silent || !state.hasValue) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  void removeExpired() {
    final current = state.value;
    if (current == null) return;
    final active = current.where((t) => !t.isExpired).toList();
    if (active.length != current.length) {
      state = AsyncValue.data(active);
    }
  }
}

final ownerTendersListProvider =
    AsyncNotifierProvider<OwnerTendersNotifier, List<ProjectTender>>(
      OwnerTendersNotifier.new,
    );

/// Riverpod 3 Notifier managing Tender Tracking by projectId.
class TenderTrackingNotifier extends Notifier<AsyncValue<ProjectTender?>> {
  final String projectId;

  TenderTrackingNotifier(this.projectId);

  @override
  AsyncValue<ProjectTender?> build() {
    _loadTender();
    return const AsyncValue.loading();
  }

  Future<void> _loadTender({bool silent = false}) async {
    final repository = ref.read(tenderRepositoryProvider);
    try {
      final tender = await repository.getTenderByProjectId(projectId);
      if (!ref.mounted) return;
      if (tender != null && tender.isExpired) {
        state = const AsyncValue.data(null);
        ref.read(ownerTendersListProvider.notifier).removeExpired();
        return;
      }
      state = AsyncValue.data(tender);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (!silent || !state.hasValue) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      state = const AsyncValue.loading();
    }
    await _loadTender(silent: silent);
  }

  Future<bool> issueAddendum(String notes) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      await repository.issueAddendum(tenderId: currentTender.id, notes: notes);
      final refreshed = await repository.getTenderByProjectId(projectId);
      if (!ref.mounted) return true;
      if (refreshed != null) {
        state = AsyncValue.data(refreshed);
      }
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = AsyncValue.data(currentTender);
      return false;
    }
  }

  Future<bool> cancelInvitation(String invitationId, String reason) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      await repository.cancelInvitation(
        tenderId: currentTender.id,
        invitationId: invitationId,
        reason: reason,
      );
      final refreshed = await repository.getTenderByProjectId(projectId);
      if (!ref.mounted) return true;
      if (refreshed != null) {
        state = AsyncValue.data(refreshed);
      }
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = AsyncValue.data(currentTender);
      return false;
    }
  }

  Future<bool> cancelTender(String reason) async {
    final currentTender = state.value;
    if (currentTender == null) return false;

    final repository = ref.read(tenderRepositoryProvider);
    try {
      await repository.cancelTender(tenderId: currentTender.id, reason: reason);
      final refreshed = await repository.getTenderByProjectId(projectId);
      if (!ref.mounted) return true;
      if (refreshed != null) {
        state = AsyncValue.data(refreshed);
      }
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = AsyncValue.data(currentTender);
      return false;
    }
  }
}

final tenderTrackingProvider =
    NotifierProvider.family<
      TenderTrackingNotifier,
      AsyncValue<ProjectTender?>,
      String
    >((projectId) => TenderTrackingNotifier(projectId));

/// State model for OWN-SCR-013 Tender Composer.
class TenderComposerState {
  final Set<String> selectedContractorIds;
  final Set<String> selectedAttachmentIds;
  final int submissionDeadlineDays;
  final int awardWindowDays;
  final bool isSubmitting;
  final String? errorMessage;
  final String? validationWarning;

  const TenderComposerState({
    this.selectedContractorIds = const {},
    this.selectedAttachmentIds = const {},
    this.submissionDeadlineDays = 5,
    this.awardWindowDays = 10,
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
    int? submissionDeadlineDays,
    int? awardWindowDays,
    bool? isSubmitting,
    String? errorMessage,
    String? validationWarning,
    bool clearError = false,
    bool clearWarning = false,
  }) {
    return TenderComposerState(
      selectedContractorIds:
          selectedContractorIds ?? this.selectedContractorIds,
      selectedAttachmentIds:
          selectedAttachmentIds ?? this.selectedAttachmentIds,
      submissionDeadlineDays:
          submissionDeadlineDays ?? this.submissionDeadlineDays,
      awardWindowDays: awardWindowDays ?? this.awardWindowDays,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      validationWarning: clearWarning
          ? null
          : (validationWarning ?? this.validationWarning),
    );
  }
}

/// Riverpod 3 Notifier for Tender Composer (OWN-SCR-013).
class TenderComposerNotifier extends Notifier<TenderComposerState> {
  @override
  TenderComposerState build() => const TenderComposerState();

  void setSubmissionDeadlineDays(int days) {
    state = state.copyWith(submissionDeadlineDays: days);
  }

  void setAwardWindowDays(int days) {
    state = state.copyWith(awardWindowDays: days);
  }

  void initFromDraft(ProjectDraft draft) {
    // By default, select all available project attachments for convenience
    final allAttIds = draft.attachments.map((a) => a.id).toSet();
    state = state.copyWith(
      selectedAttachmentIds: allAttIds,
      clearError: true,
      clearWarning: state.canSendTender,
    );
  }

  void toggleContractorSelection(String contractorId) {
    final updated = Set<String>.from(state.selectedContractorIds);
    String? warning;

    if (updated.contains(contractorId)) {
      updated.remove(contractorId);
      if (updated.length < 2) {
        warning =
            'Competitive tender requires at least 2 distinct contractors.';
      }
    } else {
      if (updated.length >= 3) {
        // Enforce maximum 3 contractors
        state = state.copyWith(
          errorMessage: 'Maximum 3 contractors allowed for private tender.',
          clearWarning: true,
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
      clearWarning: warning == null,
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
    final draftRepo = ref.read(projectDraftRepositoryProvider);

    try {
      // Ensure the project draft is persisted on the backend before issuing invitations
      final persistedDraft = await draftRepo.saveDraft(draft);
      ref.read(ownerDraftsListProvider.notifier).refresh();
      if (persistedDraft.scopeDescription.trim().length < 10) {
        throw StateError(
          'Add at least 10 characters to the tender description.',
        );
      }
      // Persist the written scope description under category 'ScopeDescription'
      // so the backend renders it inline in the contractor's Project Brief panel
      // without cluttering the Shared Drawings & Documents list.
      await ref
          .read(projectFileUploadServiceProvider)
          .uploadDescription(
            projectId: persistedDraft.id,
            description: persistedDraft.scopeDescription,
          );
      final now = DateTime.now();
      final tenderId = 'tender_${now.millisecondsSinceEpoch}';

      final invitations = <TenderInvitation>[];
      for (final cid in state.selectedContractorIds) {
        dynamic contractor;
        try {
          contractor = await contractorRepo.getContractorById(cid);
        } catch (_) {
          // Non-blocking: backend createTender only requires contractorOrgIds.
        }
        invitations.add(
          TenderInvitation(
            id: 'inv_${now.millisecondsSinceEpoch}_$cid',
            tenderId: tenderId,
            projectId: persistedDraft.id,
            contractorId: cid,
            contractorName:
                contractor?.companyName ?? 'CIDA Registered Contractor',
            contractorLogo:
                contractor?.logoAsset ??
                'assets/images/phase1/contractor_logo.png',
            contractorGrade: contractor?.cidaGrade ?? 'CIDA C2',
            status: TenderInvitationStatus.invited,
            invitedAt: now,
            addendumVersionAcknowledged: 1,
          ),
        );
      }

      final sharedAttachments = persistedDraft.attachments
          .where(
            (a) =>
                state.selectedAttachmentIds.isEmpty ||
                state.selectedAttachmentIds.contains(a.id),
          )
          .toList();
      final sharedAttNames = sharedAttachments.map((a) => a.name).toList();

      final newTender = ProjectTender(
        id: tenderId,
        projectId: persistedDraft.id,
        projectTitle: persistedDraft.title,
        projectDistrict: persistedDraft.district,
        isDirect: false,
        roundReference: 'Round 1 — Private Competitive Tender',
        status: 'INVITATIONS_SENT',
        addendumVersion: 1,
        targetBudgetDisclosed: false,
        submissionDeadlineDays: state.submissionDeadlineDays,
        awardWindowDays: state.awardWindowDays,
        submissionDeadlineAt: now.add(
          Duration(days: state.submissionDeadlineDays),
        ),
        awardClosesAt: now.add(Duration(days: state.awardWindowDays)),
        sharedAttachmentIds: sharedAttachments.map((a) => a.id).toList(),
        sharedAttachmentNames: sharedAttNames,
        invitations: invitations,
        createdAt: now,
        updatedAt: now,
      );

      final result = await repository.createTender(newTender);
      if (!ref.mounted) return result;
      state = state.copyWith(isSubmitting: false);

      // Refresh tender tracking & My Projects lists immediately
      ref.read(tenderTrackingProvider(result.projectId).notifier).refresh();
      ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
      ref.read(ownerDraftsListProvider.notifier).refresh();
      ref.invalidate(ownerProjectsProvider);
      return result;
    } catch (e) {
      if (!ref.mounted) return null;
      final errorText = _formatTenderSendError(e);
      state = state.copyWith(isSubmitting: false, errorMessage: errorText);
      return null;
    }
  }

  String _formatTenderSendError(Object e) {
    if (e is StateError) {
      return e.message.toString();
    }
    if (e is DioException && e.response?.data is Map) {
      final map = e.response!.data as Map;
      final detail = map['detail']?.toString().trim();
      if (detail != null && detail.isNotEmpty) return detail;
      final code = map['code']?.toString().trim().toLowerCase();
      final mapped = _mapTenderProblemCode(code);
      if (mapped != null) return mapped;
    }
    final unwrapped = unwrapBuildZyncError(e);
    if (unwrapped is ApiException) {
      final mapped = _mapTenderProblemCode(
        unwrapped.problemDetails.code?.toLowerCase(),
      );
      if (mapped != null) return mapped;
    }
    if (unwrapped is UnauthorizedException) {
      return 'Your session has expired. Please sign in as a Project Owner to send tender invitations.';
    }
    if (unwrapped is ForbiddenException) {
      return 'Only a signed-in Project Owner can send tender invitations.';
    }
    if (unwrapped is ConflictException &&
        unwrapped.message.trim().toLowerCase() == 'conflict') {
      return 'This project is no longer a draft or one of the selected contractors was already invited.';
    }
    return formatBuildZyncErrorMessage(
      e,
      fallback: 'Could not send tender. Please try again.',
    );
  }

  String? _mapTenderProblemCode(String? code) {
    switch (code) {
      case 'unauthenticated':
        return 'Your session has expired. Please sign in as a Project Owner to send tender invitations.';
      case 'wrong-role':
        return 'Only a signed-in Project Owner can send tender invitations.';
      case 'not-draft':
        return 'Tender invitations can only be sent for a draft project.';
      case 'duplicate-firm':
        return 'One or more selected contractors already have an invitation for this project.';
      case 'firm-ineligible':
        return 'One or more selected contractors are not currently eligible for tendering.';
      case 'firm-count-rejected':
        return 'Select between 2 and 3 distinct contractors for a competitive tender.';
      case 'not-found':
      case 'not-owner':
      case 'firm-not-found':
        return 'The project or a selected contractor could not be found.';
      case 'precondition-malformed':
      case 'stale-version':
        return 'Draft version was out of date. Please tap Send again to refresh and submit.';
      case 'invalid-metadata':
        return 'Please check your project title, district, location, and deadline details.';
      default:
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
      selectedDraftId: clearDraft
          ? null
          : (selectedDraftId ?? this.selectedDraftId),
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
    final draftRepo = ref.read(projectDraftRepositoryProvider);

    try {
      // 1. Ensure project draft exists on the backend server before issuing invitations
      ProjectDraft activeDraft = draft;
      final isUnsaved =
          activeDraft.id.isEmpty ||
          activeDraft.id == 'new' ||
          activeDraft.id.startsWith('draft_');
      if (isUnsaved) {
        activeDraft = await draftRepo.saveDraft(activeDraft);
        ref.read(ownerDraftsListProvider.notifier).refresh();
      }

      if (activeDraft.id.isEmpty ||
          activeDraft.id == 'new' ||
          activeDraft.id.startsWith('draft_')) {
        throw StateError('The project could not be saved. Please try again.');
      }
      if (activeDraft.status.toUpperCase() != 'DRAFT') {
        throw StateError(
          'Select a draft project before requesting a quotation.',
        );
      }

      if (activeDraft.scopeDescription.trim().length < 10) {
        throw StateError(
          'Add work scope requirements in the project draft before requesting a quotation.',
        );
      }
      // Persist the written scope description under category 'ScopeDescription'
      // so the backend renders it inline in the contractor's Project Brief panel.
      // A direct request must not be dispatched unless its brief has been
      // persisted. Otherwise the contractor receives an incomplete request.
      await ref
          .read(projectFileUploadServiceProvider)
          .uploadDescription(
            projectId: activeDraft.id,
            description: activeDraft.scopeDescription,
          );
      final now = DateTime.now();
      final tenderId = 'direct_tender_${now.millisecondsSinceEpoch}';
      final contractor = await contractorRepo.getContractorById(contractorId);
      if (contractor == null ||
          contractor.id.trim().isEmpty ||
          !contractor.isVerified) {
        throw StateError(
          'This contractor is not available for a direct quotation.',
        );
      }

      // Exactly ONE recipient contractor for direct RFQ
      final singleInvitation = TenderInvitation(
        id: 'direct_inv_${now.millisecondsSinceEpoch}',
        tenderId: tenderId,
        projectId: activeDraft.id,
        contractorId: contractor.id.trim(),
        contractorName: contractor.companyName,
        contractorLogo: contractor.logoAsset,
        contractorGrade: contractor.cidaGrade,
        status: TenderInvitationStatus.invited,
        invitedAt: now,
        addendumVersionAcknowledged: 1,
      );

      final selectedAttachments = state.selectedDraftId == activeDraft.id
          ? activeDraft.attachments
              .where((a) => state.selectedAttachmentIds.contains(a.id))
              .toList()
          : activeDraft.attachments;
      final sharedAttachments = selectedAttachments;
      final sharedAttNames = sharedAttachments.map((a) => a.name).toList();

      final directTender = ProjectTender(
        id: tenderId,
        projectId: activeDraft.id,
        projectTitle: activeDraft.title,
        projectDistrict: activeDraft.district,
        isDirect: true,
        roundReference: 'Direct Quotation Request',
        status: 'INVITATIONS_SENT',
        addendumVersion: 1,
        targetBudgetDisclosed: false,
        submissionDeadlineDays: 5,
        awardWindowDays: 10,
        submissionDeadlineAt: now.add(const Duration(days: 5)),
        awardClosesAt: now.add(const Duration(days: 10)),
        sharedAttachmentIds: sharedAttachments.map((a) => a.id).toList(),
        sharedAttachmentNames: sharedAttNames,
        invitations: [singleInvitation],
        createdAt: now,
        updatedAt: now,
      );

      final result = await repository.createTender(directTender);
      if (!ref.mounted) return result;
      state = state.copyWith(isSubmitting: false);

      // Refresh tender tracking & My Projects lists immediately
      ref.read(tenderTrackingProvider(result.projectId).notifier).refresh();
      ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
      ref.read(ownerDraftsListProvider.notifier).refresh();
      ref.invalidate(ownerProjectsProvider);
      return result;
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _directRequestErrorMessage(e),
      );
      return null;
    }
  }
}

String _directRequestErrorMessage(Object error) {
  String? code;
  if (error is ApiException) {
    code = error.problemDetails.code;
  } else if (error is DioException && error.response?.data is Map) {
    code = (error.response!.data as Map)['code']?.toString();
  }
  switch (code) {
    case 'duplicate-firm':
      return 'This contractor has already been invited to the project.';
    case 'firm-ineligible':
    case 'not-found':
      return 'This contractor is no longer available. Choose another contractor.';
    case 'not-draft':
      return 'This project is no longer a draft. Select a draft project.';
    case 'invalid-metadata':
      return 'Check the project details and try again.';
    case 'firm-count-rejected':
      return 'A direct quotation request needs exactly one contractor.';
  }
  if (error is StateError) return error.message.toString();
  return formatBuildZyncErrorMessage(
    error,
    fallback: 'Could not send the quotation request. Please try again.',
  );
}

final directIntakeProvider =
    NotifierProvider<DirectIntakeNotifier, DirectIntakeState>(
      DirectIntakeNotifier.new,
    );
