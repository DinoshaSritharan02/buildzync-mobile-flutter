import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/project_draft.dart';
import '../../data/services/project_file_upload_service.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/tender_description_sheet.dart';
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

/// OWN-SCR-010: Project Intake — Step 1: Basic Scope & Media
class CreateProjectBasicScreen extends ConsumerStatefulWidget {
  final String projectId;

  const CreateProjectBasicScreen({
    super.key,
    required this.projectId,
  });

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
  bool _uploadingDocument = false;
  bool _uploadingCover = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _locationController = TextEditingController();
    _sqFtController = TextEditingController();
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
    _sqFtController.text = draft.estimatedAreaSqFt?.toStringAsFixed(0) ?? '';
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

  Future<bool> _onWillPop() async {
    final draftState =
        ref.read(currentDraftNotifierProvider(widget.projectId));
    if (!draftState.hasUnsavedChanges) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Unsaved Changes'),
        content: const Text(
          'You have unsaved changes in this project draft. Do you want to save before leaving?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true), // Discard
            child: const Text('Discard', style: TextStyle(color: AppColors.error)),
          ),
          ElevatedButton(
            onPressed: () async {
              await _saveDraftSilently();
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop(true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy),
            child: const Text('Save & Exit'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _saveDraftSilently() async {
    final notifier =
        ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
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
    final notifier =
        ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Project draft saved successfully'
                : 'Failed to save project draft',
          ),
          backgroundColor:
              success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleContinue() async {
    if (_formKey.currentState?.validate() ?? false) {
      final notifier =
          ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
      notifier.updateTitle(_titleController.text.trim());
      notifier.updateDistrict(_selectedDistrict);
      notifier.updateDetailedLocation(_locationController.text.trim());
      notifier.updateBuildingType(_selectedBuildingType);
      notifier.updateFinishTier(_selectedFinishTier);
      notifier.updateAreaSqFt(double.tryParse(_sqFtController.text.trim()));
      notifier.updateScope(_scopeController.text.trim());
      notifier.updateCoverPhoto(_selectedCoverPhoto);

      final saved = await notifier.saveDraft();
      if (!mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not save the project. Check the details and try again.'),
        ));
        return;
      }
      final canonicalId = ref.read(currentDraftNotifierProvider(widget.projectId)).draft.id;
      context.push(RoutePaths.projectIntakeFinance
          .replaceFirst(':projectId', canonicalId));
    }
  }

  void _openDescriptionSheet() {
    TenderDescriptionSheet.show(
      context,
      initialDescription: _scopeController.text.trim(),
      onApply: (description) {
        setState(() {
          _scopeController.text = description;
        });
        ref
            .read(currentDraftNotifierProvider(widget.projectId).notifier)
            .updateScope(description);
      },
    );
  }

  Future<void> _pickAndUploadDocument() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a project title before uploading a document.')),
      );
      return;
    }
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'dwg', 'dxf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (file == null || !mounted) return;
    setState(() => _uploadingDocument = true);
    final notifier = ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
    notifier.updateTitle(_titleController.text.trim());
    notifier.updateDistrict(_selectedDistrict);
    notifier.updateDetailedLocation(_locationController.text.trim());
    notifier.updateBuildingType(_selectedBuildingType);
    try {
      final saved = await notifier.saveDraft();
      if (!saved) throw StateError('Save the project draft before uploading.');
      final projectId = ref.read(currentDraftNotifierProvider(widget.projectId)).draft.id;
      final attachment = await ProjectFileUploadService(ref.read(dioProvider))
          .upload(projectId: projectId, file: file);
      notifier.addAttachment(attachment);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${file.name} uploaded successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(formatBuildZyncErrorMessage(
            error,
            fallback: 'Could not upload the document. Please try again.',
          )),
        ));
      }
    } finally {
      if (mounted) setState(() => _uploadingDocument = false);
    }
  }

  Future<void> _pickAndUploadCover() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a project title before uploading a cover photo.')),
      );
      return;
    }
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    if (file == null || !mounted) return;
    setState(() => _uploadingCover = true);
    final notifier = ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
    notifier.updateTitle(_titleController.text.trim());
    notifier.updateDistrict(_selectedDistrict);
    notifier.updateDetailedLocation(_locationController.text.trim());
    notifier.updateBuildingType(_selectedBuildingType);
    try {
      final saved = await notifier.saveDraft();
      if (!saved) throw StateError('Save the project draft before uploading.');
      final projectId = ref.read(currentDraftNotifierProvider(widget.projectId)).draft.id;
      final uploader = ProjectFileUploadService(ref.read(dioProvider));
      final attachment = await uploader.upload(
        projectId: projectId,
        file: file,
        category: 'CoverPhoto',
      );
      final url = await uploader.downloadUrl(attachment.fileAssetId!);
      notifier.updateCoverPhoto(url);
      if (mounted) setState(() => _selectedCoverPhoto = url);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(formatBuildZyncErrorMessage(
            error,
            fallback: 'Could not upload the cover photo. Please try again.',
          )),
        ));
      }
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftState =
        ref.watch(currentDraftNotifierProvider(widget.projectId));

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
                ? 'Create Project'
                : 'Edit Project',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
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
                        const Text(
                          'Tell us about your project',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Add the essentials. You can update your draft later.',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Project Title
                        _buildLabel('Project Title *'),
                        TextFormField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            hintText: 'e.g. Modern Two-Storey Residence Colombo 07',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter a project title.';
                            }
                            if (value.trim().length < 5) {
                              return 'Use at least 5 characters.';
                            }
                            return null;
                          },
                          onChanged: (val) {
                            ref
                                .read(currentDraftNotifierProvider(
                                        widget.projectId)
                                    .notifier)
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
                                  _buildLabel('District *'),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedDistrict,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 14),
                                    ),
                                    items: kSriLankanDistricts.map((district) {
                                      return DropdownMenuItem(
                                        value: district,
                                        child: Text(district, overflow: TextOverflow.ellipsis),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedDistrict = val);
                                        ref
                                            .read(currentDraftNotifierProvider(
                                                    widget.projectId)
                                                .notifier)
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
                                  _buildLabel('Est. Size (sq ft)'),
                                  TextFormField(
                                    controller: _sqFtController,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 2800',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 14),
                                    ),
                                    onChanged: (val) {
                                      ref
                                          .read(currentDraftNotifierProvider(
                                                  widget.projectId)
                                              .notifier)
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
                        _buildLabel('Detailed Site Location / Plot Address'),
                        TextFormField(
                          controller: _locationController,
                          decoration: InputDecoration(
                            hintText: 'e.g. No. 42 Ward Place, Colombo 07',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onChanged: (val) {
                            ref
                                .read(currentDraftNotifierProvider(
                                        widget.projectId)
                                    .notifier)
                                .updateDetailedLocation(val);
                          },
                        ),
                        const SizedBox(height: 16),

                        // Building Typology Dropdown
                        _buildLabel('Building Typology'),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedBuildingType,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: kBuildingTypes.map((type) {
                            return DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedBuildingType = val);
                              ref
                                  .read(currentDraftNotifierProvider(
                                          widget.projectId)
                                      .notifier)
                                  .updateBuildingType(val);
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // Finish Quality Tier Chips
                        _buildLabel('Finish Quality Tier'),
                        Wrap(
                          spacing: 8,
                          children: [
                            _buildFinishChip('Standard Economy'),
                            _buildFinishChip('Semi-Luxury'),
                            _buildFinishChip('Luxury High-End'),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Scope of Work Header & Description Tools
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildLabel('Scope of Work *'),
                            TextButton.icon(
                              onPressed: _openDescriptionSheet,
                              icon: const Icon(
                                Icons.mic_none,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: const Text(
                                'Voice / Language',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: AppTypography.fontSizeCaption,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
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
                            hintText:
                                'Detail the construction requirements, foundation type, number of rooms, electrical/plumbing specs, and finishes...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().length < 10) {
                              return 'Add at least 10 characters.';
                            }
                            return null;
                          },
                          onChanged: (val) {
                            ref
                                .read(currentDraftNotifierProvider(
                                        widget.projectId)
                                    .notifier)
                                .updateScope(val);
                          },
                        ),
                        const SizedBox(height: 20),

                        // Cover Photo Preview Card
                        _buildLabel('Project Cover Photo'),
                        Container(
                          height: 140,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: _selectedCoverPhoto.isEmpty
                                    ? const Center(
                                        child: Icon(Icons.add_photo_alternate_outlined,
                                            size: 42, color: AppColors.textMuted),
                                      )
                                    : _selectedCoverPhoto.startsWith('http')
                                        ? Image.network(_selectedCoverPhoto, fit: BoxFit.cover)
                                        : Image.asset(_selectedCoverPhoto, fit: BoxFit.cover),
                              ),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: FilledButton.icon(
                                    onPressed: _uploadingCover ? null : _pickAndUploadCover,
                                    icon: _uploadingCover
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.add_photo_alternate_outlined),
                                    label: Text(_uploadingCover ? 'Uploading...' : 'Upload Photo'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Supporting Documents & Plans
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildLabel('Documents & Plans'),
                            TextButton.icon(
                              onPressed: _uploadingDocument ? null : _pickAndUploadDocument,
                              icon: _uploadingDocument
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.add, size: 16),
                              label: Text(_uploadingDocument ? 'Uploading...' : 'Add Document'),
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
                            child: const Text(
                              'No documents attached yet. You can attach architectural drawings (PDF), structural plans (DWG), or surveys.',
                              style: TextStyle(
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
                                  border:
                                      Border.all(color: AppColors.cardBorder),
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
                                              fontSize: AppTypography
                                                  .fontSizeCaption,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: AppColors.textMuted, size: 20),
                                      onPressed: () async {
                                        final projectId = ref.read(
                                          currentDraftNotifierProvider(widget.projectId),
                                        ).draft.id;
                                        try {
                                          await ProjectFileUploadService(ref.read(dioProvider))
                                              .delete(
                                            projectId: projectId,
                                            attachmentId: att.id,
                                          );
                                          ref.read(currentDraftNotifierProvider(
                                            widget.projectId,
                                          ).notifier).removeAttachment(att.id);
                                        } catch (error) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(SnackBar(
                                              content: Text(
                                                formatBuildZyncErrorMessage(
                                                  error,
                                                  fallback: 'Could not remove the document.',
                                                ),
                                              ),
                                            ));
                                          }
                                        }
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
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  side: const BorderSide(
                                      color: AppColors.cardBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  draftState.isSaving
                                      ? 'Saving...'
                                      : 'Save Draft',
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
                                text: 'Continue to Finance',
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

  Widget _buildFinishChip(String tier) {
    final isSelected = _selectedFinishTier == tier;
    return ChoiceChip(
      label: Text(tier),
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
