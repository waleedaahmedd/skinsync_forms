import 'form_context.dart';
import 'form_schema.dart';

/// Workflow status for a Form Submission across apps
enum FormSubmissionStatus {
  assigned('assigned', 'Assigned'),
  pending('pending', 'Pending'),
  inProgress('in_progress', 'In Progress'),
  submitted('submitted', 'Submitted'),
  reviewed('reviewed', 'Reviewed'),
  signed('signed', 'Signed & Locked'),
  archived('archived', 'Archived');

  const FormSubmissionStatus(this.value, this.label);

  final String value;
  final String label;

  static FormSubmissionStatus fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return FormSubmissionStatus.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormSubmissionStatus.pending,
    );
  }
}

/// Cross-App Form Submission & Audit Record Architecture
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
    this.auditMetadata = const <String, dynamic>{},
    this.pdfUrl,
  })  : templateId = templateId ?? formId ?? 0,
        templateVersionId = templateVersionId ?? versionId ?? 'ver_initial',
        submittedAt = submittedAt,
        responses = responses ?? values ?? const <String, dynamic>{};

  factory FormSubmissionModel.fromJson(Map<String, dynamic> json) {
    final rawTemplateId = json['template_id'] ?? json['form_id'] ?? json['formId'];
    final parsedTemplateId = rawTemplateId is num
        ? rawTemplateId.toInt()
        : int.tryParse(rawTemplateId?.toString() ?? '') ?? 0;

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
      status: FormSubmissionStatus.fromString(json['status'] as String?),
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
      signatures:
          (json['signatures'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const <String, String>{},
      initials:
          (json['initials'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const <String, String>{},
      auditMetadata:
          (json['audit_metadata'] as Map<dynamic, dynamic>?)?.map(
            (k, v) => MapEntry(k.toString(), v),
          ) ??
          const <String, dynamic>{},
      pdfUrl: json['pdf_url'] as String? ?? json['pdfUrl'] as String?,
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
  final Map<String, dynamic> auditMetadata;
  final String? pdfUrl;

  // Compatibility aliases
  int get formId => templateId;
  String get versionId => templateVersionId;
  Map<String, dynamic> get values => responses;

  bool get isLocked =>
      status == FormSubmissionStatus.signed ||
      status == FormSubmissionStatus.archived;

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
    if (auditMetadata.isNotEmpty) 'audit_metadata': auditMetadata,
    if (pdfUrl != null) 'pdf_url': pdfUrl,
  };
}

/// Complete, API-ready payload emitted by `SkinSyncFormRenderer` when a user
/// signs and submits a form. Host apps (`skinsync_ai`, `skinsync_clinic`,
/// `skinsync_admin`, `skinsync_ai_crm`) receive this object and dispatch it to
/// their own backend APIs / cloud storage without coupling networking into
/// `skinsync_forms`.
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

  /// Convenience API request body combining submission record & context snapshot.
  Map<String, dynamic> toSubmissionPayload() => <String, dynamic>{
    ...submission.toJson(),
    'resolved_context_snapshot': resolvedContextSnapshot,
  };
}

