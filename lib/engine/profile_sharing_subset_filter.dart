import '../models/form_context.dart';
import '../models/form_schema.dart';

/// Canonical 7-scope sharing permission set matching
/// `SkinSync_Patient_Profile_Sharing_Permission.pdf` (`PATIENT PRIVACY / v1.1`)
/// and `SkinSync_New_Patient_Intake.md` (`SS-NPI-V12`).
///
/// Used by [ProfileSharingSubsetFilter], `SkinSyncFormRenderer`, and
/// `MedSpaPdfGenerator` so a clinic only ever views or exports the exact
/// sections authorized by the patient's sharing permission.
class ProfileSharingScopeSet {
  const ProfileSharingScopeSet({
    this.shareWithClinic = true,
    this.intakeContactDetails = false,
    this.intakeMedicalConditions = false,
    this.intakeMedicationsAllergies = false,
    this.intakePreviousTreatments = false,
    this.identificationDocuments = false,
    this.healthInsuranceInformation = false,
    this.treatmentPhotosAndDocs = false,
    this.permissionReference,
    this.permissionVersion = 'v1.1',
    this.status,
    this.allowFutureUpdates = true,
    this.profileVersionLabel,
  });

  /// All 7 scopes authorized.
  static const ProfileSharingScopeSet all = ProfileSharingScopeSet(
    shareWithClinic: true,
    intakeContactDetails: true,
    intakeMedicalConditions: true,
    intakeMedicationsAllergies: true,
    intakePreviousTreatments: true,
    identificationDocuments: true,
    healthInsuranceInformation: true,
    treatmentPhotosAndDocs: true,
  );

  /// No scopes authorized (sharing opted out or withheld).
  static const ProfileSharingScopeSet none = ProfileSharingScopeSet(
    shareWithClinic: false,
  );

  final bool shareWithClinic;
  final bool intakeContactDetails;
  final bool intakeMedicalConditions;
  final bool intakeMedicationsAllergies;
  final bool intakePreviousTreatments;
  final bool identificationDocuments;
  final bool healthInsuranceInformation;
  final bool treatmentPhotosAndDocs;
  final String? permissionReference;
  final String permissionVersion;
  final String? status;
  final bool allowFutureUpdates;
  final String? profileVersionLabel;

  bool get isCancelled => status?.trim().toLowerCase() == 'cancelled';

  /// True when sharing is enabled and has not been cancelled while pending.
  bool get isAuthorized => shareWithClinic && !isCancelled;

  /// True when at least one section rendered inside `SS-NPI-V12` is authorized.
  bool get hasAnyIntakeFormScope =>
      isAuthorized &&
      (intakeContactDetails ||
          intakeMedicalConditions ||
          intakeMedicationsAllergies ||
          intakePreviousTreatments ||
          identificationDocuments ||
          healthInsuranceInformation);

  /// True when all 3 clinical history scopes are authorized.
  bool get hasAllClinicalIntakeScopes =>
      isAuthorized &&
      intakeMedicalConditions &&
      intakeMedicationsAllergies &&
      intakePreviousTreatments;

  /// True when every section of `SS-NPI-V12` is authorized.
  bool get isFullIntakeAuthorized =>
      isAuthorized &&
      intakeContactDetails &&
      intakeMedicalConditions &&
      intakeMedicationsAllergies &&
      intakePreviousTreatments &&
      identificationDocuments &&
      healthInsuranceInformation;

  /// True when sharing is active, at least one intake scope is shared, and
  /// at least one intake scope was withheld by the patient.
  bool get isPartialIntakeShare =>
      hasAnyIntakeFormScope && !isFullIntakeAuthorized;

  /// Canonical `SS-NPI-V12` section IDs permitted by this scope set.
  List<String> get allowedIntakeSectionIds {
    if (!hasAnyIntakeFormScope) return const <String>[];
    return <String>[
      'sec_contact_info', // Baseline name + DOB + stamped clinic always shown when any intake section is shared
      if (intakeContactDetails) 'sec_emergency_contact',
      if (identificationDocuments || healthInsuranceInformation)
        'sec_identity_payment',
      if (intakeMedicalConditions) 'sec_medical_conditions',
      if (intakePreviousTreatments) 'sec_surgeries_treatments',
      if (intakeMedicalConditions || intakePreviousTreatments)
        'sec_reactions_other_history',
      if (intakeMedicationsAllergies) 'sec_medications',
      if (intakeMedicationsAllergies) 'sec_allergies',
      'sec_additional_and_signoff',
    ];
  }

  /// Human-readable labels of intake-relevant scopes withheld by the patient.
  ///
  /// Clinicians must treat withheld sections as "Not shared by patient" —
  /// NEVER as "None".
  List<String> get withheldIntakeScopeLabels {
    if (!isAuthorized) {
      return const <String>[
        'Contact details & emergency contact',
        'Identification documents (Photo ID)',
        'Health insurance & payment preference',
        'Medical conditions & family/other history',
        'Surgeries, previous treatments & reactions',
        'Medicines, vitamins, supplements & allergies',
      ];
    }
    return <String>[
      if (!intakeContactDetails) 'Contact details & emergency contact',
      if (!identificationDocuments) 'Identification documents (Photo ID)',
      if (!healthInsuranceInformation) 'Health insurance & payment preference',
      if (!intakeMedicalConditions) 'Medical conditions & family/other history',
      if (!intakePreviousTreatments)
        'Surgeries, previous treatments & reactions',
      if (!intakeMedicationsAllergies)
        'Medicines, vitamins, supplements & allergies',
    ];
  }

  static bool _parseBool(Map<String, dynamic> map, String key) {
    final v = map[key];
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final low = v.trim().toLowerCase();
      return low == 'true' || low == '1';
    }
    return false;
  }

  /// Parses either a full `profile_sharing_permission` JSON payload (containing
  /// a nested `scopes` map) or a flat map of scope keys.
  factory ProfileSharingScopeSet.fromScopesJson(Map<String, dynamic> json) {
    final scopes = json['scopes'] is Map
        ? Map<String, dynamic>.from(json['scopes'] as Map)
        : json;
    final shareRaw = json['share_with_clinic'];
    final shareEnabled = shareRaw == null
        ? true
        : (shareRaw == true ||
              shareRaw == 1 ||
              shareRaw.toString().trim().toLowerCase() == 'true');
    final futureUpdatesRaw =
        json['allow_future_updates'] ?? scopes['allow_future_updates'];
    final allowFutureUpdates = futureUpdatesRaw == null
        ? true
        : (futureUpdatesRaw == true ||
              futureUpdatesRaw == 1 ||
              futureUpdatesRaw.toString().trim().toLowerCase() == 'true');

    return ProfileSharingScopeSet(
      shareWithClinic: shareEnabled,
      intakeContactDetails: _parseBool(scopes, 'intake_contact_details'),
      intakeMedicalConditions: _parseBool(scopes, 'intake_medical_conditions'),
      intakeMedicationsAllergies: _parseBool(
        scopes,
        'intake_medications_allergies',
      ),
      intakePreviousTreatments: _parseBool(
        scopes,
        'intake_previous_treatments',
      ),
      identificationDocuments: _parseBool(scopes, 'identification_documents'),
      healthInsuranceInformation: _parseBool(
        scopes,
        'health_insurance_information',
      ),
      treatmentPhotosAndDocs: _parseBool(scopes, 'treatment_photos_and_docs'),
      permissionReference: json['permission_reference']?.toString().trim(),
      permissionVersion:
          json['permission_text_version']?.toString().trim().isNotEmpty == true
          ? json['permission_text_version'].toString().trim()
          : 'v1.1',
      status: json['status']?.toString().trim(),
      allowFutureUpdates: allowFutureUpdates,
      profileVersionLabel:
          json['profile_version_and_date']?.toString().trim().isNotEmpty == true
          ? json['profile_version_and_date'].toString().trim()
          : null,
    );
  }

  Map<String, dynamic> toScopesJson() => <String, dynamic>{
    'intake_contact_details': intakeContactDetails,
    'intake_medical_conditions': intakeMedicalConditions,
    'intake_medications_allergies': intakeMedicationsAllergies,
    'intake_previous_treatments': intakePreviousTreatments,
    'identification_documents': identificationDocuments,
    'health_insurance_information': healthInsuranceInformation,
    'treatment_photos_and_docs': treatmentPhotosAndDocs,
  };

  ProfileSharingScopeSet copyWith({
    bool? shareWithClinic,
    bool? intakeContactDetails,
    bool? intakeMedicalConditions,
    bool? intakeMedicationsAllergies,
    bool? intakePreviousTreatments,
    bool? identificationDocuments,
    bool? healthInsuranceInformation,
    bool? treatmentPhotosAndDocs,
    String? permissionReference,
    String? permissionVersion,
    String? status,
    bool? allowFutureUpdates,
    String? profileVersionLabel,
  }) {
    return ProfileSharingScopeSet(
      shareWithClinic: shareWithClinic ?? this.shareWithClinic,
      intakeContactDetails: intakeContactDetails ?? this.intakeContactDetails,
      intakeMedicalConditions:
          intakeMedicalConditions ?? this.intakeMedicalConditions,
      intakeMedicationsAllergies:
          intakeMedicationsAllergies ?? this.intakeMedicationsAllergies,
      intakePreviousTreatments:
          intakePreviousTreatments ?? this.intakePreviousTreatments,
      identificationDocuments:
          identificationDocuments ?? this.identificationDocuments,
      healthInsuranceInformation:
          healthInsuranceInformation ?? this.healthInsuranceInformation,
      treatmentPhotosAndDocs:
          treatmentPhotosAndDocs ?? this.treatmentPhotosAndDocs,
      permissionReference: permissionReference ?? this.permissionReference,
      permissionVersion: permissionVersion ?? this.permissionVersion,
      status: status ?? this.status,
      allowFutureUpdates: allowFutureUpdates ?? this.allowFutureUpdates,
      profileVersionLabel: profileVersionLabel ?? this.profileVersionLabel,
    );
  }
}

/// Output of [ProfileSharingSubsetFilter.apply] containing a filtered schema,
/// zero-leak redacted responses, zero-leak redacted context, and audit labels
/// for UI banners and exported A4 PDFs.
class FilteredIntakeShareBundle {
  const FilteredIntakeShareBundle({
    required this.filteredDefinition,
    required this.redactedResponses,
    required this.redactedContext,
    required this.scopes,
    required this.sharedSectionTitles,
    required this.withheldSectionLabels,
    required this.isApplied,
    required this.isWithheldCompletely,
  });

  final FormDefinitionModel filteredDefinition;
  final Map<String, dynamic> redactedResponses;
  final FormContextHolder redactedContext;
  final ProfileSharingScopeSet scopes;
  final List<String> sharedSectionTitles;
  final List<String> withheldSectionLabels;
  final bool isApplied;
  final bool isWithheldCompletely;

  /// True when a partial subset banner should be rendered in UI & PDF.
  bool get shouldShowSubsetBanner =>
      isApplied && (isWithheldCompletely || withheldSectionLabels.isNotEmpty);
}

/// Deterministic, zero-networking filter that enforces Patient Profile Sharing
/// Permission (`v1.1`) scopes on `SkinSync_New_Patient_Intake.md` (`SS-NPI-V12`)
/// across both live Flutter rendering (`SkinSyncFormRenderer`) and A4 PDF export
/// (`MedSpaPdfGenerator`).
///
/// Guarantees:
/// 1. Unchecked intake sections and fields are removed from the rendered schema.
/// 2. Response values and [FormContextHolder] keys belonging to withheld scopes
///    are stripped so zero unauthorized PHI leaks into UI state or PDF bytes.
/// 3. The clinic's verified name can be stamped onto the shared copy without
///    mutating the patient's master unshared intake profile.
/// 4. Withheld sections are surfaced explicitly as "Not shared by patient" —
///    never inferred as "None".
class ProfileSharingSubsetFilter {
  const ProfileSharingSubsetFilter._();

  // Baseline identification fields retained in `sec_contact_info` per v1.1 copy:
  // "send the selected information below, with my name, date of birth and
  // request reference, to this clinic once".
  static const Set<String> _baselineContactFieldIds = <String>{
    'field_intake_intro',
    'field_clinic_name_shared',
    'field_legal_first_name',
    'field_middle_name',
    'field_legal_last_name',
    'field_dob',
  };

  static const Set<String> _baselinePatientContextKeys = <String>{
    'first_name',
    'middle_name',
    'middleName',
    'middle_initial',
    'last_name',
    'full_name',
    'date_of_birth',
    'dob',
    'dateOfBirth',
  };

  static const Set<String> _contactPatientContextKeys = <String>{
    'preferred_name',
    'preferredName',
    'phone',
    'phone_number',
    'phoneNumber',
    'email',
    'address',
    'street_address',
    'city',
    'state',
    'zip',
    'preferred_language',
    'preferredLanguage',
    'appointment_reminders',
    'appointmentReminders',
    'emergency_contact_name',
    'emergency_name',
    'emergencyContactName',
    'emergency_contact_relationship',
    'emergency_relationship',
    'emergencyContactRelationship',
    'emergency_contact_phone',
    'emergency_phone',
    'emergencyContactPhone',
  };

  static const Set<String> _idPatientContextKeys = <String>{
    'photo_id_status',
    'id_document_status',
    'photoIdStatus',
  };

  static const Set<String> _insurancePatientContextKeys = <String>{
    'insurance_card_status',
    'insuranceCardStatus',
    'payment_preference',
    'paymentPreference',
    'payment_mode',
    'insurance_insurer',
    'insurance_payer',
    'insuranceInsurer',
    'insurer',
    'insurance_member_id',
    'insuranceMemberId',
    'member_id',
    'insurance_group_number',
    'insurance_group',
    'insuranceGroupNumber',
    'group_number',
    'insurance_policyholder_name',
    'policyholder_name',
    'insurancePolicyholderName',
    'insurance_policyholder_dob',
    'policyholder_dob',
    'insurancePolicyholderDob',
    'insurance_policyholder_relationship',
    'policyholder_relationship',
    'insurancePolicyholderRelationship',
  };

  static const Set<String> _identityPhotoFieldIds = <String>{
    'field_photo_id_status',
  };

  static const Set<String> _identityInsuranceFieldIds = <String>{
    'field_insurance_card_status',
    'field_payment_preference',
    'field_insurance_insurer',
    'field_insurance_member_id',
    'field_insurance_group_number',
    'field_insurance_policyholder_name',
    'field_insurance_policyholder_dob',
    'field_insurance_policyholder_relationship',
  };

  static const Set<String> _reactionPreviousTreatmentFieldIds = <String>{
    'field_prior_treatment_reaction',
    'field_prior_treatment_reaction_details',
  };

  static const Set<String> _reactionMedicalConditionsFieldIds = <String>{
    'field_family_other_history',
  };

  /// Detects whether [formDefinition] is the SkinSync New Patient Intake form
  /// (`SS-NPI-V12` or compatible intake template).
  static bool isIntakeFormDefinition(FormDefinitionModel formDefinition) {
    final sku = (formDefinition.globalSku ?? '').trim().toUpperCase();
    if (sku == 'SS-NPI-V12' || sku.startsWith('SS-NPI-')) {
      return true;
    }
    final sectionIds = formDefinition.sections.map((s) => s.id).toSet();
    return sectionIds.contains('sec_contact_info') &&
        (sectionIds.contains('sec_medical_conditions') ||
            sectionIds.contains('sec_medications') ||
            sectionIds.contains('sec_allergies') ||
            sectionIds.contains('sec_identity_payment'));
  }

  /// Applies [scopes] to [formDefinition], [responses], and [formContext].
  ///
  /// When [formDefinition] is not an intake form (and [forceApply] is false),
  /// returns the original inputs untouched with `isApplied = false`.
  static FilteredIntakeShareBundle apply({
    required FormDefinitionModel formDefinition,
    required ProfileSharingScopeSet scopes,
    Map<String, dynamic> responses = const <String, dynamic>{},
    FormContextHolder formContext = const FormContextHolder(),
    String? stampedClinicName,
    bool forceApply = false,
  }) {
    if (!forceApply && !isIntakeFormDefinition(formDefinition)) {
      return FilteredIntakeShareBundle(
        filteredDefinition: formDefinition,
        redactedResponses: Map<String, dynamic>.from(responses),
        redactedContext: formContext,
        scopes: scopes,
        sharedSectionTitles: formDefinition.sections
            .map((s) => s.title)
            .toList(),
        withheldSectionLabels: const <String>[],
        isApplied: false,
        isWithheldCompletely: false,
      );
    }

    final redactedContext = _redactContext(
      formContext,
      scopes,
      stampedClinicName: stampedClinicName,
    );
    final withheldLabels = scopes.withheldIntakeScopeLabels;

    if (!scopes.hasAnyIntakeFormScope) {
      return FilteredIntakeShareBundle(
        filteredDefinition: formDefinition.copyWith(
          sections: const <FormSectionModel>[],
        ),
        redactedResponses: const <String, dynamic>{},
        redactedContext: redactedContext,
        scopes: scopes,
        sharedSectionTitles: const <String>[],
        withheldSectionLabels: withheldLabels,
        isApplied: true,
        isWithheldCompletely: true,
      );
    }

    final filteredSections = <FormSectionModel>[];
    for (final section in formDefinition.sections) {
      final filtered = _filterSection(section, scopes);
      if (filtered != null && filtered.fields.isNotEmpty) {
        filteredSections.add(filtered);
      }
    }

    final filteredDef = formDefinition.copyWith(sections: filteredSections);
    final allowedKeys = _collectAllowedResponseKeys(filteredSections);
    final redactedResponses = <String, dynamic>{};
    for (final entry in responses.entries) {
      if (allowedKeys.contains(entry.key)) {
        redactedResponses[entry.key] = entry.value;
      }
    }

    return FilteredIntakeShareBundle(
      filteredDefinition: filteredDef,
      redactedResponses: redactedResponses,
      redactedContext: redactedContext,
      scopes: scopes,
      sharedSectionTitles: filteredSections.map((s) => s.title).toList(),
      withheldSectionLabels: withheldLabels,
      isApplied: true,
      isWithheldCompletely: false,
    );
  }

  static FormSectionModel? _filterSection(
    FormSectionModel section,
    ProfileSharingScopeSet scopes,
  ) {
    switch (section.id) {
      case 'sec_contact_info':
        if (scopes.intakeContactDetails) {
          return section;
        }
        // Keep only baseline legal name, DOB, and stamped clinic name.
        final baselineFields = section.fields.where((f) {
          final key = f.effectiveFieldKey;
          final mapping = f.profileMapping ?? f.dataBinding?.entityKey ?? '';
          return _baselineContactFieldIds.contains(f.id) ||
              mapping == 'clinic.name' ||
              mapping == 'patient.first_name' ||
              mapping == 'patient.middle_name' ||
              mapping == 'patient.last_name' ||
              mapping == 'patient.date_of_birth' ||
              key == 'clinic.name' ||
              key == 'patient.first_name' ||
              key == 'patient.middle_name' ||
              key == 'patient.last_name' ||
              key == 'patient.date_of_birth';
        }).toList();
        return section.copyWith(
          title: 'Patient Identification (Baseline)',
          description:
              'Contact details and communication preferences were not shared by the patient.',
          fields: baselineFields,
        );

      case 'sec_emergency_contact':
        return scopes.intakeContactDetails ? section : null;

      case 'sec_identity_payment':
        if (!scopes.identificationDocuments &&
            !scopes.healthInsuranceInformation) {
          return null;
        }
        final keptFields = section.fields.where((f) {
          final mapping = f.profileMapping ?? f.dataBinding?.entityKey ?? '';
          if (_identityPhotoFieldIds.contains(f.id) ||
              mapping == 'patient.photo_id_status') {
            return scopes.identificationDocuments;
          }
          if (_identityInsuranceFieldIds.contains(f.id) ||
              mapping == 'patient.insurance_card_status' ||
              mapping == 'patient.payment_preference' ||
              mapping.startsWith('patient.insurance_')) {
            return scopes.healthInsuranceInformation;
          }
          // Shared guidance / privacy callouts kept whenever either scope is on
          return true;
        }).toList();
        return section.copyWith(fields: keptFields);

      case 'sec_medical_conditions':
        return scopes.intakeMedicalConditions ? section : null;

      case 'sec_surgeries_treatments':
        return scopes.intakePreviousTreatments ? section : null;

      case 'sec_reactions_other_history':
        if (!scopes.intakeMedicalConditions &&
            !scopes.intakePreviousTreatments) {
          return null;
        }
        final keptFields = section.fields.where((f) {
          if (_reactionPreviousTreatmentFieldIds.contains(f.id) ||
              f.effectiveFieldKey == 'prior_treatment_reaction' ||
              f.effectiveFieldKey == 'prior_treatment_reaction_details') {
            return scopes.intakePreviousTreatments;
          }
          if (_reactionMedicalConditionsFieldIds.contains(f.id) ||
              f.effectiveFieldKey == 'family_and_other_health_history') {
            return scopes.intakeMedicalConditions;
          }
          return true;
        }).toList();
        return section.copyWith(fields: keptFields);

      case 'sec_medications':
        return scopes.intakeMedicationsAllergies ? section : null;

      case 'sec_allergies':
        return scopes.intakeMedicationsAllergies ? section : null;

      case 'sec_additional_and_signoff':
        // Free-text "Additional Entries" is withheld during partial clinical
        // shares so it cannot accidentally leak unshared clinical notes.
        final keptFields = section.fields.where((f) {
          if (f.id == 'field_additional_entries' ||
              f.effectiveFieldKey == 'additional_intake_entries') {
            return scopes.hasAllClinicalIntakeScopes;
          }
          return true;
        }).toList();
        return section.copyWith(fields: keptFields);

      default:
        // Preserve any non-intake or future admin-added sections.
        return section;
    }
  }

  static Set<String> _collectAllowedResponseKeys(
    List<FormSectionModel> sections,
  ) {
    final keys = <String>{};
    for (final section in sections) {
      for (final field in section.fields) {
        if (field.id.isNotEmpty) keys.add(field.id);
        final eff = field.effectiveFieldKey;
        if (eff.isNotEmpty) keys.add(eff);
        final pm = field.profileMapping;
        if (pm != null && pm.isNotEmpty) keys.add(pm);
        final ek = field.dataBinding?.entityKey;
        if (ek != null && ek.isNotEmpty) keys.add(ek);
      }
    }
    return keys;
  }

  static FormContextHolder _redactContext(
    FormContextHolder source,
    ProfileSharingScopeSet scopes, {
    String? stampedClinicName,
  }) {
    final clinicCopy = Map<String, dynamic>.from(source.clinicData);
    final trimmedStamp = stampedClinicName?.trim() ?? '';
    if (trimmedStamp.isNotEmpty) {
      clinicCopy['name'] = trimmedStamp;
    }

    if (!scopes.isAuthorized) {
      return FormContextHolder(
        patientData: const <String, dynamic>{},
        clinicData: clinicCopy,
        providerData: Map<String, dynamic>.from(source.providerData),
        appointmentData: Map<String, dynamic>.from(source.appointmentData),
        treatmentData: Map<String, dynamic>.from(source.treatmentData),
        clinicalData: const <String, dynamic>{},
        paymentData: Map<String, dynamic>.from(source.paymentData),
        customData: _filterCustomData(source.customData, const <String>{}),
      );
    }

    final allowedPatientKeys = <String>{
      ..._baselinePatientContextKeys,
      if (scopes.intakeContactDetails) ..._contactPatientContextKeys,
      if (scopes.identificationDocuments) ..._idPatientContextKeys,
      if (scopes.healthInsuranceInformation) ..._insurancePatientContextKeys,
    };

    final redactedPatient = <String, dynamic>{};
    for (final entry in source.patientData.entries) {
      final normalized = entry.key.startsWith('patient.')
          ? entry.key.substring('patient.'.length)
          : entry.key;
      if (allowedPatientKeys.contains(normalized)) {
        redactedPatient[entry.key] = entry.value;
      }
    }

    final redactedClinical = <String, dynamic>{};
    for (final entry in source.clinicalData.entries) {
      final k = entry.key.toLowerCase();
      final isConditionKey =
          k.contains('condition') || k.contains('family_history');
      final isSurgeryKey =
          k.contains('surger') ||
          k.contains('previous_treatment') ||
          k.contains('prior_treatment');
      final isMedOrAllergyKey =
          k.contains('medication') ||
          k.contains('medicine') ||
          k.contains('allerg');

      if (isConditionKey && scopes.intakeMedicalConditions) {
        redactedClinical[entry.key] = entry.value;
      } else if (isSurgeryKey && scopes.intakePreviousTreatments) {
        redactedClinical[entry.key] = entry.value;
      } else if (isMedOrAllergyKey && scopes.intakeMedicationsAllergies) {
        redactedClinical[entry.key] = entry.value;
      }
    }

    return FormContextHolder(
      patientData: redactedPatient,
      clinicData: clinicCopy,
      providerData: Map<String, dynamic>.from(source.providerData),
      appointmentData: Map<String, dynamic>.from(source.appointmentData),
      treatmentData: Map<String, dynamic>.from(source.treatmentData),
      clinicalData: redactedClinical,
      paymentData: Map<String, dynamic>.from(source.paymentData),
      customData: _filterCustomData(source.customData, allowedPatientKeys),
    );
  }

  static Map<String, dynamic> _filterCustomData(
    Map<String, dynamic> customData,
    Set<String> allowedPatientKeys,
  ) {
    final result = <String, dynamic>{};
    for (final entry in customData.entries) {
      if (entry.key.startsWith('patient.')) {
        final bare = entry.key.substring('patient.'.length);
        if (allowedPatientKeys.contains(bare)) {
          result[entry.key] = entry.value;
        }
      } else if (!entry.key.startsWith('clinical.')) {
        result[entry.key] = entry.value;
      }
    }
    return result;
  }
}
