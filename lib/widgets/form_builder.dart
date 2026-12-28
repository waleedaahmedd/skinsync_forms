import 'dart:typed_data';

import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../catalog/form_widget_catalog.dart';
import '../engine/form_contract_validator.dart';
import '../models/form_context.dart';
import '../models/form_delivery_policy.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import 'form_builder_inspector.dart';
import 'form_contract_dialogs.dart';
import 'form_document_header.dart';
import 'form_placement_widgets.dart';
import 'form_preview_view.dart';
import 'form_ui_tokens.dart';
import 'signed_pdf_viewer.dart';
import 'widgets_registry.dart';

/// Workspace tabs inside [SkinSyncFormBuilder].
enum FormBuilderViewMode { builder, appPreview, pdfPreview }

/// Host-app configuration for [SkinSyncFormBuilder] allowing both
/// `skinsync_admin` (Super Admin Portal) and `skinsync_clinic` (Clinic Portal)
/// to customize capabilities without duplicating any builder UI or logic.
class FormBuilderConfig {
  const FormBuilderConfig({
    this.allowGlobalSku = true,
    this.allowJsonImportExport = true,
    this.allowVersionHistory = true,
    this.showBackButton = true,
    this.isSaving = false,
    this.saveDraftLabel = 'Save Draft',
    this.publishLabel = 'Publish',
    this.headerMetadataSlot,
    this.onBack,
    this.onPickJsonFile,
    this.onLoadVersionHistory,
    this.onOpenConfiguration,
    this.customTriggers = const <FormTriggerDefinition>[],
    this.onCreateCustomTrigger,
    this.onDownloadPdf,
    this.onSharePdf,
    this.previewContext,
    this.initialViewMode = FormBuilderViewMode.builder,
  });

  /// Preset for SkinSync Admin Portal (full global SKU, JSON import/export, categories).
  factory FormBuilderConfig.admin({
    bool isSaving = false,
    Widget? headerMetadataSlot,
    VoidCallback? onBack,
    Future<String?> Function()? onPickJsonFile,
    Future<List<FormVersionHistoryEntry>> Function()? onLoadVersionHistory,
    Future<FormDefinitionModel?> Function(FormDefinitionModel current)?
        onOpenConfiguration,
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
    Future<FormTriggerDefinition?> Function(FormTriggerDefinition draft)?
        onCreateCustomTrigger,
    ValueChanged<Uint8List>? onDownloadPdf,
    ValueChanged<Uint8List>? onSharePdf,
    FormContextHolder? previewContext,
  }) {
    return FormBuilderConfig(
      allowGlobalSku: true,
      allowJsonImportExport: true,
      allowVersionHistory: true,
      showBackButton: true,
      isSaving: isSaving,
      headerMetadataSlot: headerMetadataSlot,
      onBack: onBack,
      onPickJsonFile: onPickJsonFile,
      onLoadVersionHistory: onLoadVersionHistory,
      onOpenConfiguration: onOpenConfiguration,
      customTriggers: customTriggers,
      onCreateCustomTrigger: onCreateCustomTrigger,
      onDownloadPdf: onDownloadPdf,
      onSharePdf: onSharePdf,
      previewContext: previewContext,
    );
  }

  /// Preset for SkinSync Clinic Portal (hides global platform SKU while keeping
  /// full drag-and-drop editing, curated key bindings, live App Preview & PDF).
  factory FormBuilderConfig.clinic({
    bool isSaving = false,
    Widget? headerMetadataSlot,
    VoidCallback? onBack,
    Future<String?> Function()? onPickJsonFile,
    Future<List<FormVersionHistoryEntry>> Function()? onLoadVersionHistory,
    Future<FormDefinitionModel?> Function(FormDefinitionModel current)?
        onOpenConfiguration,
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
    Future<FormTriggerDefinition?> Function(FormTriggerDefinition draft)?
        onCreateCustomTrigger,
    ValueChanged<Uint8List>? onDownloadPdf,
    ValueChanged<Uint8List>? onSharePdf,
    FormContextHolder? previewContext,
  }) {
    return FormBuilderConfig(
      allowGlobalSku: false,
      allowJsonImportExport: true,
      allowVersionHistory: true,
      showBackButton: true,
      isSaving: isSaving,
      saveDraftLabel: 'Save Clinic Draft',
      publishLabel: 'Publish to Clinic',
      headerMetadataSlot: headerMetadataSlot,
      onBack: onBack,
      onPickJsonFile: onPickJsonFile,
      onLoadVersionHistory: onLoadVersionHistory,
      onOpenConfiguration: onOpenConfiguration,
      customTriggers: customTriggers,
      onCreateCustomTrigger: onCreateCustomTrigger,
      onDownloadPdf: onDownloadPdf,
      onSharePdf: onSharePdf,
      previewContext: previewContext,
    );
  }

  final bool allowGlobalSku;
  final bool allowJsonImportExport;
  final bool allowVersionHistory;
  final bool showBackButton;
  final bool isSaving;
  final String saveDraftLabel;
  final String publishLabel;

  /// Optional host widget injected into the top toolbar.
  final Widget? headerMetadataSlot;
  final VoidCallback? onBack;

  /// Optional host file picker hook returning raw `.json` / `.md` file contents.
  final Future<String?> Function()? onPickJsonFile;

  /// Optional host callback loading persistent server version history snapshots.
  final Future<List<FormVersionHistoryEntry>> Function()? onLoadVersionHistory;

  /// Optional host callback opening the unified Form Configuration modal
  /// (pre-filled with the current form definition). When provided, the builder
  /// shows a clean "Form Configuration" button in the top bar and hides
  /// duplicate metadata editors from the canvas and right inspector.
  final Future<FormDefinitionModel?> Function(FormDefinitionModel current)?
      onOpenConfiguration;

  /// Persisted trigger definitions loaded by the host portal from backend.
  final List<FormTriggerDefinition> customTriggers;

  /// Optional host callback creating & persisting a new runtime trigger.
  final Future<FormTriggerDefinition?> Function(FormTriggerDefinition draft)?
      onCreateCustomTrigger;

  final ValueChanged<Uint8List>? onDownloadPdf;
  final ValueChanged<Uint8List>? onSharePdf;
  final FormContextHolder? previewContext;
  final FormBuilderViewMode initialViewMode;
}

/// Complete, zero-networking SkinSync Form Builder Workspace shared by
/// `skinsync_admin` and `skinsync_clinic`.
///
/// Includes:
/// - **Builder Mode**: Curated 6-category / 29-widget palette, drag-and-drop
///   WYSIWYG canvas, curated 21 key-binding inspector, `{{token}}` inserter,
///   conditional logic builder, undo/redo history, JSON import/export & contract check.
/// - **App Preview Mode**: Embedded [SkinSyncFormPreview] showing exact mobile UX
///   with live signing & validation.
/// - **PDF Output Mode**: Embedded [SkinSyncSignedPdfViewer] rendering the live
///   A4 signed document PDF.
class SkinSyncFormBuilder extends StatefulWidget {
  const SkinSyncFormBuilder({
    required this.initialDefinition,
    required this.onSaveDraft,
    required this.onPublish,
    this.onChanged,
    this.config = const FormBuilderConfig(),
    super.key,
  });

  final FormDefinitionModel initialDefinition;
  final ValueChanged<FormDefinitionModel> onSaveDraft;
  final ValueChanged<FormDefinitionModel> onPublish;
  final ValueChanged<FormDefinitionModel>? onChanged;
  final FormBuilderConfig config;

  @override
  State<SkinSyncFormBuilder> createState() => _SkinSyncFormBuilderState();
}

class _SkinSyncFormBuilderState extends State<SkinSyncFormBuilder> {
  late FormDefinitionModel _form;
  late TextEditingController _nameController;
  late TextEditingController _versionController;
  late TextEditingController _descriptionController;
  final TextEditingController _searchController = TextEditingController();

  late FormBuilderViewMode _viewMode;
  String? _activeSectionId;
  String? _selectedFieldId;
  String _searchQuery = '';
  bool _hasUnsavedChanges = false;
  bool _showListingDetailsCard = true;
  bool _previewClinicBranding = true;

  final Set<FormWidgetLibraryCategory> _expandedCategories =
      <FormWidgetLibraryCategory>{...FormWidgetLibraryCategory.values};
  final List<FormDefinitionModel> _undoStack = <FormDefinitionModel>[];
  final List<FormDefinitionModel> _redoStack = <FormDefinitionModel>[];
  final Map<String, dynamic> _previewAnswers = <String, dynamic>{};

  FormContextHolder get _previewContext =>
      widget.config.previewContext ??
      FormWidgetLibraryCatalog.sampleFormContext();

  @override
  void initState() {
    super.initState();
    _viewMode = widget.config.initialViewMode;
    _form = _ensureStarterSection(widget.initialDefinition);
    _nameController = TextEditingController(text: _form.name);
    _versionController = TextEditingController(text: _form.version);
    _descriptionController = TextEditingController(
      text: _form.description ?? '',
    );
    _activeSectionId = _form.sections.isNotEmpty
        ? _form.sections.first.id
        : null;
    _seedPreviewAnswers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _versionController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _syncMetadataControllers(FormDefinitionModel def) {
    if (_nameController.text != def.name) {
      _nameController.text = def.name;
    }
    if (_versionController.text != def.version) {
      _versionController.text = def.version;
    }
    final nextDesc = def.description ?? '';
    if (_descriptionController.text != nextDesc) {
      _descriptionController.text = nextDesc;
    }
  }

  FormDefinitionModel _ensureStarterSection(FormDefinitionModel def) {
    if (def.sections.isNotEmpty) return def;
    final ts = DateTime.now().millisecondsSinceEpoch;
    final starterSection = FormSectionModel(
      id: 'sec_$ts',
      title: 'Clinic & Patient Identity',
      description: 'Auto-bound identity fields for this document.',
      order: 1,
      fields: <FormDynamicFieldModel>[
        FormWidgetLibraryCatalog.allWidgets
            .firstWhere((w) => w.id == 'clinic_name')
            .createField(
              uniqueId: 'field_${ts}_1',
              order: 1,
              existingFieldKeys: <String>{},
            ),
        FormWidgetLibraryCatalog.allWidgets
            .firstWhere((w) => w.id == 'patient_full_name')
            .createField(
              uniqueId: 'field_${ts}_2',
              order: 2,
              existingFieldKeys: <String>{'clinic.name'},
            ),
      ],
    );
    return def.copyWith(sections: <FormSectionModel>[starterSection]);
  }

  void _seedPreviewAnswers() {
    for (final sec in _form.sections) {
      for (final f in sec.fields) {
        if (f.type == FormDynamicFieldType.signature &&
            f.signerRole.isAutoSignedByDefault) {
          final preStampedName =
              SkinSyncDefaultAdminSigner.resolveSignatureName(
                fieldKey: f.effectiveFieldKey,
                defaultValue: f.defaultValue,
              );
          _previewAnswers[f.id] = preStampedName;
          _previewAnswers[f.effectiveFieldKey] = preStampedName;
          continue;
        }
        if (SkinSyncDefaultAdminSigner.isSignerNameKey(f.effectiveFieldKey) ||
            SkinSyncDefaultAdminSigner.isSignerNameKey(f.profileMapping)) {
          _previewAnswers[f.id] = SkinSyncDefaultAdminSigner.name;
          _previewAnswers[f.effectiveFieldKey] =
              SkinSyncDefaultAdminSigner.name;
          continue;
        }
        if (SkinSyncDefaultAdminSigner.isSignerTitleKey(f.effectiveFieldKey) ||
            SkinSyncDefaultAdminSigner.isSignerTitleKey(f.profileMapping)) {
          _previewAnswers[f.id] = SkinSyncDefaultAdminSigner.title;
          _previewAnswers[f.effectiveFieldKey] =
              SkinSyncDefaultAdminSigner.title;
          continue;
        }
        if (SkinSyncDefaultAdminSigner.isSignerEmailKey(f.effectiveFieldKey) ||
            SkinSyncDefaultAdminSigner.isSignerEmailKey(f.profileMapping)) {
          _previewAnswers[f.id] = SkinSyncDefaultAdminSigner.legalEmail;
          _previewAnswers[f.effectiveFieldKey] =
              SkinSyncDefaultAdminSigner.legalEmail;
          continue;
        }
        final mapping = f.profileMapping ?? f.dataBinding?.entityKey;
        if (mapping != null && mapping.isNotEmpty) {
          final sample = FormWidgetLibraryCatalog.sampleValueForKey(mapping);
          if (sample != null) {
            _previewAnswers[f.id] = sample;
            _previewAnswers[f.effectiveFieldKey] = sample;
          }
        }
      }
    }
  }

  List<FormDynamicFieldModel> get _allFields => _form.sections
      .expand((sec) => sec.fields)
      .toList(growable: false);

  Set<String> get _existingFieldKeys => _allFields
      .map((f) => f.effectiveFieldKey.toLowerCase())
      .toSet();

  FormSectionModel? get _activeSection {
    if (_form.sections.isEmpty) return null;
    return _form.sections.firstWhere(
      (s) => s.id == _activeSectionId,
      orElse: () => _form.sections.first,
    );
  }

  FormDynamicFieldModel? get _selectedField {
    if (_selectedFieldId == null) return null;
    for (final sec in _form.sections) {
      for (final f in sec.fields) {
        if (f.id == _selectedFieldId) return f;
      }
    }
    return null;
  }

  void _mutateForm(
    FormDefinitionModel next, {
    bool recordUndo = true,
  }) {
    if (recordUndo) {
      _undoStack.add(_form);
      if (_undoStack.length > 35) _undoStack.removeAt(0);
      _redoStack.clear();
    }
    setState(() {
      _form = _reindex(next);
      _hasUnsavedChanges = true;
    });
    _seedPreviewAnswers();
    widget.onChanged?.call(_form);
  }

  FormDefinitionModel _reindex(FormDefinitionModel def) {
    final reindexedSections = def.sections.asMap().entries.map((entry) {
      final sec = entry.value;
      final reindexedFields = sec.fields.asMap().entries.map((fe) {
        return fe.value.copyWith(order: fe.key + 1);
      }).toList();
      return sec.copyWith(order: entry.key + 1, fields: reindexedFields);
    }).toList();
    return def.copyWith(sections: reindexedSections);
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_form);
    final prev = _undoStack.removeLast();
    setState(() {
      _form = prev;
      _syncMetadataControllers(prev);
      _hasUnsavedChanges = true;
    });
    widget.onChanged?.call(_form);
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_form);
    final next = _redoStack.removeLast();
    setState(() {
      _form = next;
      _syncMetadataControllers(next);
      _hasUnsavedChanges = true;
    });
    widget.onChanged?.call(_form);
  }

  void _addSection() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final newSec = FormSectionModel(
      id: 'sec_$ts',
      title: 'Section ${_form.sections.length + 1}',
      order: _form.sections.length + 1,
    );
    _mutateForm(
      _form.copyWith(
        sections: <FormSectionModel>[..._form.sections, newSec],
      ),
    );
    setState(() {
      _activeSectionId = newSec.id;
      _selectedFieldId = null;
    });
  }

  void _addBlueprint(
    FormWidgetBlueprint blueprint, {
    String? targetSectionId,
  }) {
    if (blueprint.sectionAction != null) {
      _addSection();
      return;
    }

    if (_form.sections.isEmpty) {
      _addSection();
    }

    final secId = targetSectionId ?? _activeSection?.id ?? _form.sections.first.id;
    final secIdx = _form.sections.indexWhere((s) => s.id == secId);
    if (secIdx == -1) return;

    final ts = DateTime.now().millisecondsSinceEpoch;
    final newField = blueprint.createField(
      uniqueId: 'field_$ts',
      order: _form.sections[secIdx].fields.length + 1,
      existingFieldKeys: _existingFieldKeys,
    );

    final updatedSections = List<FormSectionModel>.from(_form.sections);
    final targetSec = updatedSections[secIdx];
    updatedSections[secIdx] = targetSec.copyWith(
      fields: <FormDynamicFieldModel>[...targetSec.fields, newField],
    );

    _mutateForm(_form.copyWith(sections: updatedSections));
    setState(() {
      _activeSectionId = secId;
      _selectedFieldId = newField.id;
    });
  }

  void _updateSection(FormSectionModel updated) {
    final sections = _form.sections
        .map((s) => s.id == updated.id ? updated : s)
        .toList();
    _mutateForm(_form.copyWith(sections: sections), recordUndo: false);
  }

  void _moveSection(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _form.sections.length) return;
    final list = List<FormSectionModel>.from(_form.sections);
    final item = list.removeAt(index);
    list.insert(target, item);
    _mutateForm(_form.copyWith(sections: list));
  }

  void _deleteSection(String sectionId) {
    if (_form.sections.length <= 1) return;
    final list = _form.sections.where((s) => s.id != sectionId).toList();
    _mutateForm(_form.copyWith(sections: list));
    setState(() {
      if (_activeSectionId == sectionId) {
        _activeSectionId = list.first.id;
        _selectedFieldId = null;
      }
    });
  }

  void _updateField(FormDynamicFieldModel updated) {
    final sections = _form.sections.map((sec) {
      if (!sec.fields.any((f) => f.id == updated.id)) return sec;
      return sec.copyWith(
        fields: sec.fields
            .map((f) => f.id == updated.id ? updated : f)
            .toList(),
      );
    }).toList();
    _mutateForm(_form.copyWith(sections: sections), recordUndo: false);
  }

  void _moveField(String sectionId, int index, int delta) {
    final secIdx = _form.sections.indexWhere((s) => s.id == sectionId);
    if (secIdx == -1) return;
    final fields = List<FormDynamicFieldModel>.from(_form.sections[secIdx].fields);
    final target = index + delta;
    if (target < 0 || target >= fields.length) return;
    final item = fields.removeAt(index);
    fields.insert(target, item);
    final sections = List<FormSectionModel>.from(_form.sections);
    sections[secIdx] = sections[secIdx].copyWith(fields: fields);
    _mutateForm(_form.copyWith(sections: sections));
  }

  void _duplicateField(String sectionId, FormDynamicFieldModel field) {
    final secIdx = _form.sections.indexWhere((s) => s.id == sectionId);
    if (secIdx == -1) return;
    final ts = DateTime.now().millisecondsSinceEpoch;
    final keys = _existingFieldKeys;
    var candidateKey = '${field.effectiveFieldKey}_copy';
    var counter = 2;
    while (keys.contains(candidateKey.toLowerCase())) {
      candidateKey = '${field.effectiveFieldKey}_copy_$counter';
      counter++;
    }
    final clone = field.copyWith(
      id: 'field_$ts',
      label: '${field.label} (Copy)',
      fieldKey: candidateKey,
    );
    final fields = List<FormDynamicFieldModel>.from(_form.sections[secIdx].fields)
      ..add(clone);
    final sections = List<FormSectionModel>.from(_form.sections);
    sections[secIdx] = sections[secIdx].copyWith(fields: fields);
    _mutateForm(_form.copyWith(sections: sections));
    setState(() => _selectedFieldId = clone.id);
  }

  void _deleteField(String sectionId, String fieldId) {
    final secIdx = _form.sections.indexWhere((s) => s.id == sectionId);
    if (secIdx == -1) return;
    final fields = _form.sections[secIdx].fields
        .where((f) => f.id != fieldId)
        .toList();
    final sections = List<FormSectionModel>.from(_form.sections);
    sections[secIdx] = sections[secIdx].copyWith(fields: fields);
    _mutateForm(_form.copyWith(sections: sections));
    if (_selectedFieldId == fieldId) {
      setState(() => _selectedFieldId = null);
    }
  }

  void _applyImportedForm(FormDefinitionModel imported) {
    final merged = FormSchemaJsonImporter.mergeIntoExisting(
      existing: _form,
      imported: imported,
      allowGlobalSku: widget.config.allowGlobalSku,
    );
    _mutateForm(merged);
    setState(() {
      _syncMetadataControllers(merged);
      _activeSectionId = merged.sections.isNotEmpty
          ? merged.sections.first.id
          : null;
      _selectedFieldId = null;
    });
  }

  Future<void> _handleOpenConfiguration() async {
    final callback = widget.config.onOpenConfiguration;
    if (callback == null) return;
    final updated = await callback(_form);
    if (updated == null || !mounted) return;
    final merged = updated.copyWith(sections: _form.sections);
    _syncMetadataControllers(merged);
    _mutateForm(merged);
  }

  void _handlePublishTap() {
    final issues = FormContractValidator.validate(_form);
    if (issues.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (_) => SkinSyncFormContractDialog(
          form: _form,
          onImportForm: _applyImportedForm,
          onPickJsonFile: widget.config.onPickJsonFile,
        ),
      );
      return;
    }
    setState(() => _hasUnsavedChanges = false);
    widget.onPublish(_form.copyWith(status: FormStatus.published));
  }

  void _handleSaveDraftTap() {
    setState(() => _hasUnsavedChanges = false);
    widget.onSaveDraft(_form);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkinSyncFormUi.surfaceBg,
      appBar: _buildAppBar(),
      body: switch (_viewMode) {
        FormBuilderViewMode.builder => _buildBuilderWorkspace(),
        FormBuilderViewMode.appPreview => SkinSyncFormPreview(
          formDefinition: _form,
          formContext: _previewContext,
          initialValues: _previewAnswers,
          showHeaderBar: false,
          onDownloadPdf: widget.config.onDownloadPdf,
          onSharePdf: widget.config.onSharePdf,
        ),
        FormBuilderViewMode.pdfPreview => SkinSyncSignedPdfViewer(
          formDefinition: _form,
          submission: FormSubmissionModel(
            submissionId: 'draft_pdf_${_form.id}',
            templateId: _form.id,
            templateVersion: _form.version,
            status: FormSubmissionStatus.signed,
            submittedAt: DateTime.now(),
            responses: Map<String, dynamic>.from(_previewAnswers),
          ),
          formContext: _previewContext,
          subtitle: 'Live A4 MedSpa PDF generated directly from current builder schema',
          onDownload: widget.config.onDownloadPdf,
          onShare: widget.config.onSharePdf,
        ),
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final cfg = widget.config;
    return PreferredSize(
      preferredSize: const Size.fromHeight(60),
      child: Material(
        color: CustomColors.white,
        elevation: 0.8,
        child: SafeArea(
          bottom: false,
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: CustomColors.divider)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 1080;
                return Row(
                  children: <Widget>[
                    if (cfg.showBackButton)
                      IconButton(
                        tooltip: 'Back',
                        onPressed:
                            cfg.onBack ??
                            () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: CustomColors.navy,
                        ),
                      ),
                    if (cfg.onOpenConfiguration != null) ...<Widget>[
                      InkWell(
                        onTap: _handleOpenConfiguration,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isCompact ? 150 : 250,
                                ),
                                child: Text(
                                  _form.name.trim().isEmpty
                                      ? 'Untitled Form'
                                      : _form.name.trim(),
                                  style: SkinSyncFormUi.textStyle(
                                    size: 15.5,
                                    weight: FontWeight.w600,
                                    color: CustomColors.navy,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SkinSyncFormUi.badge(
                                label: _form.version,
                                background: CustomColors.offWhite,
                                foreground: CustomColors.navy,
                                borderColor: CustomColors.divider,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...<Widget>[
                      SizedBox(
                        width: isCompact ? 170 : 250,
                        child: TextField(
                          controller: _nameController,
                          style: SkinSyncFormUi.textStyle(
                            size: 15.5,
                            weight: FontWeight.w600,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText:
                                'Form Name (e.g. Clinic Telemedicine Consent)',
                            isDense: true,
                          ),
                          onChanged: (v) {
                            _mutateForm(
                              _form.copyWith(name: v),
                              recordUndo: false,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Form Version Number (e.g. v1.0, v2.0)',
                        child: SizedBox(
                          width: 78,
                          height: 32,
                          child: TextField(
                            controller: _versionController,
                            textAlign: TextAlign.center,
                            style: SkinSyncFormUi.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                              color: CustomColors.navy,
                            ),
                            decoration: InputDecoration(
                              hintText: 'v1.0',
                              hintStyle: SkinSyncFormUi.textStyle(
                                size: 11.5,
                                color: CustomColors.grey,
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: CustomColors.offWhite,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 7,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide: const BorderSide(
                                  color: CustomColors.divider,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide: const BorderSide(
                                  color: CustomColors.divider,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide: const BorderSide(
                                  color: CustomColors.purple,
                                  width: 1.4,
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              _mutateForm(
                                _form.copyWith(version: v),
                                recordUndo: false,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    if (!isCompact) ...<Widget>[
                      const SizedBox(width: 6),
                      SkinSyncFormUi.badge(
                        label: _form.status == FormStatus.published
                            ? 'PUBLISHED'
                            : (_hasUnsavedChanges
                                  ? 'DRAFT • UNSAVED'
                                  : 'DRAFT'),
                        background: _form.status == FormStatus.published
                            ? CustomColors.lightGreen
                            : CustomColors.lightPurple,
                        foreground: _form.status == FormStatus.published
                            ? CustomColors.green
                            : CustomColors.purple,
                      ),
                    ],
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (_viewMode ==
                                  FormBuilderViewMode.builder) ...<Widget>[
                                IconButton(
                                  tooltip: 'Undo',
                                  onPressed: _undoStack.isEmpty ? null : _undo,
                                  icon: const Icon(
                                    Icons.undo_rounded,
                                    size: 19,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Redo',
                                  onPressed: _redoStack.isEmpty ? null : _redo,
                                  icon: const Icon(
                                    Icons.redo_rounded,
                                    size: 19,
                                  ),
                                ),
                              ],
                              if (cfg.allowVersionHistory)
                                IconButton(
                                  tooltip: 'Version History',
                                  onPressed: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          SkinSyncFormVersionHistoryDialog(
                                            form: _form,
                                            onLoadVersions:
                                                cfg.onLoadVersionHistory,
                                            onRestoreVersion: (entry) {
                                              final restored = _form.copyWith(
                                                sections:
                                                    entry.sectionsSnapshot,
                                                version: entry.versionNumber,
                                                deliveryPolicy:
                                                    entry.deliveryPolicySnapshot ??
                                                    _form.deliveryPolicy,
                                                signingPolicy:
                                                    entry.signingPolicySnapshot ??
                                                    _form.signingPolicy,
                                              );
                                              _syncMetadataControllers(
                                                restored,
                                              );
                                              _mutateForm(restored);
                                            },
                                          ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.history_rounded,
                                    size: 19,
                                    color: CustomColors.purple,
                                  ),
                                ),
                              if (cfg.allowJsonImportExport) ...<Widget>[
                                IconButton(
                                  tooltip: 'Import Form JSON (.json / .md)',
                                  onPressed: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          SkinSyncFormContractDialog(
                                            form: _form,
                                            initialImportMode: true,
                                            onImportForm: _applyImportedForm,
                                            onPickJsonFile: cfg.onPickJsonFile,
                                          ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.file_open_outlined,
                                    size: 19,
                                    color: CustomColors.purple,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Validate Contract & View JSON',
                                  onPressed: () {
                                    showDialog<void>(
                                      context: context,
                                      builder: (_) =>
                                          SkinSyncFormContractDialog(
                                            form: _form,
                                            onImportForm: _applyImportedForm,
                                            onPickJsonFile: cfg.onPickJsonFile,
                                          ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.fact_check_outlined,
                                    size: 19,
                                    color: CustomColors.purple,
                                  ),
                                ),
                              ],
                              if (cfg.headerMetadataSlot != null) ...<Widget>[
                                const SizedBox(width: 6),
                                cfg.headerMetadataSlot!,
                              ],
                              if (cfg.onOpenConfiguration != null) ...<Widget>[
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  key: const ValueKey<String>(
                                    'builder_form_configuration_btn',
                                  ),
                                  onPressed: _handleOpenConfiguration,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: CustomColors.purple,
                                    backgroundColor: CustomColors.lightPurple
                                        .withValues(alpha: 0.45),
                                    side: BorderSide(
                                      color: CustomColors.purple.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    'Form Configuration',
                                    style: SkinSyncFormUi.textStyle(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: CustomColors.purple,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: CustomColors.offWhite,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: CustomColors.divider,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    _modeSegment(
                                      FormBuilderViewMode.builder,
                                      Icons.build_circle_outlined,
                                      'Builder',
                                    ),
                                    _modeSegment(
                                      FormBuilderViewMode.appPreview,
                                      Icons.smartphone_rounded,
                                      'App Preview',
                                    ),
                                    _modeSegment(
                                      FormBuilderViewMode.pdfPreview,
                                      Icons.picture_as_pdf_rounded,
                                      'PDF Output',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton(
                                onPressed: cfg.isSaving
                                    ? null
                                    : _handleSaveDraftTap,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: CustomColors.navy,
                                  side: const BorderSide(
                                    color: CustomColors.divider,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  cfg.saveDraftLabel,
                                  style: SkinSyncFormUi.textStyle(
                                    size: 12.5,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: cfg.isSaving
                                    ? null
                                    : _handlePublishTap,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: CustomColors.purple,
                                  foregroundColor: CustomColors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: cfg.isSaving
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: CustomColors.white,
                                        ),
                                      )
                                    : Text(
                                        cfg.publishLabel,
                                        style: SkinSyncFormUi.textStyle(
                                          size: 12.5,
                                          weight: FontWeight.w600,
                                          color: CustomColors.white,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeSegment(FormBuilderViewMode mode, IconData icon, String label) {
    final active = _viewMode == mode;
    return InkWell(
      onTap: () => setState(() => _viewMode = mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? CustomColors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active
              ? <BoxShadow>[
                  BoxShadow(
                    color: CustomColors.navy.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: active ? CustomColors.purple : CustomColors.grey,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
                color: active ? CustomColors.purple : CustomColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 3-PANE BUILDER WORKSPACE
  // ===========================================================================

  Widget _buildBuilderWorkspace() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final showInlineInspector = constraints.maxWidth >= 1060;
        final paletteWidth = constraints.maxWidth >= 1400
            ? 340.0
            : (constraints.maxWidth < 900 ? 272.0 : 316.0);
        return Row(
          children: <Widget>[
            _buildLeftPalette(width: paletteWidth),
            Expanded(child: _buildCenterCanvas()),
            if (showInlineInspector)
              SkinSyncFormInspector(
                form: _form,
                selectedSection: _activeSection,
                selectedField: _selectedField,
                allFields: _allFields,
                allowGlobalSku: widget.config.allowGlobalSku,
                onOpenConfiguration: widget.config.onOpenConfiguration != null
                    ? _handleOpenConfiguration
                    : null,
                customTriggers: widget.config.customTriggers,
                onCreateCustomTrigger: widget.config.onCreateCustomTrigger,
                onUpdateForm: (updated) {
                  _syncMetadataControllers(updated);
                  _mutateForm(updated, recordUndo: false);
                },
                onUpdateSection: _updateSection,
                onUpdateField: _updateField,
                onBackToFormSettings: () =>
                    setState(() => _selectedFieldId = null),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLeftPalette({double width = 316}) {
    final grouped = FormWidgetLibraryCatalog.groupedByCategory(
      searchQuery: _searchQuery,
    );
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: CustomColors.white,
        border: Border(right: BorderSide(color: CustomColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Widget Library (${FormWidgetLibraryCatalog.allWidgets.length})',
                        style: SkinSyncFormUi.textStyle(
                          size: 15,
                          weight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        setState(() {
                          if (_expandedCategories.length ==
                              FormWidgetLibraryCategory.values.length) {
                            _expandedCategories.clear();
                          } else {
                            _expandedCategories.addAll(
                              FormWidgetLibraryCategory.values,
                            );
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Text(
                          _expandedCategories.length ==
                                  FormWidgetLibraryCategory.values.length
                              ? 'Collapse All'
                              : 'Expand All',
                          style: SkinSyncFormUi.textStyle(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: CustomColors.purple,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Drag onto any section or click + to insert.',
                  style: SkinSyncFormUi.textStyle(
                    size: 11,
                    color: CustomColors.grey,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  style: SkinSyncFormUi.textStyle(size: 12),
                  decoration: SkinSyncFormUi.inputDecoration(
                    hintText: 'Search widgets or keys (clinic.name, payment.*)...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 17,
                      color: CustomColors.grey,
                    ),
                    suffixIcon: isSearching
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 15),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: CustomColors.divider),
          Expanded(
            child: grouped.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No widgets match "$_searchQuery"',
                        style: SkinSyncFormUi.textStyle(
                          size: 12.5,
                          color: CustomColors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(10),
                    children: grouped.entries.map((entry) {
                      final cat = entry.key;
                      final widgets = entry.value;
                      final isExpanded =
                          isSearching || _expandedCategories.contains(cat);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: CustomColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: CustomColors.divider),
                        ),
                        child: Column(
                          children: <Widget>[
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (_expandedCategories.contains(cat)) {
                                    _expandedCategories.remove(cat);
                                  } else {
                                    _expandedCategories.add(cat);
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Icon(
                                        cat.icon,
                                        size: 16,
                                        color: CustomColors.purple,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            cat.title,
                                            softWrap: true,
                                            style: SkinSyncFormUi.textStyle(
                                              size: 12.5,
                                              weight: FontWeight.w600,
                                              height: 1.3,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            cat.subtitle,
                                            softWrap: true,
                                            style: SkinSyncFormUi.textStyle(
                                              size: 11,
                                              color: CustomColors.grey,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 1),
                                      child: Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: CustomColors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (isExpanded) ...<Widget>[
                              const Divider(
                                height: 1,
                                color: CustomColors.divider,
                              ),
                              for (var i = 0; i < widgets.length; i++) ...<Widget>[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    color: CustomColors.divider.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                _buildBlueprintTile(widgets[i]),
                              ],
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlueprintTile(FormWidgetBlueprint bp) {
    final tile = InkWell(
      onTap: () => _addBlueprint(bp),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: CustomColors.lightPurple,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(bp.icon, size: 15, color: CustomColors.purple),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    bp.title,
                    softWrap: true,
                    style: SkinSyncFormUi.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bp.subtitle,
                    softWrap: true,
                    style: SkinSyncFormUi.textStyle(
                      size: 11,
                      color: CustomColors.grey,
                      height: 1.35,
                    ),
                  ),
                  if (bp.badge != null) ...<Widget>[
                    const SizedBox(height: 6),
                    SkinSyncFormUi.badge(label: bp.badge!),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.add_circle_outline_rounded,
                size: 17,
                color: CustomColors.purple,
              ),
            ),
          ],
        ),
      ),
    );

    return Draggable<FormWidgetBlueprint>(
      data: bp,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 290,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: CustomColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: CustomColors.purple, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(bp.icon, size: 16, color: CustomColors.purple),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  bp.title,
                  softWrap: true,
                  style: SkinSyncFormUi.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      child: tile,
    );
  }

  Widget _buildCenterCanvas() {
    return GestureDetector(
      onTap: () => setState(() => _selectedFieldId = null),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          if (widget.config.onOpenConfiguration == null) ...<Widget>[
            _buildListingDetailsCard(),
            const SizedBox(height: 16),
          ],
          SkinSyncFormDocumentHeader(
            formDefinition: _form,
            formContext: _previewClinicBranding
                ? _previewContext
                : const FormContextHolder(),
            showBuilderLockBadge: true,
            builderBannerTrailing: _buildHeaderBrandingPreviewToggle(),
          ),
          const SizedBox(height: 18),
          ..._form.sections.asMap().entries.map(
            (entry) => _buildSectionCard(entry.key, entry.value),
          ),
          const SizedBox(height: 8),
          Center(
            child: OutlinedButton.icon(
              onPressed: _addSection,
              style: OutlinedButton.styleFrom(
                foregroundColor: CustomColors.purple,
                side: const BorderSide(color: CustomColors.purple),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                'Add New Section',
                style: SkinSyncFormUi.textStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: CustomColors.purple,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHeaderBrandingPreviewToggle() {
    Widget chip({required bool clinicMode, required String label}) {
      final active = _previewClinicBranding == clinicMode;
      return InkWell(
        onTap: () => setState(() => _previewClinicBranding = clinicMode),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: active ? CustomColors.purple : CustomColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? CustomColors.purple : CustomColors.divider,
            ),
          ),
          child: Text(
            label,
            style: SkinSyncFormUi.textStyle(
              size: 10.5,
              weight: FontWeight.w600,
              color: active ? CustomColors.white : CustomColors.navy,
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: <Widget>[
        chip(clinicMode: true, label: 'Clinic Context'),
        chip(clinicMode: false, label: 'SkinSync Ai Fallback'),
      ],
    );
  }

  Widget _buildListingDetailsCard() {
    return Container(
      decoration: BoxDecoration(
        color: CustomColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CustomColors.divider),
        boxShadow: CustomColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            onTap: () => setState(
              () => _showListingDetailsCard = !_showListingDetailsCard,
            ),
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(14),
              bottom: Radius.circular(_showListingDetailsCard ? 0 : 14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.list_alt_rounded,
                    size: 17,
                    color: CustomColors.purple,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          'Form Listing Details',
                          style: SkinSyncFormUi.textStyle(
                            size: 13.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                        SkinSyncFormUi.badge(
                          label: 'For Listings & Tables',
                          background: CustomColors.offWhite,
                          foreground: CustomColors.grey,
                          borderColor: CustomColors.divider,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _showListingDetailsCard
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: CustomColors.grey,
                  ),
                ],
              ),
            ),
          ),
          if (_showListingDetailsCard) ...<Widget>[
            const Divider(height: 1, color: CustomColors.divider),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Form Name',
                              style: SkinSyncFormUi.textStyle(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: CustomColors.grey,
                              ),
                            ),
                            const SizedBox(height: 5),
                            TextField(
                              controller: _nameController,
                              style: SkinSyncFormUi.textStyle(size: 13),
                              decoration: SkinSyncFormUi.inputDecoration(
                                hintText:
                                    'e.g. Neurotoxin Informed Consent',
                              ),
                              onChanged: (v) {
                                _mutateForm(
                                  _form.copyWith(name: v),
                                  recordUndo: false,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Version Number',
                              style: SkinSyncFormUi.textStyle(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: CustomColors.grey,
                              ),
                            ),
                            const SizedBox(height: 5),
                            TextField(
                              controller: _versionController,
                              style: SkinSyncFormUi.textStyle(size: 13),
                              decoration: SkinSyncFormUi.inputDecoration(
                                hintText: 'v1.0',
                              ),
                              onChanged: (v) {
                                _mutateForm(
                                  _form.copyWith(version: v),
                                  recordUndo: false,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Listing Description (Shown in form lists only — hidden inside the document)',
                    style: SkinSyncFormUi.textStyle(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: CustomColors.grey,
                    ),
                  ),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _descriptionController,
                    maxLines: 2,
                    style: SkinSyncFormUi.textStyle(size: 12.5),
                    decoration: SkinSyncFormUi.inputDecoration(
                      hintText:
                          'Short internal summary for form tables, search, and selection modals...',
                    ),
                    onChanged: (v) {
                      _mutateForm(
                        _form.copyWith(description: v),
                        recordUndo: false,
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.place_outlined,
                        size: 14,
                        color: CustomColors.purple,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Where This Form Opens (Workflow Placement)',
                          style: SkinSyncFormUi.textStyle(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: CustomColors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SkinSyncFormPlacementSelector(
                    selectedContexts: _form.supportedContexts,
                    compact: true,
                    onChanged: (next) {
                      _mutateForm(
                        _form.copyWith(supportedContexts: next),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionCard(int sectionIndex, FormSectionModel section) {
    final isSelectedSection =
        _activeSectionId == section.id && _selectedFieldId == null;

    return DragTarget<FormWidgetBlueprint>(
      onAcceptWithDetails: (details) =>
          _addBlueprint(details.data, targetSectionId: section.id),
      builder: (context, candidateData, _) {
        final isHovering = candidateData.isNotEmpty;
        return Container(
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: CustomColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isHovering || isSelectedSection
                  ? CustomColors.purple
                  : CustomColors.divider,
              width: isHovering || isSelectedSection ? 1.8 : 1,
            ),
            boxShadow: CustomColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Section Header
              InkWell(
                onTap: () {
                  setState(() {
                    _activeSectionId = section.id;
                    _selectedFieldId = null;
                  });
                },
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelectedSection
                        ? CustomColors.lightPurple.withValues(alpha: 0.6)
                        : CustomColors.offWhite.withValues(alpha: 0.6),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                    border: const Border(
                      bottom: BorderSide(color: CustomColors.divider),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      SkinSyncFormUi.badge(
                        label: 'Section ${sectionIndex + 1}',
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              section.title,
                              style: SkinSyncFormUi.textStyle(
                                size: 15,
                                weight: FontWeight.w600,
                              ),
                            ),
                            if (section.description != null &&
                                section.description!.trim().isNotEmpty)
                              Text(
                                section.description!,
                                style: SkinSyncFormUi.textStyle(
                                  size: 11.5,
                                  color: CustomColors.grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Move section up',
                        onPressed: sectionIndex == 0
                            ? null
                            : () => _moveSection(sectionIndex, -1),
                        icon: const Icon(Icons.arrow_upward_rounded, size: 17),
                      ),
                      IconButton(
                        tooltip: 'Move section down',
                        onPressed: sectionIndex == _form.sections.length - 1
                            ? null
                            : () => _moveSection(sectionIndex, 1),
                        icon: const Icon(
                          Icons.arrow_downward_rounded,
                          size: 17,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete section',
                        onPressed: _form.sections.length <= 1
                            ? null
                            : () => _deleteSection(section.id),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                          color: CustomColors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Section Fields
              Padding(
                padding: const EdgeInsets.all(14),
                child: section.fields.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        decoration: BoxDecoration(
                          color: CustomColors.offWhite,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: CustomColors.divider),
                        ),
                        child: Text(
                          'Drag a widget here or click any widget in the left library.',
                          textAlign: TextAlign.center,
                          style: SkinSyncFormUi.textStyle(
                            size: 12.5,
                            color: CustomColors.grey,
                          ),
                        ),
                      )
                    : Column(
                        children: section.fields.asMap().entries.map((fe) {
                          return _buildCanvasFieldCard(
                            section.id,
                            fe.key,
                            section.fields.length,
                            fe.value,
                          );
                        }).toList(),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCanvasFieldCard(
    String sectionId,
    int fieldIndex,
    int totalInSection,
    FormDynamicFieldModel field,
  ) {
    final isSelected = _selectedFieldId == field.id;
    final bindingKey = field.profileMapping ?? field.dataBinding?.entityKey;

    return GestureDetector(
      onTap: () {
        setState(() {
          _activeSectionId = sectionId;
          _selectedFieldId = field.id;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? CustomColors.lightPurple.withValues(alpha: 0.28)
              : CustomColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? CustomColors.purple : CustomColors.divider,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Field meta toolbar
            Row(
              children: <Widget>[
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      SkinSyncFormUi.badge(
                        label: field.type.label,
                        background: CustomColors.offWhite,
                        foreground: CustomColors.navy,
                        borderColor: CustomColors.divider,
                      ),
                      if (bindingKey != null && bindingKey.isNotEmpty)
                        SkinSyncFormUi.badge(
                          label: bindingKey,
                          icon: Icons.cable_rounded,
                        ),
                      if (field.visibility != null)
                        SkinSyncFormUi.badge(
                          label: 'Conditional',
                          background: CustomColors.lightYellow,
                          foreground: CustomColors.yellow,
                          icon: Icons.rule_rounded,
                        ),
                      if (field.columnSpan == 2)
                        SkinSyncFormUi.badge(
                          label: '1/2 Width',
                          background: CustomColors.lightBlue,
                          foreground: CustomColors.blue,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Move up',
                  visualDensity: VisualDensity.compact,
                  onPressed: fieldIndex == 0
                      ? null
                      : () => _moveField(sectionId, fieldIndex, -1),
                  icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 18),
                ),
                IconButton(
                  tooltip: 'Move down',
                  visualDensity: VisualDensity.compact,
                  onPressed: fieldIndex == totalInSection - 1
                      ? null
                      : () => _moveField(sectionId, fieldIndex, 1),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ),
                IconButton(
                  tooltip: 'Duplicate field',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _duplicateField(sectionId, field),
                  icon: const Icon(Icons.copy_outlined, size: 16),
                ),
                IconButton(
                  tooltip: 'Delete field',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _deleteField(sectionId, field.id),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: CustomColors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Non-interactive WYSIWYG preview of the field using the shared renderer
            IgnorePointer(
              child: FormWidgetRendererDispatcher.renderField(
                context: context,
                field: field,
                value:
                    _previewAnswers[field.id] ??
                    _previewAnswers[field.effectiveFieldKey],
                onChanged: (_) {},
                isReadOnly: true,
                formContext: _previewContext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
