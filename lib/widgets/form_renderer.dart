import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../bindings/binding_resolver.dart';
import '../engine/conditional_logic_engine.dart';
import '../engine/permission_resolver.dart';
import '../engine/validation_engine.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import 'form_document_header.dart';
import 'widgets_registry.dart';

class SkinSyncFormRenderer extends StatefulWidget {
  const SkinSyncFormRenderer({
    required this.formDefinition,
    required this.formContext,
    this.initialValues = const <String, dynamic>{},
    this.isReadOnly = false,
    this.audienceRole = FormAudienceRole.patient,
    this.shrinkWrap = false,
    this.physics,
    this.showHeader = true,
    this.showListingDescription = false,
    this.onValuesChanged,
    this.onSubmit,
    this.onSubmissionResult,
    this.onOpenSamplePdf,
    this.submitLabel,
    super.key,
  });

  final FormDefinitionModel formDefinition;
  final FormContextHolder formContext;
  final Map<String, dynamic> initialValues;
  final bool isReadOnly;
  final FormAudienceRole audienceRole;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final bool showHeader;

  /// Listing description is intended for form management tables/lists only and
  /// is hidden inside rendered documents by default.
  final bool showListingDescription;
  final ValueChanged<Map<String, dynamic>>? onValuesChanged;
  final ValueChanged<Map<String, dynamic>>? onSubmit;

  /// Rich callback emitting a full [FormSubmissionResult] containing answers,
  /// extracted signatures/initials, resolved context snapshot, and PDF helper.
  final ValueChanged<FormSubmissionResult>? onSubmissionResult;

  /// Optional callback invoked when a patient taps "Open sample PDF" on an
  /// E-SIGN [FormDynamicFieldType.documentAccessCheck] field. Return `true`
  /// when the sample PDF opened cleanly, or `false` to reveal clinic contact
  /// fallback guidance. When omitted, the SDK generates and previews an
  /// in-memory sample PDF using [MedSpaPdfGenerator.generateSampleAccessPdf].
  final Future<bool> Function(FormDynamicFieldModel field, String? samplePdfUrl)?
  onOpenSamplePdf;
  final String? submitLabel;

  @override
  State<SkinSyncFormRenderer> createState() => SkinSyncFormRendererState();
}

class SkinSyncFormRendererState extends State<SkinSyncFormRenderer> {
  final Map<String, dynamic> _formValues = <String, dynamic>{};
  final Map<String, String> _errors = <String, String>{};

  Map<String, dynamic> get currentValues => Map<String, dynamic>.from(_formValues);

  @override
  void initState() {
    super.initState();
    _initializeValues();
  }

  void _initializeValues() {
    for (final section in widget.formDefinition.sections) {
      for (final field in section.fields) {
        final fieldKey = field.effectiveFieldKey;
        // Enforce never-precheck guard for editable attestation / E-SIGN access fields
        if (field.type == FormDynamicFieldType.attestationCheckboxes &&
            (field.attestationConfig?.neverPrecheck ?? true) &&
            !widget.isReadOnly) {
          continue;
        }
        if (field.type == FormDynamicFieldType.documentAccessCheck &&
            (field.accessCheckConfig?.neverPrecheck ?? true) &&
            !widget.isReadOnly) {
          continue;
        }
        if (widget.initialValues.containsKey(fieldKey)) {
          _formValues[fieldKey] = widget.initialValues[fieldKey];
        } else if (widget.initialValues.containsKey(field.id)) {
          _formValues[fieldKey] = widget.initialValues[field.id];
        } else {
          final resolved = FormsBindingResolver.resolveFieldValue(
            field.profileMapping ?? field.dataBinding?.entityKey,
            field.defaultValue,
            widget.formContext,
          );
          if (resolved != null) {
            _formValues[fieldKey] = resolved;
          }
        }
      }
    }
  }

  void _updateFieldValue(String key, dynamic value) {
    setState(() {
      _formValues[key] = value;
      _errors.remove(key);
    });
    widget.onValuesChanged?.call(Map<String, dynamic>.from(_formValues));
  }

  Map<String, dynamic> _conditionalLookupValues() {
    final merged = Map<String, dynamic>.from(_formValues);
    for (final section in widget.formDefinition.sections) {
      for (final field in section.fields) {
        final fieldKey = field.effectiveFieldKey;
        if (_formValues.containsKey(fieldKey) &&
            field.id.isNotEmpty &&
            !merged.containsKey(field.id)) {
          merged[field.id] = _formValues[fieldKey];
        } else if (_formValues.containsKey(field.id) &&
            !merged.containsKey(fieldKey)) {
          merged[fieldKey] = _formValues[field.id];
        }
      }
    }
    return merged;
  }

  bool validateAndSubmit() {
    final newErrors = <String, String>{};
    final condValues = _conditionalLookupValues();
    for (final section in widget.formDefinition.sections) {
      if (!FormsPermissionResolver.isSectionVisible(section, widget.audienceRole)) {
        continue;
      }
      if (!FormsConditionalEngine.evaluateVisibility(
        section.visibility,
        condValues,
        formContext: widget.formContext,
      )) {
        continue;
      }

      for (final field in section.fields) {
        if (!FormsPermissionResolver.isFieldVisible(field, widget.audienceRole)) {
          continue;
        }
        if (!FormsConditionalEngine.evaluateVisibility(
          field.visibility,
          condValues,
          formContext: widget.formContext,
        )) {
          continue;
        }
        final fieldKey = field.effectiveFieldKey;
        final value = _formValues[fieldKey];
        final forceRequired = FormsConditionalEngine.evaluatesToRequired(
          field.visibility,
          condValues,
          formContext: widget.formContext,
        );
        final err = FormsValidationEngine.validateField(
          field,
          value,
          forceRequired: forceRequired,
        );
        if (err != null) {
          newErrors[fieldKey] = err;
        }
      }
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(newErrors);
    });
    if (newErrors.isEmpty) {
      final result = buildSubmissionResult();
      widget.onSubmit?.call(Map<String, dynamic>.from(_formValues));
      widget.onSubmissionResult?.call(result);
      return true;
    }
    return false;
  }

  /// Builds a structured [FormSubmissionResult] from current form values,
  /// signatures, and resolved context bindings (also useful for live PDF export).
  FormSubmissionResult buildSubmissionResult() {
    final now = DateTime.now();
    final extractedSignatures = <String, String>{};
    final extractedInitials = <String, String>{};

    for (final section in widget.formDefinition.sections) {
      for (final field in section.fields) {
        final key = field.effectiveFieldKey;
        final raw = _formValues[key];
        if (raw == null) continue;
        final strVal = raw.toString().trim();
        if (strVal.isEmpty) continue;
        if (field.type == FormDynamicFieldType.signature) {
          final roleKey = field.signerRole.value;
          extractedSignatures[roleKey] = strVal;
          extractedSignatures[key] = strVal;
        } else if (field.type == FormDynamicFieldType.initials) {
          extractedInitials[key] = strVal;
        }
      }
    }

    final snapshot = widget.formContext.toFlatStringMap();
    final submittedByName =
        (widget.audienceRole == FormAudienceRole.provider
                ? widget.formContext.resolveValue('provider.name')
                : widget.formContext.resolveValue('patient.full_name'))
            ?.toString();

    final submission = FormSubmissionModel(
      submissionId: 'sub_${now.millisecondsSinceEpoch}',
      templateId: widget.formDefinition.id,
      templateVersionId: widget.formDefinition.versionId ?? 'ver_current',
      templateVersion: widget.formDefinition.version,
      status: extractedSignatures.isNotEmpty
          ? FormSubmissionStatus.signed
          : FormSubmissionStatus.submitted,
      submittedByRole: widget.audienceRole,
      submittedByName: submittedByName,
      submittedAt: now,
      responses: Map<String, dynamic>.from(_formValues),
      signatures: extractedSignatures,
      initials: extractedInitials,
      auditMetadata: <String, dynamic>{
        'template_sku': widget.formDefinition.globalSku,
        'template_version': widget.formDefinition.version,
        'submitted_role': widget.audienceRole.value,
        'signed_at_iso': now.toUtc().toIso8601String(),
        'resolved_context_snapshot': snapshot,
      },
    );

    return FormSubmissionResult(
      formDefinition: widget.formDefinition,
      submission: submission,
      formContext: widget.formContext,
      resolvedContextSnapshot: snapshot,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.formDefinition.sections.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(context.w(24)),
          child: Text(
            'No sections or fields configured in this form definition.',
            style: CustomFonts.interGrey14w400,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final condValues = _conditionalLookupValues();
    final visibleSections = widget.formDefinition.sections.where((section) {
      if (!FormsPermissionResolver.isSectionVisible(section, widget.audienceRole)) {
        return false;
      }
      return FormsConditionalEngine.evaluateVisibility(
        section.visibility,
        condValues,
        formContext: widget.formContext,
      );
    }).toList();

    return ListView(
      shrinkWrap: widget.shrinkWrap,
      physics: widget.physics,
      padding: EdgeInsets.all(context.w(16)),
      children: [
        if (widget.showHeader) ...[
          SkinSyncFormDocumentHeader(
            formDefinition: widget.formDefinition,
            formContext: widget.formContext,
          ),
          if (widget.showListingDescription &&
              widget.formDefinition.description != null &&
              widget.formDefinition.description!.trim().isNotEmpty) ...[
            SizedBox(height: context.h(10)),
            Text(
              FormsBindingResolver.parseTemplateString(
                widget.formDefinition.description!,
                widget.formContext,
              ),
              style: CustomFonts.interGrey14w400,
            ),
          ],
          SizedBox(height: context.h(18)),
        ],
        ...visibleSections.map((section) {
          return Container(
            margin: EdgeInsets.only(bottom: context.h(18)),
            padding: EdgeInsets.all(context.w(16)),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(context.r(16)),
              border: Border.all(color: CustomColors.divider),
              boxShadow: AppShadows.card(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  FormsBindingResolver.parseTemplateString(
                    section.title,
                    widget.formContext,
                  ),
                  style: CustomFonts.interDarkGrey18w600.copyWith(
                    color: CustomColors.purple,
                  ),
                ),
                if (section.description != null &&
                    section.description!.trim().isNotEmpty) ...[
                  SizedBox(height: context.h(4)),
                  Text(
                    FormsBindingResolver.parseTemplateString(
                      section.description!,
                      widget.formContext,
                    ),
                    style: CustomFonts.interGrey13w400,
                  ),
                ],
                Divider(height: context.h(24), color: CustomColors.divider),
                ...section.fields.map((field) {
                  if (!FormsPermissionResolver.isFieldVisible(
                    field,
                    widget.audienceRole,
                  )) {
                    return const SizedBox.shrink();
                  }
                  if (!FormsConditionalEngine.evaluateVisibility(
                    field.visibility,
                    condValues,
                    formContext: widget.formContext,
                  )) {
                    return const SizedBox.shrink();
                  }

                  final fieldKey = field.effectiveFieldKey;
                  final isEditable = FormsPermissionResolver.canEditField(
                    field,
                    widget.audienceRole,
                    widget.isReadOnly,
                  );

                  final parsedLabel = FormsBindingResolver.parseTemplateString(
                    field.label,
                    widget.formContext,
                  );
                  final parsedHelp = field.helpText != null
                      ? FormsBindingResolver.parseTemplateString(
                          field.helpText!,
                          widget.formContext,
                        )
                      : null;
                  final forceRequired =
                      FormsConditionalEngine.evaluatesToRequired(
                        field.visibility,
                        condValues,
                        formContext: widget.formContext,
                      );
                  final parsedField = field.copyWith(
                    label: parsedLabel,
                    helpText: parsedHelp,
                    isRequired: field.isRequired || forceRequired,
                  );

                  return FormWidgetRendererDispatcher.renderField(
                    context: context,
                    field: parsedField,
                    value: _formValues[fieldKey],
                    onChanged: (val) => _updateFieldValue(fieldKey, val),
                    isReadOnly: !isEditable,
                    errorText: _errors[fieldKey],
                    formContext: widget.formContext,
                    onOpenSamplePdf: widget.onOpenSamplePdf,
                  );
                }),
              ],
            ),
          );
        }),
        if (!widget.isReadOnly &&
            (widget.onSubmit != null || widget.onSubmissionResult != null)) ...[
          SizedBox(height: context.h(8)),
          CustomButton(
            text: (widget.submitLabel?.trim().isNotEmpty ?? false)
                ? widget.submitLabel!.trim()
                : ((widget.formDefinition.submitLabel?.trim().isNotEmpty ??
                        false)
                    ? widget.formDefinition.submitLabel!.trim()
                    : 'Submit Form'),
            backgroundColor: CustomColors.navy,
            icon: Icons.check_circle_outline_rounded,
            onPressed: validateAndSubmit,
          ),
        ],
      ],
    );
  }
}
