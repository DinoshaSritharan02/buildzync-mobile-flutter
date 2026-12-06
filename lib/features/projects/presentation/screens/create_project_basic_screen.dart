import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../data/services/project_file_upload_service.dart';
import '../../domain/models/project_draft.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/ai_scope_writer_modal.dart';
import '../widgets/draft_step_indicator.dart';

const kSriLankanDistricts = [
  'Colombo',
  'Gampaha',
  'Kalutara',
  'Kandy',
  'Matale',
  'Nuwara Eliya',
  'Galle',
  'Matara',
  'Hambantota',
  'Jaffna',
  'Kilinochchi',
  'Mannar',
  'Vavuniya',
  'Mullaitivu',
  'Batticaloa',
  'Ampara',
  'Trincomalee',
  'Kurunegala',
  'Puttalam',
  'Anuradhapura',
  'Polonnaruwa',
  'Badulla',
  'Monaragala',
  'Ratnapura',
  'Kegalle',
];

const kBuildingTypes = [
  'Residential (Two-Storey Villa)',
  'Residential (Single-Storey)',
  'Residential (Multi-Storey Apartment)',
  'Commercial / Mixed Use',
  'Renovation & Extension',
  'Eco Villa',
];

/// Project intake, visually matched to the owner's two-step prototype.
class CreateProjectBasicScreen extends ConsumerStatefulWidget {
  const CreateProjectBasicScreen({
    super.key,
    required this.projectId,
    this.directContractorId,
  });
  final String projectId;
  final String? directContractorId;

  @override
  ConsumerState<CreateProjectBasicScreen> createState() =>
      _CreateProjectBasicScreenState();
}

class _CreateProjectBasicScreenState
    extends ConsumerState<CreateProjectBasicScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _address = TextEditingController();
  final _size = TextEditingController();
  final _scope = TextEditingController();
  String _district = 'Colombo';
  String _type = kBuildingTypes.first;
  String _finishTier = 'Semi-Luxury';
  String _cover = '';
  Uint8List? _coverBytes;
  String? _coverAttachmentId;
  UploadedFileAsset? _pendingCoverAsset;
  final List<_PendingDocumentAsset> _pendingDocAssets = [];
  bool _initialized = false;
  bool _uploading = false;
  bool _uploadingCover = false;

  bool _isServerProjectId(String id) =>
      id.isNotEmpty &&
      id != 'new' &&
      !id.startsWith('draft_') &&
      !id.startsWith('direct_');

  @override
  void dispose() {
    _title.dispose();
    _address.dispose();
    _size.dispose();
    _scope.dispose();
    super.dispose();
  }

  void _load(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;
    _title.text = draft.title;
    _address.text = draft.detailedLocation;
    _size.text = draft.estimatedAreaSqFt?.toStringAsFixed(0) ?? '';
    _scope.text = draft.scopeDescription;
    _district = kSriLankanDistricts.contains(draft.district)
        ? draft.district
        : 'Colombo';
    _type = kBuildingTypes.contains(draft.buildingType)
        ? draft.buildingType
        : kBuildingTypes.first;
    _finishTier = draft.finishTier;
    _cover = draft.coverPhotoAsset ?? '';
  }

  void _sync() {
    final notifier = ref.read(
      currentDraftNotifierProvider(widget.projectId).notifier,
    );
    notifier.updateTitle(_title.text.trim());
    notifier.updateDistrict(_district);
    notifier.updateDetailedLocation(_address.text.trim());
    notifier.updateAreaSqFt(double.tryParse(_size.text.trim()));
    notifier.updateBuildingType(_type);
    notifier.updateFinishTier(_finishTier);
    notifier.updateScope(_scope.text.trim());
    notifier.updateCoverPhoto(_cover);
  }

  Future<bool> _save() async {
    _sync();
    final notifier = ref.read(
      currentDraftNotifierProvider(widget.projectId).notifier,
    );
    final ok = await notifier.saveDraft();
    if (!ok) return false;
    await _flushPendingUploads();
    return true;
  }

  Future<void> _flushPendingUploads() async {
    final draft = ref
        .read(currentDraftNotifierProvider(widget.projectId))
        .draft;
    if (!_isServerProjectId(draft.id)) return;
    final uploadService = ProjectFileUploadService(ref.read(dioProvider));

    final pendingCover = _pendingCoverAsset;
    if (pendingCover != null) {
      if (_coverAttachmentId != null) {
        try {
          await uploadService.delete(
            projectId: draft.id,
            attachmentId: _coverAttachmentId!,
          );
        } catch (_) {}
      }
      final attached = await uploadService.attachUploadedAsset(
        projectId: draft.id,
        asset: pendingCover,
        category: 'CoverPhoto',
      );
      _coverAttachmentId = attached.id;
      _pendingCoverAsset = null;
    }

    if (_pendingDocAssets.isNotEmpty) {
      final notifier = ref.read(
        currentDraftNotifierProvider(widget.projectId).notifier,
      );
      final toFlush = List<_PendingDocumentAsset>.from(_pendingDocAssets);
      final attachedList = await Future.wait(
        toFlush.map(
          (item) => uploadService.attachUploadedAsset(
            projectId: draft.id,
            asset: item.asset,
            category: 'ScopeDocument',
          ),
        ),
      );
      for (var i = 0; i < toFlush.length; i++) {
        final item = toFlush[i];
        notifier.removeAttachment(item.tempAttachmentId);
        notifier.addAttachment(attachedList[i]);
        _pendingDocAssets.remove(item);
      }
    }
  }

  Future<String?> _ensureServerDraftIdForUpload() async {
    final draft = ref
        .read(currentDraftNotifierProvider(widget.projectId))
        .draft;
    // If the draft already has a server ID, attach directly; otherwise upload
    // the file asset immediately without blocking on a separate draft-create
    // round-trip and attach all pending assets in parallel on Save / Next.
    return _isServerProjectId(draft.id) ? draft.id : null;
  }

  void _exitWizard() {
    final directId = widget.directContractorId;
    if (directId != null && directId.isNotEmpty) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(
          RoutePaths.directContractorIntake
              .replaceFirst(':contractorId', directId),
        );
      }
      return;
    }
    context.go(RoutePaths.myProjects);
  }

  Future<void> _saveAndExit() async {
    final ok = await _save();
    if (!mounted) return;
    if (ok) {
      _exitWizard();
    } else {
      _message('Could not save this draft. Please try again.');
    }
  }

  Future<void> _continue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Keep the same draft in memory for the finance step. It is persisted when
    // the owner saves or dispatches the tender.
    _sync();
    if (_pendingCoverAsset != null || _pendingDocAssets.isNotEmpty) {
      final ok = await _save();
      if (!mounted) return;
      if (!ok) {
        _message('Could not attach uploaded files to project draft.');
        return;
      }
    }
    final latestId = ref
        .read(currentDraftNotifierProvider(widget.projectId))
        .draft
        .id;
    final routeProjectId = (latestId.isNotEmpty &&
            latestId != 'new' &&
            !latestId.startsWith('draft_'))
        ? latestId
        : widget.projectId;
    final financePath = RoutePaths.projectIntakeFinance.replaceFirst(
      ':projectId',
      routeProjectId,
    );
    final directId = widget.directContractorId;
    final target = (directId != null && directId.isNotEmpty)
        ? '$financePath?contractorId=${Uri.encodeComponent(directId)}'
        : financePath;
    context.push(target);
  }

  Future<void> _leave() async {
    final state = ref.read(currentDraftNotifierProvider(widget.projectId));
    final hasEdits =
        state.hasUnsavedChanges ||
        _title.text.trim() != state.draft.title ||
        _address.text.trim() != state.draft.detailedLocation ||
        _scope.text.trim() != state.draft.scopeDescription ||
        _district != state.draft.district ||
        _type != state.draft.buildingType;
    if (hasEdits) {
      final result = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save your project draft?'),
          content: const Text(
            'Your changes will be available when you return.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Discard'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save draft'),
            ),
          ],
        ),
      );
      if (result == null || !mounted) return;
      if (result && !await _save()) {
        _message('Could not save this draft. Please try again.');
        return;
      }
    }
    if (!mounted) return;
    _exitWizard();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _openAiScope() {
    AiScopeWriterModal.show(
      context,
      initialPrompt: _scope.text,
      finishTier: _finishTier,
      buildingType: _type,
      onApplyScope: (value) {
        setState(() => _scope.text = value);
        ref
            .read(currentDraftNotifierProvider(widget.projectId).notifier)
            .updateScope(value);
      },
    );
  }

  Future<void> _addDocument() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'dwg', 'dxf'],
    );
    if (result == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await result.readAsBytes();
      if (bytes.isEmpty) throw ArgumentError('The selected file is empty.');
      final extension = result.name.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'pdf' => 'application/pdf',
        'dwg' => 'application/acad',
        'dxf' => 'application/dxf',
        _ => throw ArgumentError('Choose a PDF, DWG, or DXF file.'),
      };
      final serverProjectId = await _ensureServerDraftIdForUpload();
      final uploadService = ProjectFileUploadService(ref.read(dioProvider));
      final notifier = ref.read(
        currentDraftNotifierProvider(widget.projectId).notifier,
      );

      if (serverProjectId != null) {
        final uploaded = await uploadService.uploadBytes(
          projectId: serverProjectId,
          fileName: result.name,
          mimeType: mimeType,
          bytes: bytes,
          category: 'ScopeDocument',
        );
        notifier.addAttachment(uploaded);
        if (mounted) _message('${uploaded.name} uploaded');
      } else {
        final asset = await uploadService.uploadAssetOnly(
          fileName: result.name,
          mimeType: mimeType,
          bytes: bytes,
          category: 'ScopeDocument',
        );
        final tempId = 'pending_${DateTime.now().microsecondsSinceEpoch}';
        _pendingDocAssets.add(
          _PendingDocumentAsset(tempAttachmentId: tempId, asset: asset),
        );
        notifier.addAttachment(
          ProjectAttachment(
            id: tempId,
            fileAssetId: asset.fileAssetId,
            name: result.name,
            fileType: extension.toUpperCase(),
            sizeBytes: bytes.length,
            uploadedAt: DateTime.now(),
          ),
        );
        if (mounted) _message('${result.name} uploaded');
      }
    } catch (error) {
      if (mounted) _message('Document upload failed: $error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeDocument(ProjectAttachment attachment) async {
    try {
      final pendingIndex = _pendingDocAssets.indexWhere(
        (p) => p.tempAttachmentId == attachment.id,
      );
      if (pendingIndex != -1) {
        _pendingDocAssets.removeAt(pendingIndex);
      } else {
        final draft = ref
            .read(currentDraftNotifierProvider(widget.projectId))
            .draft;
        if (_isServerProjectId(draft.id)) {
          await ProjectFileUploadService(ref.read(dioProvider))
              .delete(projectId: draft.id, attachmentId: attachment.id);
        }
      }
      ref
          .read(currentDraftNotifierProvider(widget.projectId).notifier)
          .removeAttachment(attachment.id);
    } catch (error) {
      if (mounted) _message('Could not remove document: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(currentDraftNotifierProvider(widget.projectId));
    if (!state.isLoading) _load(state.draft);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Create Project'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _leave,
          ),
        ),
        body: AppBackground(
          blueprintOpacity: .04,
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const DraftStepIndicator(currentStep: 1),
                        const SizedBox(height: 14),
                        _card(
                          children: [
                            _heading('Project Type & Scope'),
                            _hint(
                              'Choose the building category and enter initial specifications.',
                            ),
                            const SizedBox(height: 14),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _category(
                                    'Residential',
                                    kBuildingTypes.first,
                                  ),
                                  _category(
                                    'Renovation',
                                    'Renovation & Extension',
                                  ),
                                  _category(
                                    'Commercial',
                                    'Commercial / Mixed Use',
                                  ),
                                  _category('Eco Villa', 'Eco Villa'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            _input(
                              _title,
                              'Project Title *',
                              Icons.home_work_outlined,
                              iconColor: AppColors.primary,
                              validator: (s) => (s?.trim().length ?? 0) < 5
                                  ? 'Enter a project title of at least 5 characters'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _district,
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.navy,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: _decoration(
                                'District / General Region *',
                                Icons.location_on_outlined,
                                labelText: 'District / General Region *',
                                iconColor: AppColors.textSecondary,
                              ),
                              isExpanded: true,
                              items: kSriLankanDistricts
                                  .map(
                                    (d) => DropdownMenuItem(
                                      value: d,
                                      child: Text('$d, Sri Lanka'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _district = value);
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAFAFA),
                                border: Border.all(color: AppColors.cardBorder),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.lock_outline_rounded,
                                        size: 17,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Private Site Address (Confidential)',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  _hint(
                                    'Your exact plot address is never published publicly or visible to untendered contractors.',
                                  ),
                                  const SizedBox(height: 10),
                                  _input(
                                    _address,
                                    'e.g. No. 18, Richmond Hill, Kandy',
                                    null,
                                    fillColor: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _input(
                              _size,
                              'Estimated Size / Scale',
                              Icons.square_foot_rounded,
                              iconColor: AppColors.textSecondary,
                              number: true,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Work Scope &\nRequirements',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: _openAiScope,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0xFFEEF2FF),
                                    foregroundColor: const Color(0xFF4F46E5),
                                    side: const BorderSide(
                                      color: Color(0xFFC7D2FE),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.auto_awesome,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'AI Brief Writer',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _scope,
                              minLines: 4,
                              maxLines: 6,
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.navy,
                              ),
                              decoration: _decoration(
                                'Scope of Work / Key Requirements',
                                null,
                              ),
                              validator: (s) => (s?.trim().length ?? 0) < 10
                                  ? 'Describe the scope in at least 10 characters'
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _card(
                          children: [
                            Row(
                              children: [
                                _heading('Project Cover Photo'),
                                const Spacer(),
                                _badge('OPTIONAL'),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _hint(
                              'Helps invited contractors visualize your plot and architectural design.',
                            ),
                            const SizedBox(height: 14),
                            if (_uploadingCover)
                              Container(
                                height: 140,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAFAFA),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(strokeWidth: 2.5),
                                    SizedBox(height: 12),
                                    Text(
                                      'Uploading cover photo...',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (_coverBytes == null && _cover.isEmpty)
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _pickAndUploadCoverPhoto,
                                child: Container(
                                  height: 140,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFAFAFA),
                                    border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppColors.primary,
                                        size: 32,
                                      ),
                                      SizedBox(height: 10),
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        child: Text(
                                          'Tap to attach plot or architectural rendering',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _coverBytes != null
                                    ? Image.memory(
                                        _coverBytes!,
                                        height: 156,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      )
                                    : SafeAssetImage(
                                        assetPath: _cover,
                                        height: 156,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: _pickAndUploadCoverPhoto,
                                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                                    label: const Text('Change Photo'),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: _removeCoverPhoto,
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: AppColors.error,
                                    ),
                                    label: const Text(
                                      'Remove',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),
                        _card(
                          children: [
                            Row(
                              children: [
                                _heading('Supporting Documents'),
                                const Spacer(),
                                _badge('PRIVATE'),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _hint(
                              'Attach concept plans, survey maps or BOQ drafts. Documents remain confidential until tender authorization.',
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: _uploading ? null : _addDocument,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.navy,
                                side: const BorderSide(
                                  color: Color(0xFFCBD5E1),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: _uploading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.upload_file_rounded,
                                      size: 19,
                                    ),
                              label: const Text(
                                'Add Document (PDF / DWG)',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            for (final attachment in state.draft.attachments)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  color: AppColors.primary,
                                ),
                                title: Text(
                                  attachment.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(attachment.formattedSize),
                                trailing: IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () => _removeDocument(attachment),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        BuildZyncButton(
                          text: 'Next: Financial Details',
                          icon: Icons.arrow_forward,
                          onPressed: _continue,
                        ),
                        const SizedBox(height: 8),
                        BuildZyncButton(
                          text: state.isSaving
                              ? 'Saving...'
                              : 'Save Draft & Exit',
                          icon: Icons.save_outlined,
                          isOutlined: true,
                          onPressed: state.isSaving ? null : _saveAndExit,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadCoverPhoto() async {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (result == null || !mounted) return;

    final previousCoverBytes = _coverBytes;
    final previousCoverUrl = _cover;
    setState(() => _uploadingCover = true);
    try {
      final bytes = await result.readAsBytes();
      if (bytes.isEmpty) {
        throw ArgumentError('The selected image file is empty.');
      }
      // Show local preview immediately for snappy UX while uploading in background.
      if (mounted) {
        setState(() => _coverBytes = bytes);
      }
      final extension = result.name.split('.').last.toLowerCase();
      final mimeType = switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final uploadService = ProjectFileUploadService(ref.read(dioProvider));
      final serverProjectId = await _ensureServerDraftIdForUpload();

      String coverUrl = '';
      if (serverProjectId != null) {
        final previousAttachmentId = _coverAttachmentId;
        if (previousAttachmentId != null) {
          // Best-effort non-blocking cleanup of previous cover attachment.
          uploadService
              .delete(
                projectId: serverProjectId,
                attachmentId: previousAttachmentId,
              )
              .catchError((_) {});
        }
        final uploaded = await uploadService.uploadBytes(
          projectId: serverProjectId,
          fileName: result.name,
          mimeType: mimeType,
          bytes: bytes,
          category: 'CoverPhoto',
        );
        _coverAttachmentId = uploaded.id;
        _pendingCoverAsset = null;
        if (uploaded.fileAssetId != null) {
          coverUrl = '/v1/files/${uploaded.fileAssetId}/download-url';
        }
      } else {
        final asset = await uploadService.uploadAssetOnly(
          fileName: result.name,
          mimeType: mimeType,
          bytes: bytes,
          category: 'CoverPhoto',
        );
        _pendingCoverAsset = asset;
        coverUrl = '/v1/files/${asset.fileAssetId}/download-url';
      }

      if (!mounted) return;
      setState(() {
        _coverBytes = bytes;
        _cover = coverUrl;
      });
      ref
          .read(currentDraftNotifierProvider(widget.projectId).notifier)
          .updateCoverPhoto(coverUrl);
      _message('Cover photo uploaded');
    } catch (error) {
      if (mounted) {
        setState(() {
          _coverBytes = previousCoverBytes;
          _cover = previousCoverUrl;
        });
        _message('Cover photo upload failed: $error');
      }
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  Future<void> _removeCoverPhoto() async {
    final draft = ref
        .read(currentDraftNotifierProvider(widget.projectId))
        .draft;
    if (_coverAttachmentId != null && _isServerProjectId(draft.id)) {
      try {
        await ProjectFileUploadService(ref.read(dioProvider))
            .delete(projectId: draft.id, attachmentId: _coverAttachmentId!);
      } catch (_) {
        // Proceed clearing local state cleanly
      }
    }
    if (!mounted) return;
    setState(() {
      _coverBytes = null;
      _cover = '';
      _coverAttachmentId = null;
      _pendingCoverAsset = null;
    });
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateCoverPhoto('');
  }

  Widget _category(String label, String value) {
    final selected = _type == value;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: selected,
        checkmarkColor: Colors.white,
        selectedColor: AppColors.primary,
        backgroundColor: const Color(0xFFF1F5F9),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
          ),
        ),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.navy,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _type = value),
      ),
    );
  }

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.cardBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x08000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _heading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.navy,
      letterSpacing: -0.2,
    ),
  );
  Widget _hint(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 13.5,
      height: 1.4,
      color: AppColors.textSecondary,
    ),
  );
  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.textSecondary,
        letterSpacing: 0.4,
      ),
    ),
  );

  InputDecoration _decoration(
    String hint,
    IconData? icon, {
    String? labelText,
    Color? iconColor,
    Color fillColor = const Color(0xFFFAFAFA),
  }) => InputDecoration(
    hintText: hint,
    labelText: labelText,
    hintStyle: const TextStyle(fontSize: 15, color: AppColors.textMuted),
    labelStyle: const TextStyle(
      fontSize: 13,
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 21, color: iconColor ?? AppColors.primary),
    filled: true,
    fillColor: fillColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
  );

  Widget _input(
    TextEditingController controller,
    String hint,
    IconData? icon, {
    bool number = false,
    Color? iconColor,
    Color fillColor = const Color(0xFFFAFAFA),
    FormFieldValidator<String>? validator,
  }) => TextFormField(
    controller: controller,
    style: const TextStyle(fontSize: 15, color: AppColors.navy),
    keyboardType: number ? TextInputType.number : TextInputType.text,
    decoration: _decoration(
      hint,
      icon,
      iconColor: iconColor,
      fillColor: fillColor,
    ),
    validator: validator,
  );
}

class _PendingDocumentAsset {
  final String tempAttachmentId;
  final UploadedFileAsset asset;

  const _PendingDocumentAsset({
    required this.tempAttachmentId,
    required this.asset,
  });
}
