import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../bindings/binding_resolver.dart';
import '../engine/conditional_logic_engine.dart';
import '../engine/permission_resolver.dart';
import '../engine/profile_sharing_subset_filter.dart';
import '../engine/validation_engine.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import 'form_document_header.dart';
import 'signature_pad_field.dart';
import 'widgets_registry.dart';

class SkinSyncFormRenderer extends StatefulWidget {
  const SkinSyncFormRenderer({
    required this.formDefinition,
    required this.formContext,
    this.initialValues = const <String, dynamic>{},
    this.existingSubmission,
    this.completedSigners = const <FormSignerRole>[],
    this.isReadOnly = false,
    this.audienceRole = FormAudienceRole.patient,
    this.shrinkWrap = false,
    this.physics,
    this.showHeader = true,
    this.showSigningProgressBanner = true,
    this.showListingDescription = false,
    this.showValidationSnackBar = true,
    this.autoScrollToFirstError = true,
    this.sharingScopes,
    this.stampedClinicName,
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

  /// Existing partially signed or finalized submission record for multi-party
  /// co-signature workflows. When provided, prior signers' answers & signatures
  /// are pre-populated and locked read-only according to [FormSigningPolicy].
  final FormSubmissionModel? existingSubmission;

  /// Optional explicit list of signer roles that have already completed signing
  /// (merged with [existingSubmission.completedSigners]).
  final List<FormSignerRole> completedSigners;

  final bool isReadOnly;
  final FormAudienceRole audienceRole;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final bool showHeader;
  final bool showSigningProgressBanner;

  /// Listing description is intended for form management tables/lists only and
  /// is hidden inside rendered documents by default.
  final bool showListingDescription;

  /// Whether to display a bottom floating SnackBar summarizing validation
  /// errors when the user taps submit with missing/invalid required fields.
  final bool showValidationSnackBar;

  /// Whether to smoothly scroll to the first invalid field on failed submit.
  final bool autoScrollToFirstError;

  /// Optional Patient Profile Sharing Permission (`v1.1`) scopes. When supplied
  /// for an intake form (`SS-NPI-V12`), only authorized sections, responses,
  /// and context keys are rendered — unchecked scopes are strictly omitted and
  /// surfaced as "Not shared by patient".
  final ProfileSharingScopeSet? sharingScopes;

  /// Optional receiving clinic name stamped onto a clinic-shared intake copy
  /// without mutating the patient's master unshared intake profile.
  final String? stampedClinicName;
  final ValueChanged<Map<String, dynamic>>? onValuesChanged;
  final ValueChanged<Map<String, dynamic>>? onSubmit;

  /// Rich callback emitting a full [FormSubmissionResult] containing answers,
  /// extracted signatures/initials, resolved context snapshot, multi-party
  /// signer progress (`shouldGenerateFinalPdf`), and PDF helper.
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
  final Map<String, String> _errorFieldLabels = <String, String>{};
  final Map<String, GlobalKey> _fieldKeys = <String, GlobalKey>{};
  final ScrollController _scrollController = ScrollController();
  FilteredIntakeShareBundle? _shareBundle;

  Map<String, dynamic> get currentValues => Map<String, dynamic>.from(_formValues);

  FormDefinitionModel get _effectiveDefinition =>
      _shareBundle?.filteredDefinition ?? widget.formDefinition;

  FormContextHolder get _effectiveContext =>
      _shareBundle?.redactedContext ?? widget.formContext;

  FormSigningPolicy get _effectivePolicy {
    final base = _effectiveDefinition.effectiveSigningPolicy;
    if (base.requiredSigners.isNotEmpty) return base;
    final subSigners = widget.existingSubmission?.requiredSigners ?? const [];
    if (subSigners.isNotEmpty) {
      return base.copyWith(requiredSigners: subSigners);
    }
    return base;
  }

  bool get _hasSkinSyncAdminSigner {
    if (_effectivePolicy.requiredSigners.any((r) => r.isAutoSignedByDefault)) {
      return true;
    }
    for (final section in _effectiveDefinition.sections) {
      for (final field in section.fields) {
        if (field.type == FormDynamicFieldType.signature &&
            field.signerRole.isAutoSignedByDefault) {
          return true;
        }
      }
    }
    return false;
  }

  String get _resolvedAdminSignerName {
    final resolved =
        _effectiveContext.resolveValue('form.skinsync_signer_name') ??
        _effectiveContext.resolveValue('skinsync_signer_name');
    final str = resolved?.toString().trim() ?? '';
    return str.isNotEmpty ? str : SkinSyncSignatureCodec.defaultAdminSignatureName;
  }

  String get _resolvedAdminSignerTitle {
    final resolved =
        _effectiveContext.resolveValue('form.skinsync_signer_title') ??
        _effectiveContext.resolveValue('skinsync_signer_title');
    final str = resolved?.toString().trim() ?? '';
    return str.isNotEmpty ? str : SkinSyncSignatureCodec.defaultAdminSignatureTitle;
  }

  String get _resolvedAdminLegalEmail {
    final resolved =
        _effectiveContext.resolveValue('form.skinsync_signer_email') ??
        _effectiveContext.resolveValue('skinsync_signer_email') ??
        _effectiveContext.resolveValue('form.skinsync_legal_email') ??
        _effectiveContext.resolveValue('skinsync_legal_email');
    final str = resolved?.toString().trim() ?? '';
    return str.isNotEmpty ? str : SkinSyncDefaultAdminSigner.legalEmail;
  }

  Set<FormSignerRole> get _priorCompletedSigners {
    final result = <FormSignerRole>{
      ...widget.completedSigners,
      ...?widget.existingSubmission?.completedSigners,
    };
    if (_hasSkinSyncAdminSigner) {
      result.add(FormSignerRole.skinsyncAdmin);
    }
    final existingSigs = widget.existingSubmission?.signatures;
    if (existingSigs != null) {
      for (final entry in existingSigs.entries) {
        if (!SkinSyncSignatureCodec.hasSignatureValue(entry.value)) continue;
        final parsed = FormSignerRole.tryFromString(entry.key);
        if (parsed != null) {
          result.add(parsed);
        }
      }
    }
    return result;
  }

  bool get _isEffectivelyReadOnly =>
      widget.isReadOnly || (widget.existingSubmission?.isLocked ?? false);

  @override
  void initState() {
    super.initState();
    _rebuildShareBundle();
    _initializeValues();
  }

  @override
  void didUpdateWidget(covariant SkinSyncFormRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sharingScopes != widget.sharingScopes ||
        oldWidget.stampedClinicName != widget.stampedClinicName ||
        oldWidget.formDefinition != widget.formDefinition ||
        oldWidget.formContext != widget.formContext) {
      _formValues.clear();
      _errors.clear();
      _errorFieldLabels.clear();
      _fieldKeys.clear();
      _rebuildShareBundle();
      _initializeValues();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForField(String fieldKey) =>
      _fieldKeys.putIfAbsent(fieldKey, () => GlobalKey());

  void _rebuildShareBundle() {
    if (widget.sharingScopes == null) {
      _shareBundle = null;
      return;
    }
    final mergedRaw = <String, dynamic>{
      ...?widget.existingSubmission?.responses,
      ...widget.initialValues,
    };
    _shareBundle = ProfileSharingSubsetFilter.apply(
      formDefinition: widget.formDefinition,
      scopes: widget.sharingScopes!,
      responses: mergedRaw,
      formContext: widget.formContext,
      stampedClinicName: widget.stampedClinicName,
    );
  }

  void _initializeValues() {
    final mergedInitial = _shareBundle != null
        ? Map<String, dynamic>.from(_shareBundle!.redactedResponses)
        : <String, dynamic>{
            ...?widget.existingSubmission?.responses,
            ...widget.initialValues,
          };
    final existingSignatures =
        widget.existingSubmission?.signatures ?? const <String, String>{};
    final priorSigned = _priorCompletedSigners;

    for (final section in _effectiveDefinition.sections) {
      for (final field in section.fields) {
        final fieldKey = field.effectiveFieldKey;
        final isFieldLockedByPriorSigner = !FormsPermissionResolver.canEditField(
          field,
          widget.audienceRole,
          _isEffectivelyReadOnly,
          completedSigners: priorSigned,
          lockSignerFieldsAfterSign: _effectivePolicy.lockSignerFieldsAfterSign,
        );

        // Enforce never-precheck guard for editable attestation / E-SIGN access fields
        // (allow hydration when field is read-only or already attested by a prior signer)
        if (!isFieldLockedByPriorSigner) {
          if (field.type == FormDynamicFieldType.attestationCheckboxes &&
              (field.attestationConfig?.neverPrecheck ?? true)) {
            continue;
          }
          if (field.type == FormDynamicFieldType.documentAccessCheck &&
              (field.accessCheckConfig?.neverPrecheck ?? true)) {
            continue;
          }
        }

        if (field.type == FormDynamicFieldType.signature) {
          final initialSig = mergedInitial.containsKey(fieldKey)
              ? mergedInitial[fieldKey]
              : mergedInitial[field.id];
          if (SkinSyncSignatureCodec.hasSignatureValue(initialSig)) {
            _formValues[fieldKey] = initialSig;
          } else {
            final isCanonicalAdmin =
                !field.signerRole.isAutoSignedByDefault ||
                SkinSyncDefaultAdminSigner.isCanonicalAdminSignatureKey(
                  fieldKey,
                );
            final existingSig =
                existingSignatures[fieldKey] ??
                existingSignatures[field.id] ??
                (isCanonicalAdmin
                    ? existingSignatures[field.signerRole.value]
                    : null);
            if (SkinSyncSignatureCodec.hasSignatureValue(existingSig)) {
              _formValues[fieldKey] = existingSig;
            } else if (field.signerRole.isAutoSignedByDefault) {
              // Universally pre-fill SkinSync Admin / Executive pre-stamped
              // signatures across all viewer roles and read-only / preview modes.
              _formValues[fieldKey] =
                  SkinSyncDefaultAdminSigner.resolveSignatureName(
                    fieldKey: fieldKey,
                    defaultValue: field.defaultValue,
                    formContext: _effectiveContext,
                  );
            }
          }
        } else {
          final rawInitial = mergedInitial.containsKey(fieldKey)
              ? mergedInitial[fieldKey]
              : (mergedInitial.containsKey(field.id)
                    ? mergedInitial[field.id]
                    : null);
          final hasNonEmptyInitial =
              rawInitial != null && rawInitial.toString().trim().isNotEmpty;
          final isFixedAdminDetail =
              SkinSyncDefaultAdminSigner.isFixedDetailKey(fieldKey) ||
              SkinSyncDefaultAdminSigner.isFixedDetailKey(
                field.profileMapping,
              ) ||
              SkinSyncDefaultAdminSigner.isSignerDateKey(fieldKey);

          if (hasNonEmptyInitial) {
            _formValues[fieldKey] = rawInitial;
          } else if (isFixedAdminDetail) {
            if (SkinSyncDefaultAdminSigner.isSignerNameKey(fieldKey) ||
                SkinSyncDefaultAdminSigner.isSignerNameKey(
                  field.profileMapping,
                )) {
              _formValues[fieldKey] = _resolvedAdminSignerName;
            } else if (SkinSyncDefaultAdminSigner.isSignerTitleKey(fieldKey) ||
                SkinSyncDefaultAdminSigner.isSignerTitleKey(
                  field.profileMapping,
                )) {
              _formValues[fieldKey] = _resolvedAdminSignerTitle;
            } else if (SkinSyncDefaultAdminSigner.isSignerEmailKey(fieldKey) ||
                SkinSyncDefaultAdminSigner.isSignerEmailKey(
                  field.profileMapping,
                )) {
              _formValues[fieldKey] = _resolvedAdminLegalEmail;
            } else {
              final resolved = FormsBindingResolver.resolveFieldValue(
                field.profileMapping ??
                    field.dataBinding?.entityKey ??
                    'document.signed_date',
                field.defaultValue,
                _effectiveContext,
              );
              if (resolved != null) {
                _formValues[fieldKey] = resolved;
              }
            }
          } else if (mergedInitial.containsKey(fieldKey)) {
            _formValues[fieldKey] = mergedInitial[fieldKey];
          } else if (mergedInitial.containsKey(field.id)) {
            _formValues[fieldKey] = mergedInitial[field.id];
          } else {
            final resolved = FormsBindingResolver.resolveFieldValue(
              field.profileMapping ?? field.dataBinding?.entityKey,
              field.defaultValue,
              _effectiveContext,
            );
            if (resolved != null) {
              _formValues[fieldKey] = resolved;
            }
          }
        }
      }
    }
  }

  void _updateFieldValue(String key, dynamic value) {
    final hadErrors = _errors.isNotEmpty;
    setState(() {
      _formValues[key] = value;
      _errors.remove(key);
      _errorFieldLabels.remove(key);
    });
    if (hadErrors && _errors.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
    widget.onValuesChanged?.call(Map<String, dynamic>.from(_formValues));
  }

  Map<String, dynamic> _conditionalLookupValues() {
    final merged = Map<String, dynamic>.from(_formValues);
    for (final section in _effectiveDefinition.sections) {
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
    final newErrorLabels = <String, String>{};
    final condValues = _conditionalLookupValues();
    final priorSigned = _priorCompletedSigners;
    final lockAfterSign = _effectivePolicy.lockSignerFieldsAfterSign;

    for (final section in _effectiveDefinition.sections) {
      if (!FormsPermissionResolver.isSectionVisible(section, widget.audienceRole)) {
        continue;
      }
      if (!FormsConditionalEngine.evaluateVisibility(
        section.visibility,
        condValues,
        formContext: _effectiveContext,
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
          formContext: _effectiveContext,
        )) {
          continue;
        }
        // Only validate fields owned/editable by the current audience role.
        // Co-signers' signature boxes and already-locked fields are skipped.
        if (!FormsPermissionResolver.shouldValidateFieldForRole(
          field,
          widget.audienceRole,
          isReadOnlyMode: _isEffectivelyReadOnly,
          completedSigners: priorSigned,
          lockSignerFieldsAfterSign: lockAfterSign,
        )) {
          continue;
        }

        final fieldKey = field.effectiveFieldKey;
        final value = _formValues[fieldKey];
        final forceRequired = FormsConditionalEngine.evaluatesToRequired(
          field.visibility,
          condValues,
          formContext: _effectiveContext,
        );
        final err = FormsValidationEngine.validateField(
          field,
          value,
          forceRequired: forceRequired,
        );
        if (err != null) {
          newErrors[fieldKey] = err;
          final parsedLabel = FormsBindingResolver.parseTemplateString(
            field.label,
            _effectiveContext,
          ).trim();
          newErrorLabels[fieldKey] =
              parsedLabel.isNotEmpty ? parsedLabel : field.label.trim();
        }
      }
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(newErrors);
      _errorFieldLabels
        ..clear()
        ..addAll(newErrorLabels);
    });
    if (newErrors.isEmpty) {
      final result = buildSubmissionResult();
      widget.onSubmit?.call(Map<String, dynamic>.from(_formValues));
      widget.onSubmissionResult?.call(result);
      return true;
    }

    final firstKey = newErrors.keys.first;
    final firstLabel = newErrorLabels[firstKey] ?? '';
    final firstError = newErrors[firstKey] ?? 'Please complete all required fields.';

    if (widget.autoScrollToFirstError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToField(firstKey);
      });
    }
    if (widget.showValidationSnackBar) {
      _showValidationSnackBar(
        errorCount: newErrors.length,
        firstFieldKey: firstKey,
        firstFieldLabel: firstLabel,
        firstErrorMessage: firstError,
      );
    }
    return false;
  }

  void _scrollToField(String fieldKey) {
    if (!mounted) return;
    final targetContext = _fieldKeys[fieldKey]?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      alignment: 0.16,
    );
  }

  String _formatValidationSnackMessage({
    required int errorCount,
    required String firstFieldLabel,
    required String firstErrorMessage,
  }) {
    final cleanLabel = firstFieldLabel.trim();
    if (errorCount <= 1) {
      if (cleanLabel.isEmpty) return firstErrorMessage;
      final alreadyMentionsLabel = firstErrorMessage
          .toLowerCase()
          .contains(cleanLabel.toLowerCase());
      return alreadyMentionsLabel
          ? firstErrorMessage
          : 'Please complete "$cleanLabel": $firstErrorMessage';
    }
    if (cleanLabel.isEmpty) {
      return '$errorCount required fields need attention before submitting.';
    }
    return '$errorCount fields need attention — starting with "$cleanLabel".';
  }

  void _showValidationSnackBar({
    required int errorCount,
    required String firstFieldKey,
    required String firstFieldLabel,
    required String firstErrorMessage,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final message = _formatValidationSnackMessage(
      errorCount: errorCount,
      firstFieldLabel: firstFieldLabel,
      firstErrorMessage: firstErrorMessage,
    );
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF991B1B),
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Jump',
          textColor: const Color(0xFFFDE68A),
          onPressed: () {
            final nextKey = _errors.isNotEmpty
                ? _errors.keys.first
                : firstFieldKey;
            _scrollToField(nextKey);
          },
        ),
      ),
    );
  }

  Widget _buildValidationSummaryBanner(BuildContext context) {
    if (_errors.isEmpty) return const SizedBox.shrink();
    final count = _errors.length;
    final firstKey = _errors.keys.first;
    final firstLabel = (_errorFieldLabels[firstKey] ?? '').trim();
    final title = count == 1
        ? '1 required field needs attention'
        : '$count required fields need attention';
    final subtitle = firstLabel.isNotEmpty
        ? 'Tap to jump to: $firstLabel'
        : 'Tap to jump to the first missing field';

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(12)),
      child: InkWell(
        onTap: () => _scrollToField(firstKey),
        borderRadius: BorderRadius.circular(context.r(12)),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: context.w(14),
            vertical: context.h(11),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(context.r(12)),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: context.sp(20),
                color: const Color(0xFFB91C1C),
              ),
              SizedBox(width: context.w(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: CustomFonts.interDarkGrey13w600.copyWith(
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                    SizedBox(height: context.h(2)),
                    Text(
                      subtitle,
                      style: CustomFonts.interGrey12w400.copyWith(
                        color: const Color(0xFFB91C1C),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: context.w(8)),
              Icon(
                Icons.arrow_upward_rounded,
                size: context.sp(18),
                color: const Color(0xFFB91C1C),
              ),
            ],
          ),
        ),
      ),
    );
  }

  FormSignerRole _primarySubmittingSignerRole(FormAudienceRole audienceRole) {
    switch (audienceRole) {
      case FormAudienceRole.patient:
        return FormSignerRole.patient;
      case FormAudienceRole.provider:
        return FormSignerRole.provider;
      case FormAudienceRole.clinicStaff:
      case FormAudienceRole.clinicAdmin:
        return FormSignerRole.clinicWitness;
      case FormAudienceRole.superAdmin:
        return FormSignerRole.skinsyncAdmin;
    }
  }

  bool _hasVisibleUnsignedRequiredSignatureFor(FormSignerRole role) {
    final condValues = _conditionalLookupValues();
    for (final section in _effectiveDefinition.sections) {
      if (!FormsPermissionResolver.isSectionVisible(
        section,
        widget.audienceRole,
      )) {
        continue;
      }
      if (!FormsConditionalEngine.evaluateVisibility(
        section.visibility,
        condValues,
        formContext: _effectiveContext,
      )) {
        continue;
      }
      for (final field in section.fields) {
        if (field.type != FormDynamicFieldType.signature ||
            field.signerRole != role) {
          continue;
        }
        if (!FormsPermissionResolver.isFieldVisible(
          field,
          widget.audienceRole,
        )) {
          continue;
        }
        if (!FormsConditionalEngine.evaluateVisibility(
          field.visibility,
          condValues,
          formContext: _effectiveContext,
        )) {
          continue;
        }
        final forceRequired = FormsConditionalEngine.evaluatesToRequired(
          field.visibility,
          condValues,
          formContext: _effectiveContext,
        );
        if (!field.isRequired && !forceRequired) {
          continue;
        }
        final raw = _formValues[field.effectiveFieldKey];
        if (!SkinSyncSignatureCodec.hasSignatureValue(raw)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Builds a structured [FormSubmissionResult] from current form values,
  /// merged prior + new signatures, signer completion state, and resolved
  /// context bindings.
  FormSubmissionResult buildSubmissionResult() {
    final now = DateTime.now();
    final existing = widget.existingSubmission;
    final policy = _effectivePolicy;

    final extractedSignatures = <String, String>{
      ...?existing?.signatures,
    };
    final extractedInitials = <String, String>{
      ...?existing?.initials,
    };
    final completedSet = <FormSignerRole>{
      ..._priorCompletedSigners,
    };
    final signerRecords = <String, FormSignerRecord>{
      ...?existing?.signerRecords,
    };

    final resolvedAdminName = _resolvedAdminSignerName;
    final resolvedAdminTitle = _resolvedAdminSignerTitle;

    final submittedByName =
        (widget.audienceRole == FormAudienceRole.superAdmin
                ? resolvedAdminName
                : widget.audienceRole == FormAudienceRole.provider
                    ? _effectiveContext.resolveValue('provider.name')
                    : widget.audienceRole == FormAudienceRole.clinicStaff ||
                            widget.audienceRole == FormAudienceRole.clinicAdmin
                        ? _effectiveContext.resolveValue('clinic.name')
                        : _effectiveContext.resolveValue('patient.full_name'))
            ?.toString();

    for (final section in _effectiveDefinition.sections) {
      for (final field in section.fields) {
        final key = field.effectiveFieldKey;
        final raw = _formValues[key];
        if (raw == null) continue;
        final strVal = raw.toString().trim();
        if (strVal.isEmpty) continue;
        if (field.type == FormDynamicFieldType.signature) {
          if (!SkinSyncSignatureCodec.hasSignatureValue(strVal)) continue;
          final role = field.signerRole;
          final roleKey = role.value;
          extractedSignatures[key] = strVal;
          completedSet.add(role);

          if (role.isAutoSignedByDefault) {
            final isCanonical =
                SkinSyncDefaultAdminSigner.isCanonicalAdminSignatureKey(key);
            final fieldSignerName =
                SkinSyncDefaultAdminSigner.resolveSignatureName(
                  fieldKey: key,
                  defaultValue: field.defaultValue,
                  formContext: _effectiveContext,
                );
            final fieldSignerTitle =
                SkinSyncDefaultAdminSigner.resolveSignatureTitle(
                  fieldKey: key,
                  defaultValue: field.defaultValue,
                  placeholder: field.placeholder,
                  formContext: _effectiveContext,
                );
            if (isCanonical || !extractedSignatures.containsKey(roleKey)) {
              extractedSignatures[roleKey] = isCanonical
                  ? strVal
                  : resolvedAdminName;
            }
            if (isCanonical) {
              signerRecords[roleKey] = FormSignerRecord(
                role: role,
                signerName: resolvedAdminName,
                signerCredentials: resolvedAdminTitle,
                signedAt: signerRecords[roleKey]?.signedAt ?? now,
                signatureData: strVal,
              );
            } else {
              signerRecords[key] = FormSignerRecord(
                role: role,
                signerName: fieldSignerName,
                signerCredentials: fieldSignerTitle,
                signedAt: signerRecords[key]?.signedAt ?? now,
                signatureData: strVal,
              );
            }
          } else {
            extractedSignatures[roleKey] = strVal;
            if (!signerRecords.containsKey(roleKey) ||
                role.matchesAudienceRole(widget.audienceRole)) {
              signerRecords[roleKey] = FormSignerRecord(
                role: role,
                signerName: submittedByName,
                signedAt: now,
                signatureData: strVal,
              );
            }
          }
        } else if (field.type == FormDynamicFieldType.initials) {
          extractedInitials[key] = strVal;
        }
      }
    }

    // Guarantee fixed platform admin signer is always recorded whenever
    // `skinsync_admin` is part of the form's signing policy or signature fields.
    if (_hasSkinSyncAdminSigner) {
      const adminRole = FormSignerRole.skinsyncAdmin;
      final adminRoleKey = adminRole.value;
      final adminSig =
          SkinSyncSignatureCodec.hasSignatureValue(
                extractedSignatures[adminRoleKey],
              )
              ? extractedSignatures[adminRoleKey]!
              : resolvedAdminName;
      extractedSignatures[adminRoleKey] = adminSig;
      completedSet.add(adminRole);
      signerRecords.putIfAbsent(
        adminRoleKey,
        () => FormSignerRecord(
          role: adminRole,
          signerName: resolvedAdminName,
          signerCredentials: resolvedAdminTitle,
          signedAt: now,
          signatureData: adminSig,
        ),
      );
    }

    final requiredSigners = policy.requiredSigners;
    final submittingRole = _primarySubmittingSignerRole(widget.audienceRole);
    if (!submittingRole.isAutoSignedByDefault &&
        requiredSigners.contains(submittingRole) &&
        !completedSet.contains(submittingRole) &&
        !_hasVisibleUnsignedRequiredSignatureFor(submittingRole)) {
      completedSet.add(submittingRole);
      signerRecords.putIfAbsent(
        submittingRole.value,
        () => FormSignerRecord(
          role: submittingRole,
          signerName: submittedByName,
          signedAt: now,
          signatureData: extractedSignatures[submittingRole.value],
        ),
      );
    }

    final completedSigners = <FormSignerRole>[
      ...requiredSigners.where(completedSet.contains),
      ...completedSet.where((r) => !requiredSigners.contains(r)),
    ];
    final pendingSigners = requiredSigners
        .where((r) => !r.isAutoSignedByDefault && !completedSet.contains(r))
        .toList();

    final FormSubmissionStatus resolvedStatus;
    if (requiredSigners.isNotEmpty) {
      if (pendingSigners.isEmpty) {
        resolvedStatus = FormSubmissionStatus.signed;
      } else if (completedSigners.isNotEmpty) {
        resolvedStatus = FormSubmissionStatus.partiallySigned;
      } else {
        resolvedStatus = FormSubmissionStatus.submitted;
      }
    } else {
      resolvedStatus = extractedSignatures.isNotEmpty
          ? FormSubmissionStatus.signed
          : FormSubmissionStatus.submitted;
    }

    final snapshot = _effectiveContext.toFlatStringMap();

    final submission = FormSubmissionModel(
      submissionId:
          (existing != null &&
              existing.submissionId.isNotEmpty &&
              existing.submissionId != 'sub_0')
          ? existing.submissionId
          : 'sub_${now.millisecondsSinceEpoch}',
      templateId: _effectiveDefinition.id ?? existing?.templateId,
      templateVersionId:
          _effectiveDefinition.versionId ??
          existing?.templateVersionId ??
          'ver_current',
      templateVersion: _effectiveDefinition.version,
      patientId: existing?.patientId,
      clinicId: existing?.clinicId,
      providerId: existing?.providerId,
      appointmentId: existing?.appointmentId,
      treatmentRequestId: existing?.treatmentRequestId,
      treatmentPlanId: existing?.treatmentPlanId,
      treatmentSessionId: existing?.treatmentSessionId,
      status: resolvedStatus,
      submittedByRole: widget.audienceRole,
      submittedByName: submittedByName,
      submittedAt: now,
      responses: Map<String, dynamic>.from(_formValues),
      signatures: extractedSignatures,
      initials: extractedInitials,
      requiredSigners: requiredSigners,
      completedSigners: completedSigners,
      signerRecords: signerRecords,
      signingOrder: policy.signingOrder,
      isLockedOverride:
          (resolvedStatus == FormSubmissionStatus.signed ||
              (resolvedStatus == FormSubmissionStatus.submitted &&
                  requiredSigners.isEmpty)) &&
          policy.lockOnAllRequiredSigned,
      auditMetadata: <String, dynamic>{
        ...?existing?.auditMetadata,
        'template_sku': _effectiveDefinition.globalSku,
        'template_version': _effectiveDefinition.version,
        'submitted_role': widget.audienceRole.value,
        'signed_at_iso': now.toUtc().toIso8601String(),
        'required_signers': requiredSigners.map((r) => r.value).toList(),
        'completed_signers': completedSigners.map((r) => r.value).toList(),
        'pending_signers': pendingSigners.map((r) => r.value).toList(),
        'signing_order': policy.signingOrder.value,
        'resolved_context_snapshot': snapshot,
        if (_shareBundle?.isApplied == true) ...<String, dynamic>{
          'sharing_scopes': _shareBundle!.scopes.toScopesJson(),
          'shared_sections': _shareBundle!.sharedSectionTitles,
          'withheld_sections': _shareBundle!.withheldSectionLabels,
        },
      },
    );

    return FormSubmissionResult(
      formDefinition: _effectiveDefinition,
      submission: submission,
      formContext: _effectiveContext,
      resolvedContextSnapshot: snapshot,
    );
  }

  Widget _buildSigningProgressBanner(BuildContext context) {
    final requiredSigners = _effectivePolicy.requiredSigners;
    if (requiredSigners.length <= 1) {
      return const SizedBox.shrink();
    }
    final completed = _priorCompletedSigners;
    final pending = requiredSigners
        .where((r) => !completed.contains(r))
        .toList();
    final isLocked = _isEffectivelyReadOnly && pending.isEmpty;

    return Container(
      margin: EdgeInsets.only(bottom: context.h(16)),
      padding: EdgeInsets.all(context.w(14)),
      decoration: BoxDecoration(
        color: isLocked
            ? Colors.green.withValues(alpha: 0.08)
            : CustomColors.purple.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(context.r(14)),
        border: Border.all(
          color: isLocked
              ? Colors.green.withValues(alpha: 0.35)
              : CustomColors.purple.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isLocked ? Icons.lock_rounded : Icons.draw_outlined,
                size: context.sp(16),
                color: isLocked ? Colors.green.shade800 : CustomColors.purple,
              ),
              SizedBox(width: context.w(8)),
              Expanded(
                child: Text(
                  isLocked
                      ? 'All required signatures completed • Document Locked'
                      : 'Multi-Party Signature Required (${completed.length}/${requiredSigners.length} signed)',
                  style: CustomFonts.interDarkGrey13w600.copyWith(
                    color: isLocked
                        ? Colors.green.shade900
                        : CustomColors.navy,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.h(10)),
          Wrap(
            spacing: context.w(8),
            runSpacing: context.h(6),
            children: requiredSigners.map((role) {
              final signed = completed.contains(role);
              final isCurrentTurn =
                  !signed &&
                  !_isEffectivelyReadOnly &&
                  role.matchesAudienceRole(widget.audienceRole);
              final bgColor = signed
                  ? Colors.green.withValues(alpha: 0.14)
                  : isCurrentTurn
                  ? CustomColors.navy.withValues(alpha: 0.12)
                  : Colors.grey.withValues(alpha: 0.12);
              final fgColor = signed
                  ? Colors.green.shade800
                  : isCurrentTurn
                  ? CustomColors.navy
                  : CustomColors.grey;
              final icon = signed
                  ? Icons.check_circle_rounded
                  : isCurrentTurn
                  ? Icons.edit_rounded
                  : Icons.schedule_rounded;
              final statusSuffix = signed
                  ? (role.isAutoSignedByDefault ? 'Pre-Signed' : 'Signed')
                  : isCurrentTurn
                  ? 'Your Turn'
                  : 'Pending';

              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: context.w(10),
                  vertical: context.h(5),
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(context.r(20)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(icon, size: context.sp(13), color: fgColor),
                    SizedBox(width: context.w(5)),
                    Text(
                      '${role.shortLabel}: $statusSuffix',
                      style: CustomFonts.interDarkGrey12w600.copyWith(
                        color: fgColor,
                        fontSize: context.sp(11.5),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          if (!isLocked && pending.length > 1) ...[
            SizedBox(height: context.h(8)),
            Text(
              'Final locked PDF will be generated automatically once all ${requiredSigners.length} parties sign.',
              style: CustomFonts.interGrey12w400.copyWith(
                fontSize: context.sp(11),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSharingSubsetBanner(BuildContext context) {
    final bundle = _shareBundle;
    if (bundle == null || !bundle.shouldShowSubsetBanner) {
      return const SizedBox.shrink();
    }
    final isWithheldAll = bundle.isWithheldCompletely;
    final ref = bundle.scopes.permissionReference;

    return Container(
      margin: EdgeInsets.only(bottom: context.h(16)),
      padding: EdgeInsets.all(context.w(14)),
      decoration: BoxDecoration(
        color: isWithheldAll
            ? const Color(0xFFFEF2F2)
            : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(context.r(14)),
        border: Border.all(
          color: isWithheldAll
              ? const Color(0xFFFCA5A5)
              : const Color(0xFFFCD34D),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isWithheldAll
                    ? Icons.privacy_tip_outlined
                    : Icons.verified_user_outlined,
                size: context.sp(17),
                color: isWithheldAll
                    ? const Color(0xFFB91C1C)
                    : const Color(0xFFB45309),
              ),
              SizedBox(width: context.w(8)),
              Expanded(
                child: Text(
                  isWithheldAll
                      ? 'Intake sections not shared by patient'
                      : 'Patient Profile Sharing Subset (${bundle.scopes.permissionVersion})',
                  style: CustomFonts.interDarkGrey13w600.copyWith(
                    color: isWithheldAll
                        ? const Color(0xFF991B1B)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          if (ref != null && ref.isNotEmpty) ...[
            SizedBox(height: context.h(4)),
            Text(
              'Permission Reference: $ref',
              style: CustomFonts.interGrey12w400.copyWith(
                fontSize: context.sp(11),
              ),
            ),
          ],
          SizedBox(height: context.h(6)),
          Text(
            isWithheldAll
                ? 'The patient did not authorize sharing New Patient Intake sections with this clinic (or cancelled a pending transfer).'
                : 'Only sections authorized by the patient are shown below. '
                      'Withheld sections below are "Not shared by patient" — do not treat them as "None":',
            style: CustomFonts.interGrey12w400.copyWith(height: 1.4),
          ),
          if (bundle.withheldSectionLabels.isNotEmpty) ...[
            SizedBox(height: context.h(8)),
            Wrap(
              spacing: context.w(6),
              runSpacing: context.h(6),
              children: bundle.withheldSectionLabels.map((label) {
                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(8),
                    vertical: context.h(4),
                  ),
                  decoration: BoxDecoration(
                    color: CustomColors.white,
                    borderRadius: BorderRadius.circular(context.r(8)),
                    border: Border.all(
                      color: isWithheldAll
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Text(
                    '$label • Not shared',
                    style: CustomFonts.interDarkGrey12w600.copyWith(
                      fontSize: context.sp(11),
                      color: isWithheldAll
                          ? const Color(0xFF991B1B)
                          : const Color(0xFF92400E),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_shareBundle?.isWithheldCompletely == true) {
      return ListView(
        shrinkWrap: widget.shrinkWrap,
        physics: widget.physics,
        padding: EdgeInsets.all(context.w(16)),
        children: [
          if (widget.showHeader) ...[
            SkinSyncFormDocumentHeader(
              formDefinition: _effectiveDefinition,
              formContext: _effectiveContext,
            ),
            SizedBox(height: context.h(16)),
          ],
          _buildSharingSubsetBanner(context),
        ],
      );
    }

    if (_effectiveDefinition.sections.isEmpty) {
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
    final priorSigned = _priorCompletedSigners;
    final lockAfterSign = _effectivePolicy.lockSignerFieldsAfterSign;
    final readOnly = _isEffectivelyReadOnly;

    final visibleSections = _effectiveDefinition.sections.where((section) {
      if (!FormsPermissionResolver.isSectionVisible(section, widget.audienceRole)) {
        return false;
      }
      return FormsConditionalEngine.evaluateVisibility(
        section.visibility,
        condValues,
        formContext: _effectiveContext,
      );
    }).toList();

    final formChildren = <Widget>[
      if (widget.showHeader) ...[
        SkinSyncFormDocumentHeader(
          formDefinition: _effectiveDefinition,
          formContext: _effectiveContext,
        ),
        if (widget.showListingDescription &&
            _effectiveDefinition.description != null &&
            _effectiveDefinition.description!.trim().isNotEmpty) ...[
          SizedBox(height: context.h(10)),
          Text(
            FormsBindingResolver.parseTemplateString(
              _effectiveDefinition.description!,
              _effectiveContext,
            ),
            style: CustomFonts.interGrey14w400,
          ),
        ],
        SizedBox(height: context.h(18)),
      ],
      _buildSharingSubsetBanner(context),
      if (widget.showSigningProgressBanner)
        _buildSigningProgressBanner(context),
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
                  _effectiveContext,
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
                    _effectiveContext,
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
                  formContext: _effectiveContext,
                )) {
                  return const SizedBox.shrink();
                }

                final fieldKey = field.effectiveFieldKey;
                final isEditable = FormsPermissionResolver.canEditField(
                  field,
                  widget.audienceRole,
                  readOnly,
                  completedSigners: priorSigned,
                  lockSignerFieldsAfterSign: lockAfterSign,
                );

                final parsedLabel = FormsBindingResolver.parseTemplateString(
                  field.label,
                  _effectiveContext,
                );
                final parsedHelp = field.helpText != null
                    ? FormsBindingResolver.parseTemplateString(
                        field.helpText!,
                        _effectiveContext,
                      )
                    : null;
                final forceRequired =
                    FormsConditionalEngine.evaluatesToRequired(
                      field.visibility,
                      condValues,
                      formContext: _effectiveContext,
                    );
                final isRoleRequired =
                    isEditable && (field.isRequired || forceRequired);
                final parsedField = field.copyWith(
                  label: parsedLabel,
                  helpText: parsedHelp,
                  isRequired: isRoleRequired,
                );

                return KeyedSubtree(
                  key: _keyForField(fieldKey),
                  child: FormWidgetRendererDispatcher.renderField(
                    context: context,
                    field: parsedField,
                    value: _formValues[fieldKey],
                    onChanged: (val) => _updateFieldValue(fieldKey, val),
                    isReadOnly: !isEditable,
                    errorText: _errors[fieldKey],
                    formContext: _effectiveContext,
                    onOpenSamplePdf: widget.onOpenSamplePdf,
                  ),
                );
              }),
            ],
          ),
        );
      }),
      if (!readOnly &&
          (widget.onSubmit != null || widget.onSubmissionResult != null)) ...[
        SizedBox(height: context.h(8)),
        _buildValidationSummaryBanner(context),
        CustomButton(
          text: (widget.submitLabel?.trim().isNotEmpty ?? false)
              ? widget.submitLabel!.trim()
              : ((_effectiveDefinition.submitLabel?.trim().isNotEmpty ?? false)
                  ? _effectiveDefinition.submitLabel!.trim()
                  : 'Submit Form'),
          backgroundColor: CustomColors.navy,
          icon: Icons.check_circle_outline_rounded,
          onPressed: validateAndSubmit,
        ),
      ],
    ];

    if (widget.shrinkWrap) {
      return Padding(
        padding: EdgeInsets.all(context.w(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: formChildren,
        ),
      );
    }

    return SingleChildScrollView(
      controller: _scrollController,
      physics: widget.physics,
      padding: EdgeInsets.all(context.w(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: formChildren,
      ),
    );
  }
}
