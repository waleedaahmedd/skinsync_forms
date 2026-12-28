import 'form_context.dart';
import 'form_schema.dart';

/// Workflow status for a Form Submission across apps
enum FormSubmissionStatus {
  assigned('assigned', 'Assigned'),
  pending('pending', 'Pending'),
  inProgress('in_progress', 'In Progress'),
  submitted('submitted', 'Submitted'),
  partiallySigned('partially_signed', 'Awaiting Co-Signature'),
  reviewed('reviewed', 'Reviewed'),
  signed('signed', 'Signed & Locked'),
  voided('voided', 'Voided'),
  archived('archived', 'Archived');

  const FormSubmissionStatus(this.value, this.label);

  final String value;
  final String label;

  static FormSubmissionStatus fromString(String? val) {
    final v = val?.toLowerCase().trim().replaceAll('-', '_');
    if (v == null || v.isEmpty) return FormSubmissionStatus.pending;
    if (v == 'partially_signed' ||
        v == 'awaiting_cosign' ||
        v == 'awaiting_co_sign' ||
        v == 'awaiting_provider_signature' ||
        v == 'awaiting_clinic_signature' ||
        v == 'awaiting_patient_signature') {
      return FormSubmissionStatus.partiallySigned;
    }
    if (v == 'signed_and_locked' || v == 'locked' || v == 'completed') {
      return FormSubmissionStatus.signed;
    }
    return FormSubmissionStatus.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormSubmissionStatus.pending,
    );
  }
}

/// Immutable per-signer audit entry recorded when a party signs a form.
class FormSignerRecord {
  const FormSignerRecord({
    required this.role,
    this.signerId,
    this.signerName,
    this.signerCredentials,
    this.signedAt,
    this.signatureData,
  });

  factory FormSignerRecord.fromJson(
    Map<String, dynamic> json, {
    FormSignerRole? fallbackRole,
  }) {
    return FormSignerRecord(
      role:
          FormSignerRole.tryFromString(
            json['signer_role']?.toString() ?? json['role']?.toString(),
          ) ??
          fallbackRole ??
          FormSignerRole.patient,
      signerId:
          json['signer_id']?.toString() ?? json['signerId']?.toString(),
      signerName:
          json['signer_name']?.toString() ?? json['signerName']?.toString(),
      signerCredentials:
          json['signer_credentials']?.toString() ??
          json['signerCredentials']?.toString(),
      signedAt: json['signed_at'] != null
          ? DateTime.tryParse(json['signed_at'].toString())
          : (json['signedAt'] != null
                ? DateTime.tryParse(json['signedAt'].toString())
                : null),
      signatureData:
          json['signature_data']?.toString() ??
          json['signatureData']?.toString() ??
          json['signature_url']?.toString(),
    );
  }

  final FormSignerRole role;
  final String? signerId;
  final String? signerName;
  final String? signerCredentials;
  final DateTime? signedAt;
  final String? signatureData;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'signer_role': role.value,
    if (signerId != null && signerId!.isNotEmpty) 'signer_id': signerId,
    if (signerName != null && signerName!.isNotEmpty) 'signer_name': signerName,
    if (signerCredentials != null && signerCredentials!.isNotEmpty)
      'signer_credentials': signerCredentials,
    if (signedAt != null) 'signed_at': signedAt!.toUtc().toIso8601String(),
    if (signatureData != null && signatureData!.isNotEmpty)
      'signature_data': signatureData,
  };
}

/// Cross-App Form Submission & Multi-Party Audit Record Architecture
class FormSubmissionModel {
  const FormSubmissionModel({
    this.submissionId = 'sub_0',
    int? templateId,
    int? formId,
    String? templateVersionId,
    String? versionId,
    this.templateVersion = 'v1.0',
    this.patientId,
    this.clinicId,
    this.providerId,
    this.appointmentId,
    this.treatmentRequestId,
    this.treatmentPlanId,
    this.treatmentSessionId,
    this.formContext = FormContextType.appointment,
    this.status = FormSubmissionStatus.pending,
    this.submittedByRole = FormAudienceRole.patient,
    this.submittedByName,
    DateTime? submittedAt,
    Map<String, dynamic>? responses,
    Map<String, dynamic>? values,
    this.signatures = const <String, String>{},
    this.initials = const <String, String>{},
    this.requiredSigners = const <FormSignerRole>[],
    this.completedSigners = const <FormSignerRole>[],
    this.signerRecords = const <String, FormSignerRecord>{},
    this.signingOrder = FormSigningOrder.sequential,
    this.auditMetadata = const <String, dynamic>{},
    this.pdfUrl,
    this.isLockedOverride,
  }) : templateId = templateId ?? formId ?? 0,
       templateVersionId = templateVersionId ?? versionId ?? 'ver_initial',
       submittedAt = submittedAt,
       responses = responses ?? values ?? const <String, dynamic>{};

  factory FormSubmissionModel.fromJson(Map<String, dynamic> json) {
    final rawTemplateId =
        json['template_id'] ?? json['form_id'] ?? json['formId'];
    final parsedTemplateId = rawTemplateId is num
        ? rawTemplateId.toInt()
        : int.tryParse(rawTemplateId?.toString() ?? '') ?? 0;

    List<FormSignerRole> parseSignerList(dynamic raw) {
      if (raw is! List) return const <FormSignerRole>[];
      final result = <FormSignerRole>[];
      for (final item in raw) {
        final role = FormSignerRole.tryFromString(item?.toString());
        if (role != null && !result.contains(role)) {
          result.add(role);
        }
      }
      return result;
    }

    final parsedRecords = <String, FormSignerRecord>{};
    final rawRecords = json['signer_records'] ?? json['signerRecords'];
    if (rawRecords is Map) {
      for (final entry in rawRecords.entries) {
        if (entry.value is Map) {
          final role = FormSignerRole.tryFromString(entry.key.toString());
          parsedRecords[entry.key.toString()] = FormSignerRecord.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
            fallbackRole: role,
          );
        }
      }
    } else if (rawRecords is List) {
      for (final item in rawRecords) {
        if (item is Map) {
          final rec = FormSignerRecord.fromJson(
            Map<String, dynamic>.from(item),
          );
          parsedRecords[rec.role.value] = rec;
        }
      }
    }

    final parsedSignatures =
        (json['signatures'] as Map<dynamic, dynamic>?)?.map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        ) ??
        const <String, String>{};

    final completed = parseSignerList(
      json['completed_signers'] ?? json['completedSigners'],
    );
    final effectiveCompleted = completed.isNotEmpty
        ? completed
        : parsedRecords.values.map((r) => r.role).toSet().toList();

    return FormSubmissionModel(
      submissionId:
          json['submission_id']?.toString() ??
          json['submissionId']?.toString() ??
          json['id']?.toString() ??
          'sub_0',
      templateId: parsedTemplateId,
      templateVersionId:
          json['template_version_id'] as String? ??
          json['version_id'] as String? ??
          json['versionId'] as String? ??
          'ver_initial',
      templateVersion:
          json['template_version'] as String? ??
          json['version'] as String? ??
          'v1.0',
      patientId:
          json['patient_id']?.toString() ?? json['patientId']?.toString(),
      clinicId: json['clinic_id']?.toString() ?? json['clinicId']?.toString(),
      providerId:
          json['provider_id']?.toString() ?? json['providerId']?.toString(),
      appointmentId:
          json['appointment_id']?.toString() ??
          json['appointmentId']?.toString(),
      treatmentRequestId: json['treatment_request_id']?.toString(),
      treatmentPlanId: json['treatment_plan_id']?.toString(),
      treatmentSessionId: json['treatment_session_id']?.toString(),
      formContext: FormContextType.fromString(json['form_context'] as String?),
      status: FormSubmissionStatus.fromString(
        json['submission_status'] as String? ?? json['status'] as String?,
      ),
      submittedByRole: FormAudienceRole.fromString(
        json['submitted_by_role'] as String?,
      ),
      submittedByName: json['submitted_by_name'] as String?,
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'].toString())
          : null,
      responses:
          (json['responses'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v),
          ) ??
          (json['values'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v),
          ) ??
          const <String, dynamic>{},
      signatures: parsedSignatures,
      initials:
          (json['initials'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const <String, String>{},
      requiredSigners: parseSignerList(
        json['required_signers'] ??
            json['requiredSigners'] ??
            json['signed_by'],
      ),
      completedSigners: effectiveCompleted,
      signerRecords: parsedRecords,
      signingOrder: FormSigningOrder.fromString(
        json['signing_order'] as String? ?? json['signingOrder'] as String?,
      ),
      auditMetadata:
          (json['audit_metadata'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v),
          ) ??
          const <String, dynamic>{},
      pdfUrl:
          json['final_pdf_url'] as String? ??
          json['signed_pdf_link'] as String? ??
          json['pdf_url'] as String? ??
          json['pdfUrl'] as String?,
      isLockedOverride: json['is_locked'] as bool? ?? json['isLocked'] as bool?,
    );
  }

  final String submissionId;
  final int templateId;
  final String templateVersionId;
  final String templateVersion;
  final String? patientId;
  final String? clinicId;
  final String? providerId;
  final String? appointmentId;
  final String? treatmentRequestId;
  final String? treatmentPlanId;
  final String? treatmentSessionId;
  final FormContextType formContext;
  final FormSubmissionStatus status;
  final FormAudienceRole submittedByRole;
  final String? submittedByName;
  final DateTime? submittedAt;
  final Map<String, dynamic> responses;
  final Map<String, String> signatures;
  final Map<String, String> initials;
  final List<FormSignerRole> requiredSigners;
  final List<FormSignerRole> completedSigners;
  final Map<String, FormSignerRecord> signerRecords;
  final FormSigningOrder signingOrder;
  final Map<String, dynamic> auditMetadata;
  final String? pdfUrl;
  final bool? isLockedOverride;

  // Compatibility aliases
  int get formId => templateId;
  String get versionId => templateVersionId;
  Map<String, dynamic> get values => responses;

  /// Signer roles that are still required before the form can be finalized
  /// into a locked legal PDF.
  ///
  /// Platform-default auto-signed roles (i.e. [FormSignerRole.skinsyncAdmin],
  /// pre-signed as Yasser Almanaseer / HIPAA Compliance Officer) are always
  /// satisfied by default and never block final PDF execution.
  List<FormSignerRole> get pendingSigners => requiredSigners
      .where(
        (role) =>
            !role.isAutoSignedByDefault && !completedSigners.contains(role),
      )
      .toList();

  /// True when all required signers have completed signing (or no additional
  /// signers are required and the submission is signed/submitted).
  bool get isFinalExecution {
    if (requiredSigners.isNotEmpty) {
      return pendingSigners.isEmpty;
    }
    return status == FormSubmissionStatus.signed ||
        status == FormSubmissionStatus.submitted ||
        status == FormSubmissionStatus.archived;
  }

  bool get isLocked =>
      isLockedOverride ??
      (status == FormSubmissionStatus.signed ||
          status == FormSubmissionStatus.archived ||
          status == FormSubmissionStatus.voided ||
          (requiredSigners.isNotEmpty && pendingSigners.isEmpty));

  bool get isPartiallySigned =>
      !isLocked &&
      (status == FormSubmissionStatus.partiallySigned ||
          (completedSigners.isNotEmpty && pendingSigners.isNotEmpty));

  bool hasRoleSigned(FormSignerRole role) => completedSigners.contains(role);

  /// The next signer expected when [signingOrder] is sequential.
  FormSignerRole? get nextRequiredSigner =>
      pendingSigners.isEmpty ? null : pendingSigners.first;

  /// Returns `true` if [audienceRole] is allowed to sign this submission right now.
  bool canAudienceSignNow(
    FormAudienceRole audienceRole, {
    FormSigningOrder? orderOverride,
  }) {
    if (isLocked) return false;
    final pending = pendingSigners;
    if (pending.isEmpty) return false;

    final effectiveOrder = orderOverride ?? signingOrder;
    if (effectiveOrder == FormSigningOrder.sequential) {
      return pending.first.matchesAudienceRole(audienceRole);
    }
    return pending.any((role) => role.matchesAudienceRole(audienceRole));
  }

  /// Human-readable pending co-signature summary (e.g. "Awaiting Provider & Clinic Staff").
  String get pendingSignersSummary {
    final pending = pendingSigners;
    if (pending.isEmpty) return 'Signed & Locked';
    if (pending.length == 1) {
      return 'Awaiting ${pending.first.shortLabel} signature';
    }
    final leading = pending
        .sublist(0, pending.length - 1)
        .map((r) => r.shortLabel)
        .join(', ');
    return 'Awaiting $leading & ${pending.last.shortLabel} signatures';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'submission_id': submissionId,
    'template_id': templateId,
    'template_version_id': templateVersionId,
    'template_version': templateVersion,
    if (patientId != null) 'patient_id': patientId,
    if (clinicId != null) 'clinic_id': clinicId,
    if (providerId != null) 'provider_id': providerId,
    if (appointmentId != null) 'appointment_id': appointmentId,
    if (treatmentRequestId != null) 'treatment_request_id': treatmentRequestId,
    if (treatmentPlanId != null) 'treatment_plan_id': treatmentPlanId,
    if (treatmentSessionId != null) 'treatment_session_id': treatmentSessionId,
    'form_context': formContext.value,
    'status': status.value,
    'submitted_by_role': submittedByRole.value,
    if (submittedByName != null) 'submitted_by_name': submittedByName,
    if (submittedAt != null) 'submitted_at': submittedAt!.toIso8601String(),
    'responses': responses,
    'values': responses,
    if (signatures.isNotEmpty) 'signatures': signatures,
    if (initials.isNotEmpty) 'initials': initials,
    if (requiredSigners.isNotEmpty)
      'required_signers': requiredSigners.map((r) => r.value).toList(),
    if (completedSigners.isNotEmpty)
      'completed_signers': completedSigners.map((r) => r.value).toList(),
    if (pendingSigners.isNotEmpty)
      'pending_signers': pendingSigners.map((r) => r.value).toList(),
    if (signerRecords.isNotEmpty)
      'signer_records': signerRecords.map((k, v) => MapEntry(k, v.toJson())),
    'signing_order': signingOrder.value,
    'is_locked': isLocked,
    'is_final': isFinalExecution,
    if (auditMetadata.isNotEmpty) 'audit_metadata': auditMetadata,
    if (pdfUrl != null) 'pdf_url': pdfUrl,
  };
}

/// Complete, API-ready payload emitted by `SkinSyncFormRenderer` when a user
/// signs and submits a form. Host apps (`skinsync_ai`, `skinsync_clinic`,
/// `skinsync_admin`, `skinsync_clinic_portal`) receive this object and dispatch
/// it to their own backend APIs:
/// - When [shouldGenerateFinalPdf] is `true` (all required signers completed):
///   generate final executed A4 PDF, upload it, and submit with `is_final: true`.
/// - When [shouldGenerateFinalPdf] is `false` (co-signatures still pending):
///   submit structured JSON (`responses` + `signatures`) with `is_final: false`
///   and defer final PDF generation until the last required signer signs.
class FormSubmissionResult {
  const FormSubmissionResult({
    required this.formDefinition,
    required this.submission,
    required this.formContext,
    this.resolvedContextSnapshot = const <String, String>{},
  });

  final FormDefinitionModel formDefinition;
  final FormSubmissionModel submission;
  final FormContextHolder formContext;

  /// Flattened key-value snapshot of all resolved entity bindings at signing time
  /// (e.g., `clinic.name`, `payment.confirmed_charge_amount`, `clinic.policy_version`).
  final Map<String, String> resolvedContextSnapshot;

  Map<String, dynamic> get answers => submission.responses;
  Map<String, String> get signatures => submission.signatures;
  List<FormSignerRole> get requiredSigners => submission.requiredSigners;
  List<FormSignerRole> get completedSigners => submission.completedSigners;
  List<FormSignerRole> get pendingSigners => submission.pendingSigners;

  /// True ONLY when every required signer role has completed signing and the
  /// form should now be converted into the final immutable PDF and locked.
  bool get shouldGenerateFinalPdf => submission.isFinalExecution;

  /// Alias for [shouldGenerateFinalPdf].
  bool get isFinalLockedExecution => submission.isFinalExecution;

  /// Convenience API request body combining submission record & context snapshot.
  Map<String, dynamic> toSubmissionPayload() => <String, dynamic>{
    ...submission.toJson(),
    'resolved_context_snapshot': resolvedContextSnapshot,
  };
}
