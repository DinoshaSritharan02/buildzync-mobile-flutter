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

const kCoverPhotoOptions = [
  'assets/images/site_survey.jpg',
  'assets/images/phase1/hero_villa.png',
  'assets/images/phase1/interior_thumb.png',
  'assets/images/phase1/primebuild_thumb.png',
];

/// Project intake, visually matched to the owner's two-step prototype.
class CreateProjectBasicScreen extends ConsumerStatefulWidget {
  const CreateProjectBasicScreen({super.key, required this.projectId});
  final String projectId;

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
  bool _initialized = false;
  bool _uploading = false;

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
    if (_cover.isNotEmpty) {
      notifier.updateCoverPhoto(_cover);
    }
  }

  Future<bool> _save() async {
    _sync();
    return ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .saveDraft();
  }

  Future<void> _saveAndExit() async {
    final ok = await _save();
    if (!mounted) return;
    if (ok) {
      context.go(RoutePaths.myProjects);
    } else {
      _message('Could not save this draft. Please try again.');
    }
  }

  Future<void> _continue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Keep the same draft in memory for the finance step. It is persisted when
    // the owner saves or dispatches the tender.
    _sync();
    context.push(
      RoutePaths.projectIntakeFinance.replaceFirst(
        ':projectId',
        widget.projectId,
      ),
    );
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
    context.go(RoutePaths.myProjects);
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
      if (!await _save()) {
        throw StateError('Save the project before uploading a document.');
      }
      final draft = ref
          .read(currentDraftNotifierProvider(widget.projectId))
          .draft;
      final uploaded = await ProjectFileUploadService(ref.read(dioProvider))
          .upload(projectId: draft.id, file: result);
      ref
          .read(currentDraftNotifierProvider(widget.projectId).notifier)
          .addAttachment(uploaded);
      if (mounted) _message('${uploaded.name} uploaded');
    } catch (error) {
      if (mounted) _message('Document upload failed: $error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeDocument(ProjectAttachment attachment) async {
    try {
      final draft = ref
          .read(currentDraftNotifierProvider(widget.projectId))
          .draft;
      await ProjectFileUploadService(ref.read(dioProvider))
          .delete(projectId: draft.id, attachmentId: attachment.id);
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
                            const SizedBox(height: 12),
                            _input(
                              _title,
                              'Project Title *',
                              Icons.home_work_outlined,
                              validator: (s) => (s?.trim().length ?? 0) < 5
                                  ? 'Enter a project title of at least 5 characters'
                                  : null,
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _district,
                              decoration: _decoration(
                                'District / General Region *',
                                Icons.location_on_outlined,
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
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                border: Border.all(color: AppColors.cardBorder),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.lock_outline,
                                        size: 15,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'Private Site Address (Confidential)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  _hint(
                                    'Your exact plot address is never published publicly or visible to untendered contractors.',
                                  ),
                                  const SizedBox(height: 7),
                                  _input(
                                    _address,
                                    'e.g. No. 18, Richmond Hill, Kandy',
                                    null,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            _input(
                              _size,
                              'Estimated Size / Scale (sq.ft)',
                              Icons.square_foot,
                              number: true,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Work Scope & Requirements',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _openAiScope,
                                  icon: const Icon(
                                    Icons.auto_awesome,
                                    size: 13,
                                  ),
                                  label: const Text(
                                    'AI Brief Writer',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                            TextFormField(
                              controller: _scope,
                              minLines: 3,
                              maxLines: 5,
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
                        const SizedBox(height: 14),
                        _card(
                          children: [
                            Row(
                              children: [
                                _heading('Project Cover Photo'),
                                const Spacer(),
                                _badge('OPTIONAL'),
                              ],
                            ),
                            _hint(
                              'Helps invited contractors visualize your plot and architectural design.',
                            ),
                            const SizedBox(height: 11),
                            if (_cover.isEmpty)
                              InkWell(
                                onTap: _choosePhoto,
                                child: Container(
                                  height: 128,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    border: Border.all(
                                      color: AppColors.cardBorder,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Tap to attach photo or architectural rendering',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SafeAssetImage(
                                  assetPath: _cover,
                                  height: 145,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _choosePhoto,
                                icon: const Icon(Icons.refresh, size: 15),
                                label: const Text('Change Sample Photo'),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        _card(
                          children: [
                            Row(
                              children: [
                                _heading('Supporting Documents'),
                                const Spacer(),
                                _badge('PRIVATE'),
                              ],
                            ),
                            _hint(
                              'Attach concept plans, survey maps or BOQ drafts. Documents remain confidential until tender authorization.',
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _uploading ? null : _addDocument,
                              icon: _uploading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.upload_file, size: 16),
                              label: const Text('Add Document (PDF / DWG)'),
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

  void _choosePhoto() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Choose a project cover photo',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final path in kCoverPhotoOptions)
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SafeAssetImage(
                    assetPath: path,
                    width: 46,
                    height: 40,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text(path.split('/').last.replaceAll('_', ' ')),
                onTap: () {
                  setState(() => _cover = path);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _category(String label, String value) {
    final selected = _type == value;
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: selected,
        selectedColor: AppColors.primary,
        backgroundColor: const Color(0xFFF1F5F9),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _type = value),
      ),
    );
  }

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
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
      fontSize: 15,
      fontWeight: FontWeight.w800,
      color: AppColors.navy,
    ),
  );
  Widget _hint(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 12,
      height: 1.35,
      color: AppColors.textSecondary,
    ),
  );
  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    color: const Color(0xFFF1F5F9),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
      ),
    ),
  );

  InputDecoration _decoration(String hint, IconData? icon) => InputDecoration(
    hintText: hint,
    prefixIcon: icon == null
        ? null
        : Icon(icon, size: 18, color: AppColors.primary),
    filled: true,
    fillColor: const Color(0xFFFAFAFA),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
  );

  Widget _input(
    TextEditingController controller,
    String hint,
    IconData? icon, {
    bool number = false,
    FormFieldValidator<String>? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    decoration: _decoration(hint, icon),
    validator: validator,
  );
}
