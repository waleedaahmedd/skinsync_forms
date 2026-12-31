import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';

/// Curated Form Builder widget categories derived directly from the production
/// JSON templates in `form_templates/` (`SS-018`, `SS-021`, `SS-022`, `SS-029`).
enum FormWidgetLibraryCategory {
  basic(
    '1. Input & Content',
    'Text, email, phone, radio choices, headings & callout notices',
    Icons.widgets_outlined,
  ),
  patientData(
    '2. Patient Data',
    'Auto-bound patient identity & contact fields (patient.*)',
    Icons.person_outline_rounded,
  ),
  clinicData(
    '3. Clinic Data',
    'Auto-bound clinic identity, contact & HIPAA officer fields (clinic.*)',
    Icons.local_hospital_outlined,
  ),
  appointmentPayment(
    '4. Appointment Data',
    'Auto-bound appointment key, scope & package fields (appointment.*)',
    Icons.event_note_outlined,
  ),
  tables(
    '5. Tables & Breakdowns',
    'Structured multi-column tables, invoices & itemized payment breakdowns (payment.*)',
    Icons.table_chart_outlined,
  ),
  consentLegal(
    '6. Consent, Legal & Audit',
    'Legal clauses, policy disclosures, attestations, e-signatures & timestamps (document.*)',
    Icons.draw_outlined,
  ),
  layoutSections(
    '7. Section Layout',
    'Organize form fields into structured sections',
    Icons.view_agenda_outlined,
  );

  const FormWidgetLibraryCategory(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;
}

/// Special section-level blueprints in Layout category.
enum SectionWidgetAction {
  standardSection,
  collapsibleSection,
  repeatableSection,
  conditionalSection,
}

/// Controlled key-binding descriptor for the exact entity keys & `{{tokens}}`
/// used across the production JSON form templates.
class FormTemplateBindingKey {
  const FormTemplateBindingKey({
    required this.key,
    required this.label,
    required this.group,
    required this.namespace,
    required this.sampleValue,
  });

  final String key;
  final String label;
  final String group;
  final FormBindingNamespace namespace;
  final String sampleValue;
}

/// Reusable Widget Blueprint in the Form Builder Left Panel.
class FormWidgetBlueprint {
  const FormWidgetBlueprint({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.fieldType,
    this.defaultFieldKey,
    this.profileMapping,
    this.bindingMode = FormBindingMode.autoPopulate,
    this.signerRole = FormSignerRole.patient,
    this.isRequired = false,
    this.isReadOnly = false,
    this.requireInitials = false,
    this.defaultOptions = const <String>[],
    this.contraindicationTriggers = const <String>[],
    this.defaultHelpText,
    this.defaultPlaceholder,
    this.photoTagCategory,
    this.badge,
    this.columnSpan = 1,
    this.rolePermissions = const FieldRolePermissions(),
    this.catalogConfig,
    this.paymentAuthConfig,
    this.policyConfig,
    this.attestationConfig,
    this.accessCheckConfig,
    this.tableConfig,
    this.sectionAction,
  });

  final String id;
  final FormWidgetLibraryCategory category;
  final String title;
  final String subtitle;
  final IconData icon;
  final FormDynamicFieldType fieldType;
  final String? defaultFieldKey;
  final String? profileMapping;
  final FormBindingMode bindingMode;
  final FormSignerRole signerRole;
  final bool isRequired;
  final bool isReadOnly;
  final bool requireInitials;
  final List<String> defaultOptions;
  final List<String> contraindicationTriggers;
  final String? defaultHelpText;
  final String? defaultPlaceholder;
  final String? photoTagCategory;
  final String? badge;
  final int columnSpan;
  final FieldRolePermissions rolePermissions;
  final CatalogWidgetConfig? catalogConfig;
  final PaymentAuthorizationConfig? paymentAuthConfig;
  final PolicyDisclosureConfig? policyConfig;
  final AttestationCheckboxesConfig? attestationConfig;
  final DocumentAccessCheckConfig? accessCheckConfig;
  final DataTableConfig? tableConfig;
  final SectionWidgetAction? sectionAction;

  /// Instantiates a [FormDynamicFieldModel] from this widget blueprint.
  FormDynamicFieldModel createField({
    required String uniqueId,
    required int order,
    required Set<String> existingFieldKeys,
  }) {
    var candidateKey =
        defaultFieldKey ??
        profileMapping ??
        FormDynamicFieldModel.generateStableKey(
          title,
          fallbackSuffix: uniqueId,
        );

    if (existingFieldKeys.contains(candidateKey.toLowerCase())) {
      var counter = 2;
      while (existingFieldKeys.contains(
        '${candidateKey}_$counter'.toLowerCase(),
      )) {
        counter++;
      }
      candidateKey = '${candidateKey}_$counter';
    }

    final hasEntityBinding =
        profileMapping != null && profileMapping!.trim().isNotEmpty;

    final isAutoAdminSig =
        fieldType == FormDynamicFieldType.signature &&
        signerRole.isAutoSignedByDefault;
    final isAutoAdminEmail =
        SkinSyncDefaultAdminSigner.isSignerEmailKey(candidateKey) ||
        SkinSyncDefaultAdminSigner.isSignerEmailKey(profileMapping);
    final isAutoAdminName =
        SkinSyncDefaultAdminSigner.isSignerNameKey(candidateKey) ||
        SkinSyncDefaultAdminSigner.isSignerNameKey(profileMapping);
    final isAutoAdminTitle =
        SkinSyncDefaultAdminSigner.isSignerTitleKey(candidateKey) ||
        SkinSyncDefaultAdminSigner.isSignerTitleKey(profileMapping);

    final resolvedDefaultValue = isAutoAdminSig || isAutoAdminName
        ? SkinSyncDefaultAdminSigner.name
        : isAutoAdminTitle
        ? SkinSyncDefaultAdminSigner.title
        : isAutoAdminEmail
        ? SkinSyncDefaultAdminSigner.legalEmail
        : null;

    return FormDynamicFieldModel(
      id: uniqueId,
      type: fieldType,
      label: title,
      fieldKey: candidateKey,
      helpText: defaultHelpText,
      placeholder: defaultPlaceholder,
      defaultValue: resolvedDefaultValue,
      isRequired: isRequired,
      isReadOnly:
          isReadOnly ||
          isAutoAdminSig ||
          isAutoAdminEmail ||
          isAutoAdminName ||
          isAutoAdminTitle,
      options: List<String>.from(defaultOptions),
      order: order,
      profileMapping: profileMapping,
      dataBinding: hasEntityBinding
          ? FieldDataBindingConfig(
              namespace: FormBindingNamespace.fromKey(profileMapping),
              entityKey: profileMapping,
              bindingMode: bindingMode,
            )
          : FieldDataBindingConfig(
              namespace: FormBindingNamespace.fromKey(candidateKey),
              bindingMode: isReadOnly
                  ? FormBindingMode.readOnly
                  : FormBindingMode.customMapping,
            ),
      catalogConfig: catalogConfig,
      paymentAuthConfig: paymentAuthConfig,
      policyConfig: policyConfig,
      attestationConfig: attestationConfig,
      accessCheckConfig: accessCheckConfig,
      tableConfig: tableConfig,
      rolePermissions: rolePermissions,
      signerRole: signerRole,
      requireInitials: requireInitials,
      contraindicationTriggers: List<String>.from(contraindicationTriggers),
      columnSpan: columnSpan,
      photoTagCategory: photoTagCategory,
    );
  }
}

/// Curated Form Builder Widget Library & Key Bindings aligned with the
/// production JSON form templates (`SS-018`, `SS-021`, `SS-022`, `SS-029`).
class FormWidgetLibraryCatalog {
  const FormWidgetLibraryCatalog._();

  /// Kept for backwards-compatible preview rendering of legacy Fitzpatrick fields.
  static const List<String> fitzpatrickOptions = <String>[
    'Type I — Very fair; always burns, never tans',
    'Type II — Fair; burns easily, tans minimally',
    'Type III — Medium; sometimes mild burn, tans uniformly',
    'Type IV — Olive / moderate brown; burns minimally, always tans well',
    'Type V — Brown; very rarely burns, tans very easily',
    'Type VI — Deeply pigmented dark brown; never burns',
  ];

  /// Namespaces actively used across production JSON form templates.
  static const List<FormBindingNamespace> templateBindingNamespaces =
      <FormBindingNamespace>[
        FormBindingNamespace.patient,
        FormBindingNamespace.clinic,
        FormBindingNamespace.provider,
        FormBindingNamespace.appointment,
        FormBindingNamespace.form,
      ];

  /// Exact entity keys & `{{tokens}}` referenced across `SS-018`, `SS-021`,
  /// `SS-022`, and `SS-029`.
  static const List<FormTemplateBindingKey> templateBindingKeys =
      <FormTemplateBindingKey>[
        // Patient Data
        FormTemplateBindingKey(
          key: 'patient.title',
          label: 'Patient Title',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Ms',
        ),
        FormTemplateBindingKey(
          key: 'patient.full_name',
          label: 'Patient Full Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Sarah Johnson',
        ),
        FormTemplateBindingKey(
          key: 'patient.first_name',
          label: 'Patient First Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Sarah',
        ),
        FormTemplateBindingKey(
          key: 'patient.middle_name',
          label: 'Patient Middle Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Marie',
        ),
        FormTemplateBindingKey(
          key: 'patient.middle_initial',
          label: 'Patient Middle Initial',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'M',
        ),
        FormTemplateBindingKey(
          key: 'patient.last_name',
          label: 'Patient Last Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Johnson',
        ),
        FormTemplateBindingKey(
          key: 'patient.preferred_name',
          label: 'Patient Preferred Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Sarah',
        ),
        FormTemplateBindingKey(
          key: 'patient.phone_number',
          label: 'Patient Phone Number',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '+1 (555) 234-5678',
        ),
        FormTemplateBindingKey(
          key: 'patient.home_phone',
          label: 'Patient Home Phone',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '+1 (555) 234-0100',
        ),
        FormTemplateBindingKey(
          key: 'patient.work_phone',
          label: 'Patient Work Phone',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '+1 (555) 234-0200',
        ),
        FormTemplateBindingKey(
          key: 'patient.date_of_birth',
          label: 'Patient Date of Birth',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '1990-01-15',
        ),
        FormTemplateBindingKey(
          key: 'patient.gender',
          label: 'Patient Gender',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'F',
        ),
        FormTemplateBindingKey(
          key: 'patient.email',
          label: 'Patient Email Address',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'sarah.johnson@example.com',
        ),
        FormTemplateBindingKey(
          key: 'patient.address',
          label: 'Patient Mailing Address',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '200 Sample Lane, Apt 4, Chicago, IL 60602',
        ),
        FormTemplateBindingKey(
          key: 'patient.street_address',
          label: 'Patient Street Address',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '200 Sample Lane, Apt 4',
        ),
        FormTemplateBindingKey(
          key: 'patient.city',
          label: 'Patient City',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Chicago',
        ),
        FormTemplateBindingKey(
          key: 'patient.state',
          label: 'Patient State',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'IL',
        ),
        FormTemplateBindingKey(
          key: 'patient.zip',
          label: 'Patient ZIP Code',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '60602',
        ),
        FormTemplateBindingKey(
          key: 'patient.preferred_language',
          label: 'Patient Preferred Language',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'English',
        ),
        FormTemplateBindingKey(
          key: 'patient.appointment_reminders',
          label: 'Patient Appointment Reminders',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Text, Email',
        ),
        FormTemplateBindingKey(
          key: 'patient.emergency_contact_name',
          label: 'Emergency Contact Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Michael Johnson',
        ),
        FormTemplateBindingKey(
          key: 'patient.emergency_contact_relationship',
          label: 'Emergency Contact Relationship',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Spouse',
        ),
        FormTemplateBindingKey(
          key: 'patient.emergency_contact_phone',
          label: 'Emergency Contact Phone',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '+1 (555) 987-6543',
        ),
        FormTemplateBindingKey(
          key: 'patient.photo_id_status',
          label: 'Photo ID Status (My Profile)',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'On file',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_card_status',
          label: 'Insurance Card Status (My Profile)',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Both sides',
        ),
        FormTemplateBindingKey(
          key: 'patient.payment_preference',
          label: 'Patient Payment Preference',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Insurance',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_insurer',
          label: 'Insurance Insurer',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Blue Cross Blue Shield',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_member_id',
          label: 'Insurance Member ID',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'XYZ987654321',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_group_number',
          label: 'Insurance Group Number',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'GRP-44210',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_policyholder_name',
          label: 'Insurance Policyholder Name',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Sarah Johnson',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_policyholder_dob',
          label: 'Insurance Policyholder Date of Birth',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: '01/15/1990',
        ),
        FormTemplateBindingKey(
          key: 'patient.insurance_policyholder_relationship',
          label: 'Insurance Policyholder Relationship',
          group: 'Patient',
          namespace: FormBindingNamespace.patient,
          sampleValue: 'Self',
        ),
        FormTemplateBindingKey(
          key: 'clinical.conditions_entries',
          label: 'Clinical: Medical Conditions Table',
          group: 'Clinical',
          namespace: FormBindingNamespace.clinical,
          sampleValue: 'Rosacea (Current)',
        ),
        FormTemplateBindingKey(
          key: 'clinical.surgeries_treatments_entries',
          label: 'Clinical: Surgeries & Treatments Table',
          group: 'Clinical',
          namespace: FormBindingNamespace.clinical,
          sampleValue: 'Botox - Glabella (2025)',
        ),
        FormTemplateBindingKey(
          key: 'clinical.medications_entries',
          label: 'Clinical: Medications & Supplements Table',
          group: 'Clinical',
          namespace: FormBindingNamespace.clinical,
          sampleValue: 'Daily Multivitamin (Supplement)',
        ),
        FormTemplateBindingKey(
          key: 'clinical.allergies_entries',
          label: 'Clinical: Allergies & Sensitivities Table',
          group: 'Clinical',
          namespace: FormBindingNamespace.clinical,
          sampleValue: 'Lidocaine (Mild)',
        ),

        // Clinic Data
        FormTemplateBindingKey(
          key: 'clinic.name',
          label: 'Clinic Legal Name',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'SkinSync Aesthetic Clinic - Beverly Hills',
        ),
        FormTemplateBindingKey(
          key: 'clinic.legal_name',
          label: 'Clinic Legal Entity Name',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'SkinSync Aesthetic Clinic LLC',
        ),
        FormTemplateBindingKey(
          key: 'clinic.owner_name',
          label: 'Clinic Authorized Representative Name',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'Dr. Elena Rostova',
        ),
        FormTemplateBindingKey(
          key: 'clinic.owner_email',
          label: 'Clinic Authorized Representative Email',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'owner@skinsyncclinic.com',
        ),
        FormTemplateBindingKey(
          key: 'clinic.owner_title',
          label: 'Clinic Authorized Representative Title',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'Clinic Owner / Medical Director',
        ),
        FormTemplateBindingKey(
          key: 'clinic.phone',
          label: 'Clinic Phone',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '+1 (310) 555-0199',
        ),
        FormTemplateBindingKey(
          key: 'clinic.email',
          label: 'Clinic Email',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'concierge@skinsyncclinic.com',
        ),
        FormTemplateBindingKey(
          key: 'clinic.address',
          label: 'Clinic Address',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210',
        ),
        FormTemplateBindingKey(
          key: 'clinic.platform_fee_percent',
          label: 'Clinic Platform Fee (%)',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'As agreed separately',
        ),
        FormTemplateBindingKey(
          key: 'clinic.monthly_subscription_fee',
          label: 'Clinic Monthly Subscription Fee (\$)',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'As agreed separately',
        ),
        FormTemplateBindingKey(
          key: 'clinic.privacy_officer_phone',
          label: 'Clinic Privacy Officer Phone',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '+1 (310) 555-0142',
        ),
        FormTemplateBindingKey(
          key: 'clinic.privacy_officer_email',
          label: 'Clinic Privacy Officer Email',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'privacy@skinsyncclinic.com',
        ),
        FormTemplateBindingKey(
          key: 'clinic.npi',
          label: 'Clinic Organization NPI',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '1234567890',
        ),
        FormTemplateBindingKey(
          key: 'clinic.entity_provider_status',
          label: 'Clinic Entity / Provider Status',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'Organization health care provider',
        ),
        FormTemplateBindingKey(
          key: 'clinic.security_contact',
          label: 'Clinic Security / Incident Contact',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'Security / Incident Contact; 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210; +1 (310) 555-0142',
        ),
        FormTemplateBindingKey(
          key: 'clinic.approved_data_locations',
          label: 'Clinic Approved Data Locations',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'United States only unless separately approved in writing',
        ),
        FormTemplateBindingKey(
          key: 'clinic.cancellation_refund_policy',
          label: 'Clinic Cancellation / Refund Policy',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'Cancellations made at least 24 hours before the appointment are eligible for a full refund or reschedule.',
        ),
        FormTemplateBindingKey(
          key: 'clinic.policy_version',
          label: 'Clinic Policy Version',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'Policy v2.1',
        ),
        FormTemplateBindingKey(
          key: 'clinic.media_withdrawal_contact',
          label: 'Clinic Written Media Withdrawal Contact',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'privacy@skinsyncclinic.com | 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210',
        ),
        FormTemplateBindingKey(
          key: 'clinic.accepted_payment_methods',
          label: 'Clinic Accepted Payment Methods',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'credit and debit cards',
        ),
        FormTemplateBindingKey(
          key: 'clinic.billing_email',
          label: 'Clinic Billing Email',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'billing@skinsyncclinic.com',
        ),
        FormTemplateBindingKey(
          key: 'clinic.processing_fee_enabled',
          label: 'Clinic Processing Fee Enabled',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: 'true',
        ),
        FormTemplateBindingKey(
          key: 'clinic.processing_fee_disclosure',
          label: 'Clinic Processing Fee Disclosure',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'A 2% processing fee applies to eligible credit card payments. When a fee applies, we will show the fee and the total before you approve payment.',
        ),
        FormTemplateBindingKey(
          key: 'clinic.notice_hours',
          label: 'Clinic Free Change Notice Window (Hours)',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '24',
        ),
        FormTemplateBindingKey(
          key: 'clinic.late_minutes',
          label: 'Clinic Late Arrival Grace Period (Minutes)',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '15',
        ),
        FormTemplateBindingKey(
          key: 'clinic.change_contact',
          label: 'Clinic Change & Late Arrival Contact Instructions',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'Call or email the clinic using the contact details above. Please call if you will be late.',
        ),
        FormTemplateBindingKey(
          key: 'clinic.late_cancellation_fee_display',
          label: 'Clinic Late Cancellation Fee Display',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '\$100 fee may apply',
        ),
        FormTemplateBindingKey(
          key: 'clinic.no_show_fee_display',
          label: 'Clinic Missed Appointment Fee Display',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '\$100 fee may apply',
        ),
        FormTemplateBindingKey(
          key: 'clinic.late_arrival_reschedule_fee_display',
          label: 'Clinic Late Arrival Reschedule Fee Display',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue: '\$100 fee may apply',
        ),
        FormTemplateBindingKey(
          key: 'clinic.appointment_policy_exception_text',
          label: 'Clinic Appointment Fee Exception & Review Text',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'If you arrive late and we can still see you, there is no late-arrival fee. If we initiate a schedule change, there is no fee. Call or email us to request a review, including after an illness or emergency.',
        ),
        FormTemplateBindingKey(
          key: 'clinic.esign_sample_pdf_url',
          label: 'Clinic E-SIGN Sample PDF URL',
          group: 'Clinic',
          namespace: FormBindingNamespace.clinic,
          sampleValue:
              'https://cdn.skinsyncai.com/samples/esign-sample-document.pdf',
        ),

        // Provider Data
        FormTemplateBindingKey(
          key: 'provider.name',
          label: 'Treating Provider Name',
          group: 'Provider',
          namespace: FormBindingNamespace.provider,
          sampleValue: 'Dr. Alex Morgan',
        ),
        FormTemplateBindingKey(
          key: 'provider.credentials',
          label: 'Provider Role / Credentials',
          group: 'Provider',
          namespace: FormBindingNamespace.provider,
          sampleValue: 'MD, Board-Certified Dermatologist',
        ),

        // Appointment & Scope Data
        FormTemplateBindingKey(
          key: 'appointment.appointment_key',
          label: 'Appointment Key / ID',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'APT-2026-08421',
        ),
        FormTemplateBindingKey(
          key: 'appointment.approved_scope_version',
          label: 'Approved Scope Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Scope v1.0 (Approved)',
        ),
        FormTemplateBindingKey(
          key: 'appointment.package_version',
          label: 'Appointment Package Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Package v1.1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.completed_at',
          label: 'Actual Completion Date & Time',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Oct 24, 2026 2:15 PM',
        ),
        FormTemplateBindingKey(
          key: 'appointment.treatment_record_id',
          label: 'Finalized Treatment Record ID',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'TR-1042-v1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.packet_version',
          label: 'Post-Treatment Packet Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'PKT-1042-v1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.aftercare_instructions',
          label: 'Delivered Aftercare Instructions',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'Avoid rubbing or massaging the treated area for 24 hours. Remain upright for 4 hours and avoid strenuous exercise today. Contact the clinic immediately if you experience unexpected swelling, vision changes, or signs of infection.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.aftercare_version',
          label: 'Aftercare Instruction Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Aftercare v1.1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.clinic_packet_status',
          label: 'Clinic Packet Delivery Status',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Notified > Downloaded > External EHR upload confirmed',
        ),
        FormTemplateBindingKey(
          key: 'appointment.ehr_upload_confirmation',
          label: 'External EHR Upload Confirmation',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Dr. Alex Morgan / 2026-10-24 14:35 / EHR-REF-1042',
        ),
        FormTemplateBindingKey(
          key: 'appointment.health_update_version',
          label: 'Health Update Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'HU-1042-v1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.health_update_submitted_at',
          label: 'Health Update Submitted Timestamp',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Oct 24, 2026 1:40 PM',
        ),
        FormTemplateBindingKey(
          key: 'appointment.scope_summary',
          label: 'Approved Scope Summary',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'Frown-line treatment using Botox Cosmetic, 20 units, at \$280.00',
        ),
        FormTemplateBindingKey(
          key: 'appointment.consent_version',
          label: 'Signed Consent Version',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Consent v1.1',
        ),
        FormTemplateBindingKey(
          key: 'appointment.scheduled_at',
          label: 'Appointment Scheduled Date & Time',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'Nov 5, 2026 10:00 AM',
        ),
        FormTemplateBindingKey(
          key: 'appointment.treatment_scope_description',
          label: 'Treatment Scope & Included Services',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'The proposed treatment is intended to temporarily improve the appearance of the selected facial lines. The included service is the treatment appointment and one follow-up assessment within 14 days. Additional injections are excluded unless separately approved.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.disclosure_benefits_limitations',
          label: 'Clinical Disclosure: Benefits & Limitations',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'Temporary softening of dynamic glabellar lines typically develops within 3-7 days, peaks around 14 days, and lasts approximately 3-4 months. Individual results vary and a particular outcome is not guaranteed.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.disclosure_risks_alternatives',
          label: 'Clinical Disclosure: Risks & Alternatives',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'Material risks include bruising, swelling, redness, tenderness, headache, asymmetry, eyelid or brow ptosis, and rare allergic or distant spread reactions. Alternatives include no treatment, topical skincare, or alternative neuromodulators.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.disclosure_patient_specific',
          label: 'Clinical Disclosure: Patient-Specific Matters',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'No contraindications identified during provider assessment; baseline facial symmetry and dosing plan reviewed with patient.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.disclosure_preparation_aftercare',
          label: 'Clinical Disclosure: Preparation & Aftercare',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'Avoid blood-thinning supplements if cleared by your physician before treatment. Remain upright for 4 hours and avoid rubbing the treated area or strenuous exercise for 24 hours. Contact the clinic or seek urgent care for vision changes, breathing difficulty, or severe swelling.',
        ),
        FormTemplateBindingKey(
          key: 'appointment.media_preview_summary',
          label: 'Attached Media Preview ID & Description',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'PRV-2026-1042 - Before-and-after frown-line photo pair with neutral background, no caption identifiers',
        ),
        FormTemplateBindingKey(
          key: 'appointment.media_authorization_expiration_date',
          label: 'Media Authorization Expiration Date',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue: 'November 29, 2028',
        ),
        FormTemplateBindingKey(
          key: 'appointment.media_third_party_remuneration',
          label: 'Media Third-Party Remuneration Statement',
          group: 'Appointment',
          namespace: FormBindingNamespace.appointment,
          sampleValue:
              'None - The clinic receives no payment from any third party for this promotion.',
        ),

        // Payment & Financial Tokens
        FormTemplateBindingKey(
          key: 'payment.deposit_credit_applied',
          label: 'Deposit / Credit Applied',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$0.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.confirmed_charge_amount',
          label: 'Confirmed Charge Amount',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$280.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.max_hold_amount',
          label: 'Maximum Authorization Hold',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$350.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.total_charges',
          label: 'Total Final Charges',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$280.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.amount_paid',
          label: 'Payment Received Amount',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$280.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.payment_status',
          label: 'Payment Verification Status',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: 'verified paid',
        ),
        FormTemplateBindingKey(
          key: 'payment.remaining_balance',
          label: 'Remaining Balance',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: '\$0.00',
        ),
        FormTemplateBindingKey(
          key: 'payment.method_summary',
          label: 'Payment Method Summary',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: 'Visa ending in 4242',
        ),
        FormTemplateBindingKey(
          key: 'payment.payment_timing',
          label: 'Payment Timing',
          group: 'Payment',
          namespace: FormBindingNamespace.form,
          sampleValue: 'Before treatment',
        ),

        // Document & Audit Stamps
        FormTemplateBindingKey(
          key: 'document.effective_date',
          label: 'Document Effective Date',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: 'November 29, 2026',
        ),
        FormTemplateBindingKey(
          key: 'document.signed_date',
          label: 'Date & Time Signed / Recorded',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: 'Nov 29, 2026 10:30 AM',
        ),
        FormTemplateBindingKey(
          key: 'document.signed_package_version',
          label: 'Signed Package Version',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: 'Package v1.1',
        ),
        FormTemplateBindingKey(
          key: 'form.skinsync_signer_name',
          label: 'SkinSync Authorized Representative Name',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: SkinSyncDefaultAdminSigner.name,
        ),
        FormTemplateBindingKey(
          key: 'form.skinsync_signer_title',
          label: 'SkinSync Authorized Representative Title',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: SkinSyncDefaultAdminSigner.title,
        ),
        FormTemplateBindingKey(
          key: 'form.skinsync_signer_email',
          label: 'SkinSync Legal Email',
          group: 'Document',
          namespace: FormBindingNamespace.form,
          sampleValue: SkinSyncDefaultAdminSigner.legalEmail,
        ),
      ];

  static FormTemplateBindingKey? findBindingKey(String? key) {
    if (key == null || key.trim().isEmpty) return null;
    final lower = key.trim().toLowerCase();
    for (final item in templateBindingKeys) {
      if (item.key.toLowerCase() == lower) {
        return item;
      }
    }
    return null;
  }

  static String? sampleValueForKey(String? key) {
    final fromSchema = PatientProfileKey.fromKey(key)?.sampleValue;
    if (fromSchema != null && fromSchema.isNotEmpty) {
      return fromSchema;
    }
    return findBindingKey(key)?.sampleValue;
  }

  /// Builds a rich sample [FormContextHolder] populated with realistic values
  /// for every curated template binding key (ideal for Admin/Clinic preview & PDF tests).
  static FormContextHolder sampleFormContext() {
    return const FormContextHolder(
      patientData: <String, dynamic>{
        'title': 'Ms',
        'full_name': 'Sarah Johnson',
        'first_name': 'Sarah',
        'middle_name': 'Marie',
        'middle_initial': 'M',
        'last_name': 'Johnson',
        'preferred_name': 'Sarah',
        'phone_number': '+1 (555) 234-5678',
        'home_phone': '+1 (555) 234-0100',
        'work_phone': '+1 (555) 234-0200',
        'date_of_birth': '01/15/1990',
        'gender': 'F',
        'email': 'sarah.johnson@example.com',
        'address': '200 Sample Lane, Apt 4, Chicago, IL 60602',
        'street_address': '200 Sample Lane, Apt 4',
        'city': 'Chicago',
        'state': 'IL',
        'zip': '60602',
        'preferred_language': 'English',
        'appointment_reminders': <String>['Text', 'Email'],
        'emergency_contact_name': 'Michael Johnson',
        'emergency_contact_relationship': 'Spouse',
        'emergency_contact_phone': '+1 (555) 987-6543',
        'photo_id_status': 'On file',
        'insurance_card_status': 'Both sides',
        'payment_preference': 'Insurance',
        'insurance_insurer': 'Blue Cross Blue Shield',
        'insurance_member_id': 'XYZ987654321',
        'insurance_group_number': 'GRP-44210',
        'insurance_policyholder_name': 'Sarah Johnson',
        'insurance_policyholder_dob': '01/15/1990',
        'insurance_policyholder_relationship': 'Self',
      },
      clinicalData: <String, dynamic>{
        'conditions_entries': <Map<String, String>>[
          <String, String>{
            'condition': 'Mild rosacea',
            'status': 'Current',
            'details': 'Mild facial flushing since 2022',
          },
        ],
        'surgeries_treatments_entries': <Map<String, String>>[
          <String, String>{
            'procedure_and_area': 'Botox - Glabella',
            'when': '2025',
            'notes': '20 units, no complications',
          },
        ],
        'medications_entries': <Map<String, String>>[
          <String, String>{
            'name': 'Daily Multivitamin',
            'type': 'Supplement',
            'dose_unit': '1 tablet',
            'frequency': 'Once daily',
            'status': 'Active',
          },
        ],
        'allergies_entries': <Map<String, String>>[
          <String, String>{
            'substance': 'Adhesive tape',
            'reaction_details': 'Mild skin redness',
            'severity': 'Mild',
          },
        ],
      },
      clinicData: <String, dynamic>{
        'name': 'SkinSync Aesthetic Clinic - Beverly Hills',
        'legal_name': 'SkinSync Aesthetic Clinic LLC',
        'owner_name': 'Dr. Elena Rostova',
        'owner_email': 'owner@skinsyncclinic.com',
        'owner_title': 'Clinic Owner / Medical Director',
        'phone': '+1 (310) 555-0199',
        'email': 'concierge@skinsyncclinic.com',
        'address': '450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210',
        'privacy_officer_phone': '+1 (310) 555-0142',
        'privacy_officer_email': 'privacy@skinsyncclinic.com',
        'npi': '1234567890',
        'entity_provider_status': 'Organization health care provider',
        'security_contact':
            'Security / Incident Contact; 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210; +1 (310) 555-0142',
        'approved_data_locations':
            'United States only unless separately approved in writing',
        'cancellation_refund_policy':
            'Cancellations made at least 24 hours before the appointment are eligible for a full refund or reschedule.',
        'policy_version': 'Policy v2.1',
        'media_withdrawal_contact':
            'privacy@skinsyncclinic.com | 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210',
        'accepted_payment_methods': 'credit and debit cards',
        'billing_email': 'billing@skinsyncclinic.com',
        'processing_fee_enabled': 'true',
        'processing_fee_disclosure':
            'A 2% processing fee applies to eligible credit card payments. When a fee applies, we will show the fee and the total before you approve payment.',
        'notice_hours': '24',
        'late_minutes': '15',
        'change_contact':
            'Call or email the clinic using the contact details above. Please call if you will be late.',
        'late_cancellation_fee_display': '\$100 fee may apply',
        'no_show_fee_display': '\$100 fee may apply',
        'late_arrival_reschedule_fee_display': '\$100 fee may apply',
        'appointment_policy_exception_text':
            'If you arrive late and we can still see you, there is no late-arrival fee. If we initiate a schedule change, there is no fee. Call or email us to request a review, including after an illness or emergency.',
        'esign_sample_pdf_url':
            'https://cdn.skinsyncai.com/samples/esign-sample-document.pdf',
        'platform_fee_percent': 'As agreed separately',
        'monthly_subscription_fee': 'As agreed separately',
        'appointment_policy_fee_rows': <Map<String, dynamic>>[
          <String, dynamic>{
            'rule': 'Cancel or reschedule at least 24 hours before the visit',
            'fee': 'No fee',
          },
          <String, dynamic>{
            'rule': 'Cancel or reschedule less than 24 hours before the visit',
            'fee': '\$100 fee may apply',
          },
          <String, dynamic>{
            'rule': 'Miss the visit without contacting the clinic',
            'fee': '\$100 fee may apply',
          },
          <String, dynamic>{
            'rule':
                'Arrive more than 15 minutes late and the visit must be rescheduled',
            'fee': '\$100 fee may apply',
          },
        ],
      },
      providerData: <String, dynamic>{
        'name': 'Dr. Elena Rostova, MD',
        'role': 'Board-Certified Dermatologist',
        'credentials': 'MD, Board-Certified Dermatologist',
      },
      appointmentData: <String, dynamic>{
        'appointment_key': 'APT-2026-08421',
        'scheduled_at': 'Nov 5, 2026 10:00 AM',
        'approved_scope_version': 'Scope v1.0 (Approved)',
        'package_version': 'Package v1.1',
        'completed_at': 'Oct 24, 2026 2:15 PM',
        'treatment_record_id': 'TR-1042-v1',
        'packet_version': 'PKT-1042-v1',
        'aftercare_instructions':
            'Avoid rubbing or massaging the treated area for 24 hours. Remain upright for 4 hours and avoid strenuous exercise today. Contact the clinic immediately if you experience unexpected swelling, vision changes, or signs of infection.',
        'aftercare_version': 'Aftercare v1.1',
        'clinic_packet_status':
            'Notified > Downloaded > External EHR upload confirmed',
        'ehr_upload_confirmation':
            'Dr. Elena Rostova, MD / 2026-10-24 14:35 / EHR-REF-1042',
        'health_update_version': 'HU-1042-v1',
        'health_update_submitted_at': 'Oct 24, 2026 1:40 PM',
        'scope_summary':
            'Frown-line treatment using Botox Cosmetic, 20 units, at \$280.00',
        'consent_version': 'Consent v1.1',
        'treatment_scope_description':
            'The proposed treatment is intended to temporarily improve the appearance of the selected facial lines. The included service is the treatment appointment and one follow-up assessment within 14 days. Additional injections are excluded unless separately approved.',
        'disclosure_benefits_limitations':
            'Temporary softening of dynamic glabellar lines typically develops within 3-7 days, peaks around 14 days, and lasts approximately 3-4 months. Individual results vary and a particular outcome is not guaranteed.',
        'disclosure_risks_alternatives':
            'Material risks include bruising, swelling, redness, tenderness, headache, asymmetry, eyelid or brow ptosis, and rare allergic or distant spread reactions. Alternatives include no treatment, topical skincare, or alternative neuromodulators.',
        'disclosure_patient_specific':
            'No contraindications identified during provider assessment; baseline facial symmetry and dosing plan reviewed with patient.',
        'disclosure_preparation_aftercare':
            'Avoid blood-thinning supplements if cleared by your physician before treatment. Remain upright for 4 hours and avoid rubbing the treated area or strenuous exercise for 24 hours. Contact the clinic or seek urgent care for vision changes, breathing difficulty, or severe swelling.',
        'media_preview_summary':
            'PRV-2026-1042 - Before-and-after frown-line photo pair with neutral background, no caption identifiers',
        'media_authorization_expiration_date': 'November 29, 2028',
        'media_third_party_remuneration':
            'None - The clinic receives no payment from any third party for this promotion.',
        'consent_treatments': <Map<String, dynamic>>[
          <String, dynamic>{
            'treatment_area': 'Botox Cosmetic treatment - Frown lines',
            'product_quantity': 'Botox Cosmetic; 20 units',
            'agreed_price': '\$14.00/unit (\$280.00 total)',
          },
        ],
        'completed_treatments': <Map<String, dynamic>>[
          <String, dynamic>{
            'completed_treatment': 'Frown-line treatment',
            'actual_product_quantity': 'Botox Cosmetic; 20 units',
            'charge': '\$280.00',
          },
        ],
      },
      paymentData: <String, dynamic>{
        'deposit_credit_applied': '\$0.00',
        'confirmed_charge_amount': '\$280.00',
        'max_hold_amount': '\$350.00',
        'total_charges': '\$280.00',
        'amount_paid': '\$280.00',
        'payment_status': 'verified paid',
        'remaining_balance': '\$0.00',
        'method_summary': 'Visa ending in 4242',
        'payment_timing': 'Before treatment',
      },
      customData: <String, dynamic>{
        'effective_date': 'November 29, 2026',
        'document.effective_date': 'November 29, 2026',
        'signed_date': 'Nov 29, 2026 10:30 AM',
        'document.signed_date': 'Nov 29, 2026 10:30 AM',
        'signed_package_version': 'Package v1.1',
        'document.signed_package_version': 'Package v1.1',
        'skinsync_signer_name': SkinSyncDefaultAdminSigner.name,
        'form.skinsync_signer_name': SkinSyncDefaultAdminSigner.name,
        'skinsync_signer_title': SkinSyncDefaultAdminSigner.title,
        'form.skinsync_signer_title': SkinSyncDefaultAdminSigner.title,
        'skinsync_signer_email': SkinSyncDefaultAdminSigner.legalEmail,
        'form.skinsync_signer_email': SkinSyncDefaultAdminSigner.legalEmail,
        'skinsync_legal_email': SkinSyncDefaultAdminSigner.legalEmail,
        'form.skinsync_legal_email': SkinSyncDefaultAdminSigner.legalEmail,
      },
    );
  }

  static const List<FormWidgetBlueprint> allWidgets = <FormWidgetBlueprint>[
    // =========================================================================
    // 1. INPUT & CONTENT WIDGETS
    // =========================================================================
    FormWidgetBlueprint(
      id: 'basic_text_field',
      category: FormWidgetLibraryCategory.basic,
      title: 'Short Text Field',
      subtitle: 'Single-line text input (signer name, representative, authority)',
      icon: Icons.short_text_rounded,
      fieldType: FormDynamicFieldType.shortText,
      defaultPlaceholder: 'Enter response...',
    ),
    FormWidgetBlueprint(
      id: 'basic_email_field',
      category: FormWidgetLibraryCategory.basic,
      title: 'Email Field',
      subtitle: 'Validated email address input',
      icon: Icons.email_outlined,
      fieldType: FormDynamicFieldType.email,
      defaultPlaceholder: 'name@example.com',
    ),
    FormWidgetBlueprint(
      id: 'basic_phone_field',
      category: FormWidgetLibraryCategory.basic,
      title: 'Phone Field',
      subtitle: 'Formatted phone or mobile number input',
      icon: Icons.phone_outlined,
      fieldType: FormDynamicFieldType.phone,
      defaultPlaceholder: '(312) 555-0199',
    ),
    FormWidgetBlueprint(
      id: 'basic_radio_buttons',
      category: FormWidgetLibraryCategory.basic,
      title: 'Radio Buttons',
      subtitle:
          'Single-choice decision or preference options with {{token}} support',
      icon: Icons.radio_button_checked_rounded,
      fieldType: FormDynamicFieldType.radioButton,
      defaultOptions: <String>['Option A', 'Option B'],
    ),
    FormWidgetBlueprint(
      id: 'basic_section_header',
      category: FormWidgetLibraryCategory.basic,
      title: 'Section Heading',
      subtitle: 'Sub-heading title & guidance text inside a section',
      icon: Icons.title_rounded,
      fieldType: FormDynamicFieldType.sectionHeading,
      defaultFieldKey: 'layout.section_heading',
      isReadOnly: true,
      defaultHelpText: 'Add supporting instructions with {{clinic.name}} tokens.',
    ),
    FormWidgetBlueprint(
      id: 'basic_instructional_text',
      category: FormWidgetLibraryCategory.basic,
      title: 'Instructional Text',
      subtitle: 'Read-only guidance paragraph with {{token}} support',
      icon: Icons.notes_rounded,
      fieldType: FormDynamicFieldType.instructionalText,
      defaultFieldKey: 'form.instructional_text',
      isReadOnly: true,
      defaultHelpText: 'Please review this notice carefully before continuing.',
    ),
    FormWidgetBlueprint(
      id: 'basic_alert_block',
      category: FormWidgetLibraryCategory.basic,
      title: 'Alert / Notice Callout',
      subtitle:
          'Conditional or informational callout banner with {{token}} support',
      icon: Icons.info_outline_rounded,
      fieldType: FormDynamicFieldType.alertBlock,
      defaultFieldKey: 'form.alert_notice',
      isReadOnly: true,
      defaultHelpText:
          'Notice for {{clinic.name}}: Your selection has been recorded.',
    ),

    // =========================================================================
    // 2. PATIENT DATA WIDGETS (patient.*)
    // =========================================================================
    FormWidgetBlueprint(
      id: 'patient_full_name',
      category: FormWidgetLibraryCategory.patientData,
      title: 'Patient Full Name',
      subtitle: 'Auto-populated read-only from patient.full_name',
      icon: Icons.badge_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'patient.full_name',
      profileMapping: 'patient.full_name',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      badge: 'patient.*',
    ),
    FormWidgetBlueprint(
      id: 'patient_phone',
      category: FormWidgetLibraryCategory.patientData,
      title: 'Patient Phone Number',
      subtitle: 'Pre-filled & write-back to patient.phone_number',
      icon: Icons.contact_phone_outlined,
      fieldType: FormDynamicFieldType.phone,
      defaultFieldKey: 'patient.clinic_preferred_phone',
      profileMapping: 'patient.phone_number',
      bindingMode: FormBindingMode.writeBack,
      defaultPlaceholder: '(312) 555-0199',
      isRequired: true,
      badge: 'patient.*',
    ),

    // =========================================================================
    // 3. CLINIC DATA WIDGETS (clinic.*)
    // =========================================================================
    FormWidgetBlueprint(
      id: 'clinic_name',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Legal Name',
      subtitle: 'Auto-populated from clinic.name',
      icon: Icons.business_rounded,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.name',
      profileMapping: 'clinic.name',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      badge: 'clinic.*',
    ),
    FormWidgetBlueprint(
      id: 'clinic_phone',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Phone',
      subtitle: 'Auto-populated from clinic.phone',
      icon: Icons.support_agent_rounded,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.phone',
      profileMapping: 'clinic.phone',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'clinic.*',
    ),
    FormWidgetBlueprint(
      id: 'clinic_email',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Email',
      subtitle: 'Auto-populated from clinic.email',
      icon: Icons.alternate_email_rounded,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.email',
      profileMapping: 'clinic.email',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'clinic.*',
    ),
    FormWidgetBlueprint(
      id: 'clinic_address',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Address',
      subtitle: 'Auto-populated from clinic.address',
      icon: Icons.place_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.address',
      profileMapping: 'clinic.address',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      badge: 'clinic.*',
    ),
    FormWidgetBlueprint(
      id: 'clinic_privacy_officer_phone',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Privacy Officer Phone',
      subtitle: 'HIPAA Privacy Officer telephone (clinic.privacy_officer_phone)',
      icon: Icons.privacy_tip_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.privacy_officer_phone',
      profileMapping: 'clinic.privacy_officer_phone',
      bindingMode: FormBindingMode.readOnly,
      isReadOnly: true,
      badge: 'HIPAA',
    ),
    FormWidgetBlueprint(
      id: 'clinic_privacy_officer_email',
      category: FormWidgetLibraryCategory.clinicData,
      title: 'Clinic Privacy Officer Email',
      subtitle: 'HIPAA Privacy Officer email (clinic.privacy_officer_email)',
      icon: Icons.mark_email_read_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'clinic.privacy_officer_email',
      profileMapping: 'clinic.privacy_officer_email',
      bindingMode: FormBindingMode.readOnly,
      isReadOnly: true,
      badge: 'HIPAA',
    ),

    // =========================================================================
    // 4. APPOINTMENT DATA WIDGETS (appointment.*)
    // =========================================================================
    FormWidgetBlueprint(
      id: 'appt_key',
      category: FormWidgetLibraryCategory.appointmentPayment,
      title: 'Appointment Key / ID',
      subtitle: 'Auto-populated from appointment.appointment_key',
      icon: Icons.confirmation_number_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'appointment.appointment_key',
      profileMapping: 'appointment.appointment_key',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'appointment.*',
    ),
    FormWidgetBlueprint(
      id: 'appt_approved_scope_version',
      category: FormWidgetLibraryCategory.appointmentPayment,
      title: 'Approved Scope Version',
      subtitle: 'Auto-populated from appointment.approved_scope_version',
      icon: Icons.fact_check_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'appointment.approved_scope_version',
      profileMapping: 'appointment.approved_scope_version',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'appointment.*',
    ),
    FormWidgetBlueprint(
      id: 'appt_package_version',
      category: FormWidgetLibraryCategory.appointmentPayment,
      title: 'Appointment Package Version',
      subtitle: 'Auto-populated from appointment.package_version',
      icon: Icons.inventory_2_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'appointment.package_version',
      profileMapping: 'appointment.package_version',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'appointment.*',
    ),

    // =========================================================================
    // 5. TABLES & BREAKDOWNS WIDGETS
    // =========================================================================
    FormWidgetBlueprint(
      id: 'fin_structured_data_table',
      category: FormWidgetLibraryCategory.tables,
      title: 'Structured Data Table (Invoice / Manifest)',
      subtitle:
          'Multi-column table supporting dynamic rows, summary totals & {{tokens}}',
      icon: Icons.table_chart_outlined,
      fieldType: FormDynamicFieldType.dynamicDataTable,
      defaultFieldKey: 'appointment.summary_table',
      isReadOnly: true,
      tableConfig: DataTableConfig(
        columns: <DataTableColumnSpec>[
          DataTableColumnSpec(key: 'col_1', header: 'Item', flex: 4),
          DataTableColumnSpec(key: 'col_2', header: 'Details', flex: 4),
          DataTableColumnSpec(
            key: 'col_3',
            header: 'Amount',
            flex: 2,
            align: 'right',
          ),
        ],
        rows: <DataTableRowSpec>[
          DataTableRowSpec(
            id: 'row_1',
            cells: <String>['Completed treatment', 'Product / quantity', '\$0.00'],
          ),
        ],
      ),
      badge: 'Table',
    ),
    FormWidgetBlueprint(
      id: 'fin_payment_auth_charge',
      category: FormWidgetLibraryCategory.tables,
      title: 'Payment Authorization Breakdown (Direct Charge)',
      subtitle:
          'Itemized charge table, deposit/credit, payment method & timing (payment.*)',
      icon: Icons.receipt_long_rounded,
      fieldType: FormDynamicFieldType.paymentAuthorizationSummary,
      defaultFieldKey: 'payment.authorization_breakdown',
      isReadOnly: true,
      paymentAuthConfig: PaymentAuthorizationConfig(
        mode: PaymentAuthorizationMode.charge,
        currency: 'USD',
        lineItems: <PaymentAuthorizationLineItem>[
          PaymentAuthorizationLineItem(
            id: 'item_1',
            label: 'Botox Cosmetic, frown lines',
            calculation: '20 units x \$14.00',
            amount: '{{payment.confirmed_charge_amount}}',
          ),
        ],
      ),
      badge: 'Direct Charge',
    ),
    FormWidgetBlueprint(
      id: 'fin_payment_auth_hold',
      category: FormWidgetLibraryCategory.tables,
      title: 'Payment Authorization Breakdown (Hold Mode)',
      subtitle:
          'Itemized hold table with maximum cap, actual-charge calculation & release terms',
      icon: Icons.lock_clock_outlined,
      fieldType: FormDynamicFieldType.paymentAuthorizationSummary,
      defaultFieldKey: 'payment.authorization_hold_breakdown',
      isReadOnly: true,
      paymentAuthConfig: PaymentAuthorizationConfig(
        mode: PaymentAuthorizationMode.hold,
        currency: 'USD',
        lineItems: <PaymentAuthorizationLineItem>[
          PaymentAuthorizationLineItem(
            id: 'item_1',
            label: 'Estimated treatment scope',
            calculation: 'Estimated units / scope',
            amount: '{{payment.confirmed_charge_amount}}',
          ),
        ],
      ),
      badge: 'Auth Hold',
    ),

    // =========================================================================
    // 6. CONSENT, LEGAL & DOCUMENT AUDIT WIDGETS (document.*)
    // =========================================================================
    FormWidgetBlueprint(
      id: 'consent_legal_clause',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Legal / Disclosure Clause',
      subtitle:
          'Read-only legal or HIPAA disclosure paragraph with {{token}} support',
      icon: Icons.gavel_rounded,
      fieldType: FormDynamicFieldType.legalClause,
      defaultFieldKey: 'form.legal_clause',
      isRequired: false,
      isReadOnly: true,
      defaultHelpText: 'I agree to the terms described above for {{clinic.name}}.',
      badge: '{{Token}}',
    ),
    FormWidgetBlueprint(
      id: 'consent_esign_sample_pdf_check',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'E-SIGN Sample PDF Access Check',
      subtitle:
          'Open sample PDF & confirm readability before signing (15 U.S.C. 7001(c))',
      icon: Icons.picture_as_pdf_outlined,
      fieldType: FormDynamicFieldType.documentAccessCheck,
      defaultFieldKey: 'form.sample_pdf_access_check',
      isRequired: true,
      accessCheckConfig: DocumentAccessCheckConfig(),
      badge: 'E-SIGN',
    ),
    FormWidgetBlueprint(
      id: 'consent_policy_disclosure',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Versioned Policy Disclosure Block',
      subtitle:
          'Clinic cancellation/refund policy bound to clinic.cancellation_refund_policy',
      icon: Icons.policy_rounded,
      fieldType: FormDynamicFieldType.policyDisclosureBlock,
      defaultFieldKey: 'clinic.cancellation_refund_policy_disclosure',
      profileMapping: 'clinic.cancellation_refund_policy',
      bindingMode: FormBindingMode.contextBased,
      isReadOnly: true,
      policyConfig: PolicyDisclosureConfig(
        policySourceKey: 'clinic.cancellation_refund_policy',
        policyVersionSourceKey: 'clinic.policy_version',
        emptyPolicyNotice:
            '[Insert the clinic’s approved, applicable policy text and version. No cancellation fee, forfeiture, or refund restriction is supplied by this example.]',
        showVersionBadge: true,
        warnWhenEmpty: true,
        requireAcknowledgment: false,
      ),
      badge: 'Clinic Policy',
    ),
    FormWidgetBlueprint(
      id: 'consent_attestation_checkboxes',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Attestation & Consent Checkboxes',
      subtitle:
          'Mandatory unprechecked acknowledgments with timestamped evidence',
      icon: Icons.checklist_rtl_rounded,
      fieldType: FormDynamicFieldType.attestationCheckboxes,
      defaultFieldKey: 'form.financial_attestations',
      isRequired: true,
      defaultOptions: <String>[
        'I reviewed the itemized price, payment timing, and applicable cancellation/refund terms.',
        'I authorize the Clinic to charge the payment method shown for the confirmed amount above.',
      ],
      attestationConfig: AttestationCheckboxesConfig(
        neverPrecheck: true,
        requireAll: true,
        captureTimestampEvidence: true,
        evidenceTag: 'financial_authorization',
      ),
      badge: 'Never Precheck',
    ),
    FormWidgetBlueprint(
      id: 'consent_optional_opt_in_checkboxes',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Optional Promotional / Opt-In Checkboxes',
      subtitle:
          'Unprechecked optional channel permissions with timestamped evidence',
      icon: Icons.mark_chat_read_outlined,
      fieldType: FormDynamicFieldType.attestationCheckboxes,
      defaultFieldKey: 'form.clinic_promotional_permissions',
      isRequired: false,
      defaultHelpText:
          'I authorize {{clinic.name}} to send offers using the channels I select below.',
      defaultOptions: <String>[
        'Email me clinic offers through SkinSync AI.',
        'Text me recurring automated clinic offers through SkinSync AI.',
      ],
      attestationConfig: AttestationCheckboxesConfig(
        neverPrecheck: true,
        requireAll: false,
        captureTimestampEvidence: true,
        evidenceTag: 'clinic_promotional_opt_in',
      ),
      badge: 'Optional Opt-In',
    ),
    FormWidgetBlueprint(
      id: 'consent_patient_signature',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Patient / Representative Signature',
      subtitle:
          'Electronic signature pad for patient or authorized representative',
      icon: Icons.draw_rounded,
      fieldType: FormDynamicFieldType.signature,
      defaultFieldKey: 'form.patient_signature',
      signerRole: FormSignerRole.patient,
      isRequired: true,
      rolePermissions: FieldRolePermissions.patientSignature,
      badge: 'E-Sign • Patient',
    ),
    FormWidgetBlueprint(
      id: 'consent_provider_signature',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Provider / Practitioner Signature',
      subtitle:
          'Electronic co-signature pad for treating provider or medical director',
      icon: Icons.medical_information_outlined,
      fieldType: FormDynamicFieldType.signature,
      defaultFieldKey: 'form.provider_signature',
      signerRole: FormSignerRole.provider,
      isRequired: true,
      rolePermissions: FieldRolePermissions.providerSignature,
      badge: 'E-Sign • Provider',
    ),
    FormWidgetBlueprint(
      id: 'consent_clinic_signature',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Clinic Staff / Witness Signature',
      subtitle:
          'Electronic witness signature pad for clinic staff or coordinator',
      icon: Icons.verified_user_outlined,
      fieldType: FormDynamicFieldType.signature,
      defaultFieldKey: 'form.clinic_witness_signature',
      signerRole: FormSignerRole.clinicWitness,
      isRequired: true,
      rolePermissions: FieldRolePermissions.clinicWitnessSignature,
      badge: 'E-Sign • Clinic',
    ),
    FormWidgetBlueprint(
      id: 'consent_skinsync_admin_signature',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'SkinSync Admin / Representative Signature',
      subtitle:
          'Auto-filled fixed signature: Yasser Almanaseer (HIPAA Compliance Officer)',
      icon: Icons.admin_panel_settings_outlined,
      fieldType: FormDynamicFieldType.signature,
      defaultFieldKey: 'form.skinsync_admin_signature',
      defaultHelpText:
          'Pre-signed electronically by Yasser Almanaseer, HIPAA Compliance Officer, on behalf of SkinSync AI, Inc.',
      signerRole: FormSignerRole.skinsyncAdmin,
      isRequired: true,
      rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
      badge: 'Auto-Signed • SkinSync',
    ),
    FormWidgetBlueprint(
      id: 'consent_skinsync_legal_email',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'SkinSync Legal Email',
      subtitle: 'Pre-filled fixed legal email (legal@skinsyncai.com)',
      icon: Icons.mark_email_read_outlined,
      fieldType: FormDynamicFieldType.email,
      defaultFieldKey: 'form.skinsync_signer_email',
      profileMapping: 'form.skinsync_signer_email',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
      badge: 'Auto-Filled • Legal',
    ),
    FormWidgetBlueprint(
      id: 'document_effective_date',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Notice / Document Effective Date',
      subtitle: 'Auto-populated effective date (document.effective_date)',
      icon: Icons.calendar_today_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'document.effective_date',
      profileMapping: 'document.effective_date',
      bindingMode: FormBindingMode.readOnly,
      isRequired: true,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'document.*',
    ),
    FormWidgetBlueprint(
      id: 'consent_signature_date',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Date & Time Signed / Recorded',
      subtitle: 'Auto-stamped date & time (document.signed_date)',
      icon: Icons.event_available_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'document.signed_date',
      profileMapping: 'document.signed_date',
      bindingMode: FormBindingMode.readOnly,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'Auto-Stamp',
    ),
    FormWidgetBlueprint(
      id: 'consent_signed_package_version',
      category: FormWidgetLibraryCategory.consentLegal,
      title: 'Signed Package Version',
      subtitle:
          'Auto-stamped signed package version (document.signed_package_version)',
      icon: Icons.verified_outlined,
      fieldType: FormDynamicFieldType.patientProfile,
      defaultFieldKey: 'document.signed_package_version',
      profileMapping: 'document.signed_package_version',
      bindingMode: FormBindingMode.readOnly,
      isReadOnly: true,
      columnSpan: 2,
      badge: 'Package Ver',
    ),

    // =========================================================================
    // 7. SECTION LAYOUT
    // =========================================================================
    FormWidgetBlueprint(
      id: 'layout_standard_section',
      category: FormWidgetLibraryCategory.layoutSections,
      title: 'Section Container',
      subtitle: 'Add a new structured section container to the form',
      icon: Icons.view_agenda_outlined,
      fieldType: FormDynamicFieldType.sectionHeading,
      sectionAction: SectionWidgetAction.standardSection,
      badge: 'Section',
    ),
  ];

  static Map<FormWidgetLibraryCategory, List<FormWidgetBlueprint>>
  groupedByCategory({String searchQuery = ''}) {
    final q = searchQuery.trim().toLowerCase();
    final map = <FormWidgetLibraryCategory, List<FormWidgetBlueprint>>{};
    for (final cat in FormWidgetLibraryCategory.values) {
      final categoryMatches =
          q.isNotEmpty &&
          (cat.title.toLowerCase().contains(q) ||
              cat.subtitle.toLowerCase().contains(q));
      final items = allWidgets.where((w) {
        if (w.category != cat) {
          return false;
        }
        if (q.isEmpty || categoryMatches) {
          return true;
        }
        return w.title.toLowerCase().contains(q) ||
            w.subtitle.toLowerCase().contains(q) ||
            (w.defaultFieldKey?.toLowerCase().contains(q) ?? false) ||
            (w.profileMapping?.toLowerCase().contains(q) ?? false) ||
            (w.badge?.toLowerCase().contains(q) ?? false);
      }).toList();
      if (items.isNotEmpty) {
        map[cat] = items;
      }
    }
    return map;
  }
}
