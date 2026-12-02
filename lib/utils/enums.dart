/// The 9 primary workflow categories for Forms & Documents across the SkinSync
/// ecosystem (Admin Portal, Clinic Portal, Provider App, Patient App).
enum FormPrimaryCategory {
  skinsyncToPatient(
    'skinsync_to_patient',
    'SkinSync → Patient',
    'SkinSync → Patient',
    'Platform-initiated patient registration, intake, connections, and marketing preferences.',
  ),
  skinsyncToClinic(
    'skinsync_to_clinic',
    'SkinSync → Clinic',
    'SkinSync → Clinic',
    'Platform-initiated practice onboarding, commercial, and health data agreements.',
  ),
  clinicToPatient(
    'clinic_to_patient',
    'Clinic → Patient',
    'Clinic → Patient',
    'Clinic-issued patient intake, consent, and billing forms.',
  ),
  websitePublicPolicies(
    'website_public_policies',
    'Website & Public Policies',
    'Website & Public',
    'Public terms, privacy notices, patient rights disclosures, AI info, and trust updates.',
  ),
  internalCompliance(
    'internal_compliance',
    'Internal Compliance',
    'Internal Compliance',
    'Internal privacy operations, access monitoring, security recovery, vendor oversight, and QA.',
  ),
  patientToClinic(
    'patient_to_clinic',
    'Patient → Clinic',
    'Patient → Clinic',
    'Patient-initiated clinic complaints, records/privacy requests, follow-ups, and billing cases.',
  ),
  patientToSkinsync(
    'patient_to_skinsync',
    'Patient → SkinSync',
    'Patient → SkinSync',
    'Patient-initiated platform clinic connection requests, account privacy, safety, and feedback.',
  ),
  clinicToSkinsync(
    'clinic_to_skinsync',
    'Clinic → SkinSync',
    'Clinic → SkinSync',
    'Clinic-initiated account changes, billing disputes, support escalations, and offboarding.',
  ),
  employeeHr(
    'employee_hr',
    'Employee & HR',
    'Employee & HR',
    'Staff & contractor onboarding, confidentiality, tax/payroll, clinical credentials, and exit forms.',
  );

  final String value;
  final String label;
  final String shortLabel;
  final String description;

  const FormPrimaryCategory(
    this.value,
    this.label,
    this.shortLabel,
    this.description,
  );

  static const String allDocumentsValue = 'all_documents';

  String get key => value;

  bool get isSkinsyncToPatient => this == FormPrimaryCategory.skinsyncToPatient;
  bool get isSkinsyncToClinic => this == FormPrimaryCategory.skinsyncToClinic;
  bool get isClinicToPatient => this == FormPrimaryCategory.clinicToPatient;
  bool get isWebsitePublicPolicies =>
      this == FormPrimaryCategory.websitePublicPolicies;
  bool get isInternalCompliance =>
      this == FormPrimaryCategory.internalCompliance;
  bool get isPatientToClinic => this == FormPrimaryCategory.patientToClinic;
  bool get isPatientToSkinsync => this == FormPrimaryCategory.patientToSkinsync;
  bool get isClinicToSkinsync => this == FormPrimaryCategory.clinicToSkinsync;
  bool get isEmployeeHr => this == FormPrimaryCategory.employeeHr;

  /// `Internal Compliance` documents are never published externally (`N/A`).
  bool get allowsExternalPublish => !isInternalCompliance;

  static List<String> get valuesList =>
      FormPrimaryCategory.values.map((e) => e.value).toList();

  static FormPrimaryCategory? tryFromValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final trimmed = value.trim();
    final val = trimmed.toLowerCase().replaceAll('-', '_');
    if (val == allDocumentsValue) {
      return null;
    }
    for (final category in FormPrimaryCategory.values) {
      if (category.value.toLowerCase() == val ||
          category.name.toLowerCase() == val ||
          category.label.toLowerCase() == trimmed.toLowerCase()) {
        return category;
      }
    }
    return null;
  }

  static FormPrimaryCategory fromValue(String? value) {
    return tryFromValue(value) ?? FormPrimaryCategory.skinsyncToPatient;
  }
}
