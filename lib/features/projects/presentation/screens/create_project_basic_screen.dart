import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../domain/models/project_draft.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/ai_scope_writer_modal.dart';
import '../widgets/draft_step_indicator.dart';

const List<String> kSriLankanDistricts = [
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

const List<String> kBuildingTypes = [
  'Residential (Two-Storey Villa)',
  'Residential (Single-Storey)',
  'Residential (Multi-Storey Apartment)',
  'Commercial / Mixed Use',
  'Renovation & Extension',
];

const List<String> kCoverPhotoOptions = [
  'assets/images/phase1/hero_villa.png',
  'assets/images/phase1/interior_thumb.png',
  'assets/images/phase1/primebuild_thumb.png',
  'assets/images/site_survey.jpg',
];

/// OWN-SCR-010: Project Intake — Step 1: Basic Scope & Media
class CreateProjectBasicScreen extends ConsumerStatefulWidget {
  final String projectId;

  const CreateProjectBasicScreen({super.key, required this.projectId});

  @override
  ConsumerState<CreateProjectBasicScreen> createState() =>
      _CreateProjectBasicScreenState();
}

class _CreateProjectBasicScreenState
    extends ConsumerState<CreateProjectBasicScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late final TextEditingController _sqFtController;
  late final TextEditingController _scopeController;

  String _selectedDistrict = 'Colombo';
  String _selectedBuildingType = 'Residential (Two-Storey Villa)';
  String _selectedFinishTier = 'Semi-Luxury';
  String _selectedCoverPhoto = '';

  bool _initializedFromDraft = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _locationController = TextEditingController();
    _sqFtController = TextEditingController(text: '2500');
    _scopeController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _sqFtController.dispose();
    _scopeController.dispose();
    super.dispose();
  }

  void _syncFromDraft(ProjectDraft draft) {
    if (_initializedFromDraft) return;
    _initializedFromDraft = true;

    _titleController.text = draft.title;
    _locationController.text = draft.detailedLocation;
    _sqFtController.text = draft.estimatedAreaSqFt != null
        ? draft.estimatedAreaSqFt!.toStringAsFixed(0)
        : '2500';
    _scopeController.text = draft.scopeDescription;

    if (kSriLankanDistricts.contains(draft.district)) {
      _selectedDistrict = draft.district;
    }
    if (kBuildingTypes.contains(draft.buildingType)) {
      _selectedBuildingType = draft.buildingType;
    }
    _selectedFinishTier = draft.finishTier;
    if (draft.coverPhotoAsset != null && draft.coverPhotoAsset!.isNotEmpty) {
      _selectedCoverPhoto = draft.coverPhotoAsset!;
    }
  }

  String _localizedBuildingType(AppLocalizations? l10n, String type) {
    switch (type) {
      case 'Residential (Two-Storey Villa)':
        return l10n?.projectBuildingTypeResidentialTwoStorey ?? type;
      case 'Residential (Single-Storey)':
        return l10n?.projectBuildingTypeResidentialSingleStorey ?? type;
      case 'Residential (Multi-Storey Apartment)':
        return l10n?.projectBuildingTypeResidentialApartment ?? type;
      case 'Commercial / Mixed Use':
        return l10n?.projectBuildingTypeCommercialMixed ?? type;
      case 'Renovation & Extension':
        return l10n?.projectBuildingTypeRenovationExtension ?? type;
      default:
        return type;
    }
  }

  String _localizedFinishTier(AppLocalizations? l10n, String tier) {
    switch (tier) {
      case 'Standard Economy':
        return l10n?.projectFinishTierStandard ?? tier;
      case 'Semi-Luxury':
        return l10n?.projectFinishTierSemiLuxury ?? tier;
      case 'Luxury High-End':
        return l10n?.projectFinishTierLuxury ?? tier;
      default:
        return tier;
    }
  }

  Future<bool> _onWillPop() async {
    final draftState = ref.read(currentDraftNotifierProvider(widget.projectId));
    if (!draftState.hasUnsavedChanges) return true;

    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n?.projectUnsavedDialogTitle ?? 'Unsaved Changes'),
        content: Text(
          l10n?.projectUnsavedDialogContent ?? 'You have unsaved changes in this project draft. Do you want to save before leaving?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true), // Discard
            child: Text(
              l10n?.projectDiscardAction ?? 'Discard',
              style: const TextStyle(color: AppColors.error),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              await _saveDraftSilently();
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop(true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
            child: Text(l10n?.projectSaveAndExitAction ?? 'Save & Exit'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _saveDraftSilently() async {
    final notifier = ref.read(
      currentDraftNotifierProvider(widget.projectId).notifier,
    );
    notifier.updateTitle(_titleController.text.trim());
    notifier.updateDistrict(_selectedDistrict);
    notifier.updateDetailedLocation(_locationController.text.trim());
    notifier.updateBuildingType(_selectedBuildingType);
    notifier.updateFinishTier(_selectedFinishTier);
    notifier.updateAreaSqFt(double.tryParse(_sqFtController.text.trim()));
    notifier.updateScope(_scopeController.text.trim());
    notifier.updateCoverPhoto(_selectedCoverPhoto);
    await notifier.saveDraft();
  }

  Future<void> _handleSaveDraft() async {
    final notifier = ref.read(
      currentDraftNotifierProvider(widget.projectId).notifier,
    );
    notifier.updateTitle(_titleController.text.trim());
    notifier.updateDistrict(_selectedDistrict);
    notifier.updateDetailedLocation(_locationController.text.trim());
    notifier.updateBuildingType(_selectedBuildingType);
    notifier.updateFinishTier(_selectedFinishTier);
    notifier.updateAreaSqFt(double.tryParse(_sqFtController.text.trim()));
    notifier.updateScope(_scopeController.text.trim());
    notifier.updateCoverPhoto(_selectedCoverPhoto);

    final success = await notifier.saveDraft();
    if (mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (l10n?.projectDraftSaveSuccess ??
                      'Project draft saved successfully')
                : (l10n?.projectDraftSaveFailed ??
                      'Failed to save project draft'),
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  void _handleContinue() {
    if (_formKey.currentState?.validate() ?? false) {
      final notifier = ref.read(
        currentDraftNotifierProvider(widget.projectId).notifier,
      );
      notifier.updateTitle(_titleController.text.trim());
      notifier.updateDistrict(_selectedDistrict);
      notifier.updateDetailedLocation(_locationController.text.trim());
      notifier.updateBuildingType(_selectedBuildingType);
      notifier.updateFinishTier(_selectedFinishTier);
      notifier.updateAreaSqFt(double.tryParse(_sqFtController.text.trim()));
      notifier.updateScope(_scopeController.text.trim());
      notifier.updateCoverPhoto(_selectedCoverPhoto);

      context.push(
        RoutePaths.projectIntakeFinance.replaceFirst(
          ':projectId',
          widget.projectId,
        ),
      );
    }
  }

  void _openAiScopeModal() {
    AiScopeWriterModal.show(
      context,
      initialPrompt: _scopeController.text,
      finishTier: _selectedFinishTier,
      buildingType: _selectedBuildingType,
      onApplyScope: (scope) {
        setState(() {
          _scopeController.text = scope;
        });
        ref
            .read(currentDraftNotifierProvider(widget.projectId).notifier)
            .updateScope(scope);
      },
    );
  }

  void _addSampleAttachment() {
    final now = DateTime.now();
    final newAttachment = ProjectAttachment(
      id: 'att_${now.millisecondsSinceEpoch}',
      name: 'Architectural_Floorplan_${now.millisecond}.pdf',
      fileType: 'PDF',
      sizeBytes: 3450000,
      uploadedAt: now,
    );
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .addAttachment(newAttachment);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draftState = ref.watch(
      currentDraftNotifierProvider(widget.projectId),
    );

    if (!draftState.isLoading && !_initializedFromDraft) {
      _syncFromDraft(draftState.draft);
    }

    return PopScope(
      canPop: !draftState.hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.myProjects);
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          elevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () async {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(RoutePaths.myProjects);
                }
              }
            },
          ),
          title: Text(
            draftState.draft.title.isEmpty
                ? (l10n?.projectCreateTitle ?? 'Create Project')
                : (l10n?.projectEditTitle ?? 'Edit Project'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: draftState.isSaving ? null : _handleSaveDraft,
              icon: draftState.isSaving
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(
                      Icons.save_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
              label: Text(
                l10n?.projectSaveDraftAction ?? 'Save Draft',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Step indicator
              const DraftStepIndicator(currentStep: 1),

              // Form scrollable area
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Project Title
                        _buildLabel(
                          l10n?.projectFieldTitle ?? 'Project Title *',
                        ),
                        TextFormField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            hintText:
                                l10n?.projectFieldTitleHint ??
                                'e.g. Modern Two-Storey Residence Colombo 07',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return l10n?.projectValidationTitleRequired ??
                                  'Please enter a project title';
                            }
                            if (value.trim().length < 5) {
                              return l10n?.projectValidationTitleLength ??
                                  'Title must be at least 5 characters';
                            }
                            return null;
                          },
                          onChanged: (val) {
                            ref
                                .read(
                                  currentDraftNotifierProvider(widget.projectId)
                                      .notifier,
                                )
                                .updateTitle(val);
                          },
                        ),
                        const SizedBox(height: 16),

                        // District & Location Row
                        Row(
                          children: [
                            // District dropdown
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    l10n?.projectFieldDistrict ?? 'District *',
                                  ),
                                  DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.navy,
                                    ),
                                    initialValue: _selectedDistrict,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                    ),
                                    items: kSriLankanDistricts.map((district) {
                                      return DropdownMenuItem(
                                        value: district,
                                        child: Text(
                                          district,
                                          style: const TextStyle(fontSize: 15),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedDistrict = val);
                                        ref
                                            .read(
                                              currentDraftNotifierProvider(
                                                widget.projectId,
                                              ).notifier,
                                            )
                                            .updateDistrict(val);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Estimated Sq Ft
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel(
                                    l10n?.projectFieldSize ??
                                        'Est. Size (sq ft)',
                                  ),
                                  TextFormField(
                                    controller: _sqFtController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText:
                                          l10n?.projectFieldSizeHint ??
                                          'e.g. 2800',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                    ),
                                    onChanged: (val) {
                                      ref
                                          .read(
                                            currentDraftNotifierProvider(
                                              widget.projectId,
                                            ).notifier,
                                          )
                                          .updateAreaSqFt(double.tryParse(val));
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Detailed Location
                        _buildLabel(
                          l10n?.projectFieldDetailedLocation ??
                              'Detailed Site Location / Plot Address',
                        ),
                        TextFormField(
                          controller: _locationController,
                          decoration: InputDecoration(
                            hintText:
                                l10n?.projectFieldDetailedLocationHint ??
                                'e.g. No. 42 Ward Place, Colombo 07',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onChanged: (val) {
                            ref
                                .read(
                                  currentDraftNotifierProvider(widget.projectId)
                                      .notifier,
                                )
                                .updateDetailedLocation(val);
                          },
                        ),
                        const SizedBox(height: 16),

                        // Building Typology Dropdown
                        _buildLabel(
                          l10n?.projectFieldBuildingType ?? 'Building Typology',
                        ),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.navy,
                          ),
                          initialValue: _selectedBuildingType,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          items: kBuildingTypes.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(
                                _localizedBuildingType(l10n, type),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedBuildingType = val);
                              ref
                                  .read(
                                    currentDraftNotifierProvider(
                                      widget.projectId,
                                    ).notifier,
                                  )
                                  .updateBuildingType(val);
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // Finish Quality Tier Chips
                        _buildLabel(
                          l10n?.projectFieldFinishTier ?? 'Finish Quality Tier',
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            _buildFinishChip('Standard Economy', l10n),
                            _buildFinishChip('Semi-Luxury', l10n),
                            _buildFinishChip('Luxury High-End', l10n),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Scope of Work Header & AI Button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildLabel(
                                l10n?.projectFieldScopeLabel ??
                                    'Scope of Work / Key Requirements *',
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _openAiScopeModal,
                              icon: const Icon(
                                Icons.auto_awesome,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                l10n?.projectAiDraftScopeButton ??
                                    'AI Draft Scope',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTypography.fontSizeCaption,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                backgroundColor: AppColors.primaryLight,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _scopeController,
                          maxLines: 6,
                          decoration: InputDecoration(
                            hintText: l10n?.projectFieldScopeHint ?? 'Detail the construction requirements, foundation type, number of rooms, electrical/plumbing specs, and finishes...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 10) {
                              return l10n?.projectValidationScopeRequired ??
                                  'Please describe the construction scope (min 10 characters)';
                            }
                            return null;
                          },
                          onChanged: (val) {
                            ref
                                .read(
                                  currentDraftNotifierProvider(widget.projectId)
                                      .notifier,
                                )
                                .updateScope(val);
                          },
                        ),
                        const SizedBox(height: 20),

                        // Cover Photo Preview Card
                        _buildLabel(
                          l10n?.projectFieldCoverPhoto ?? 'Project Cover Photo',
                        ),
                        Container(
                          height: 156,
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_selectedCoverPhoto.isNotEmpty)
                                SafeAssetImage(
                                  assetPath: _selectedCoverPhoto,
                                  width: double.infinity,
                                  height: 156,
                                )
                              else
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 34,
                                      color: AppColors.navy.withValues(
                                        alpha: .65,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n?.projectChangePhotoButton ??
                                          'Add project photo',
                                      style: const TextStyle(
                                        color: AppColors.navy,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: PopupMenuButton<String>(
                                  initialValue: _selectedCoverPhoto,
                                  onSelected: (asset) {
                                    setState(() => _selectedCoverPhoto = asset);
                                    ref
                                        .read(
                                          currentDraftNotifierProvider(
                                            widget.projectId,
                                          ).notifier,
                                        )
                                        .updateCoverPhoto(asset);
                                  },
                                  itemBuilder: (context) => kCoverPhotoOptions
                                      .map(
                                        (asset) => PopupMenuItem(
                                          value: asset,
                                          child: Text(
                                            asset.split('/').last,
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.7,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.photo_library,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n?.projectChangePhotoButton ??
                                              'Choose Photo',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Supporting Documents & Plans
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildLabel(
                                l10n?.projectFieldDocuments ??
                                    'Supporting Documents & Plans',
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _addSampleAttachment,
                              icon: const Icon(Icons.add, size: 16),
                              label: Text(
                                l10n?.projectAddDocumentButton ??
                                    'Add Document',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.navy,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTypography.fontSizeCaption,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (draftState.draft.attachments.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.cardBorder,
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Text(
                              l10n?.projectNoDocumentsMessage ?? 'No documents attached yet. You can attach architectural drawings (PDF), structural plans (DWG), or surveys.',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: AppTypography.fontSizeCaption,
                              ),
                            ),
                          )
                        else
                          Column(
                            children: draftState.draft.attachments.map((att) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      att.fileType == 'PDF'
                                          ? Icons.picture_as_pdf
                                          : Icons.architecture,
                                      color: att.fileType == 'PDF'
                                          ? AppColors.error
                                          : AppColors.navy,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            att.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: AppTypography
                                                  .fontSizeSecondaryBody,
                                            ),
                                          ),
                                          Text(
                                            '${att.fileType} • ${att.formattedSize}',
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize:
                                                  AppTypography.fontSizeCaption,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        ref
                                            .read(
                                              currentDraftNotifierProvider(
                                                widget.projectId,
                                              ).notifier,
                                            )
                                            .removeAttachment(att.id);
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),

                        const SizedBox(height: 32),

                        // Bottom Actions
                        Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: OutlinedButton(
                                onPressed: draftState.isSaving
                                    ? null
                                    : _handleSaveDraft,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.cardBorder,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  draftState.isSaving
                                      ? (l10n?.projectSavingDraftAction ??
                                            'Saving...')
                                      : (l10n?.projectSaveDraftAction ??
                                            'Save Draft'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize: AppTypography.fontSizeButton,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: BuildZyncButton(
                                text:
                                    l10n?.projectContinueToFinanceAction ??
                                    'Continue to Finance',
                                icon: Icons.arrow_forward,
                                onPressed: _handleContinue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: AppTypography.fontSizeFormLabel,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      ),
    );
  }

  Widget _buildFinishChip(String tier, AppLocalizations? l10n) {
    final isSelected = _selectedFinishTier == tier;
    return ChoiceChip(
      label: Text(_localizedFinishTier(l10n, tier)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedFinishTier = tier);
          ref
              .read(currentDraftNotifierProvider(widget.projectId).notifier)
              .updateFinishTier(tier);
        }
      },
      selectedColor: AppColors.primaryLight,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.fontSizeCaption,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.cardBorder,
      ),
    );
  }
}
