/// Canonical fixed default details for the SkinSync Admin / Authorized
/// Representative signatory (`FormSignerRole.skinsyncAdmin`).
///
/// Automatically linked across all form viewers, context bindings, submission
/// records, and generated PDFs so forms do not block waiting for manual
/// platform admin counter-signatures.
class SkinSyncDefaultAdminSigner {
  const SkinSyncDefaultAdminSigner._();

  static const String name = 'Yasser Almanaseer';
  static const String title = 'HIPAA Compliance Officer';
  static const String legalEmail = 'legal@skinsyncai.com';

  static String _normalize(String? key) =>
      (key ?? '').trim().toLowerCase();

  static bool isSignerNameKey(String? key) {
    final k = _normalize(key);
    return k == 'skinsync_signer_name' ||
        k == 'form.skinsync_signer_name' ||
        k == 'document.skinsync_signer_name';
  }

  static bool isSignerTitleKey(String? key) {
    final k = _normalize(key);
    return k == 'skinsync_signer_title' ||
        k == 'form.skinsync_signer_title' ||
        k == 'document.skinsync_signer_title';
  }

  static bool isSignerEmailKey(String? key) {
    final k = _normalize(key);
    return k == 'skinsync_signer_email' ||
        k == 'form.skinsync_signer_email' ||
        k == 'document.skinsync_signer_email' ||
        k == 'skinsync_legal_email' ||
        k == 'form.skinsync_legal_email' ||
        k == 'document.skinsync_legal_email';
  }

  static bool isSignerDateKey(String? key) {
    final k = _normalize(key);
    return k == 'skinsync_signed_date' ||
        k == 'form.skinsync_signed_date' ||
        k == 'document.skinsync_signed_date';
  }

  static bool isFixedDetailKey(String? key) =>
      isSignerNameKey(key) || isSignerTitleKey(key) || isSignerEmailKey(key);

  static bool isCanonicalAdminSignatureKey(String? key) {
    final k = _normalize(key);
    return k.isEmpty ||
        k == 'skinsync_admin_signature' ||
        k == 'form.skinsync_admin_signature' ||
        k == 'document.skinsync_admin_signature';
  }

  /// Resolves the pre-stamped signer name for any `skinsync_admin` signature.
  ///
  /// Canonical `form.skinsync_admin_signature` always resolves to
  /// `Yasser Almanaseer` (or context override), while secondary executive
  /// approval signatures (e.g. `form.skinsync_ceo_signature` with
  /// `default_value: "Victoria Almanaseer"`) preserve their configured name.
  static String resolveSignatureName({
    required String? fieldKey,
    dynamic defaultValue,
    FormContextHolder? formContext,
  }) {
    final customDefault = defaultValue?.toString().trim() ?? '';
    if (!isCanonicalAdminSignatureKey(fieldKey) && customDefault.isNotEmpty) {
      return customDefault;
    }
    final fromCtx =
        formContext
            ?.resolveValue('form.skinsync_signer_name')
            ?.toString()
            .trim() ??
        formContext
            ?.resolveValue('skinsync_signer_name')
            ?.toString()
            .trim() ??
        '';
    return fromCtx.isNotEmpty ? fromCtx : name;
  }

  /// Resolves the designation/title shown beneath a pre-stamped
  /// `skinsync_admin` signature in UI cards and A4 PDFs.
  static String resolveSignatureTitle({
    required String? fieldKey,
    dynamic defaultValue,
    String? placeholder,
    FormContextHolder? formContext,
  }) {
    final customDefault = defaultValue?.toString().trim() ?? '';
    final customTitle = placeholder?.trim() ?? '';
    if (!isCanonicalAdminSignatureKey(fieldKey) && customDefault.isNotEmpty) {
      return customTitle.isNotEmpty ? customTitle : title;
    }
    final fromCtx =
        formContext
            ?.resolveValue('form.skinsync_signer_title')
            ?.toString()
            .trim() ??
        formContext
            ?.resolveValue('skinsync_signer_title')
            ?.toString()
            .trim() ??
        '';
    return fromCtx.isNotEmpty ? fromCtx : title;
  }
}

/// Comprehensive context holder for SkinSync Forms Engine
class FormContextHolder {
  const FormContextHolder({
    this.patientData = const <String, dynamic>{},
    this.clinicData = const <String, dynamic>{},
    this.providerData = const <String, dynamic>{},
    this.appointmentData = const <String, dynamic>{},
    this.treatmentData = const <String, dynamic>{},
    this.clinicalData = const <String, dynamic>{},
    this.paymentData = const <String, dynamic>{},
    this.customData = const <String, dynamic>{},
  });

  final Map<String, dynamic> patientData;
  final Map<String, dynamic> clinicData;
  final Map<String, dynamic> providerData;
  final Map<String, dynamic> appointmentData;
  final Map<String, dynamic> treatmentData;
  final Map<String, dynamic> clinicalData;
  final Map<String, dynamic> paymentData;
  final Map<String, dynamic> customData;

  static bool _hasNonEmptyValue(dynamic value) =>
      value != null && value.toString().trim().isNotEmpty;

  /// Resolves any dot-notation key across namespaces (e.g. patient.full_name, doctor.name, clinic.name)
  dynamic resolveValue(String? key) {
    if (key == null || key.isEmpty) return null;
    final parts = key.split('.');
    if (parts.isEmpty) return null;

    final namespace = parts.first.toLowerCase().trim();
    final remainingParts = parts.skip(1).join('.');

    Map<String, dynamic> targetMap = customData;
    if (namespace == 'patient') {
      targetMap = patientData;
    } else if (namespace == 'clinic') {
      targetMap = clinicData;
    } else if (namespace == 'provider' || namespace == 'doctor') {
      targetMap = providerData;
    } else if (namespace == 'appointment') {
      targetMap = appointmentData;
    } else if (namespace == 'treatment' || namespace == 'treatment_plan' || namespace == 'treatment_request') {
      targetMap = treatmentData;
    } else if (namespace == 'clinical') {
      targetMap = clinicalData;
    } else if (namespace == 'payment') {
      targetMap = paymentData;
    } else if (namespace == 'document' || namespace == 'form') {
      if (customData.containsKey(remainingParts) &&
          _hasNonEmptyValue(customData[remainingParts])) {
        return customData[remainingParts];
      }
      if (customData.containsKey(key) && _hasNonEmptyValue(customData[key])) {
        return customData[key];
      }
      if (remainingParts == 'current_date' || remainingParts == 'signed_date') {
        return DateTime.now().toIso8601String().split('T').first;
      }
      if (remainingParts == 'signed_package_version' &&
          appointmentData.containsKey('package_version')) {
        return appointmentData['package_version'];
      }
      if (SkinSyncDefaultAdminSigner.isSignerNameKey(key)) {
        return SkinSyncDefaultAdminSigner.name;
      }
      if (SkinSyncDefaultAdminSigner.isSignerTitleKey(key)) {
        return SkinSyncDefaultAdminSigner.title;
      }
      if (SkinSyncDefaultAdminSigner.isSignerEmailKey(key)) {
        return SkinSyncDefaultAdminSigner.legalEmail;
      }
    }

    if (targetMap.containsKey(remainingParts) &&
        _hasNonEmptyValue(targetMap[remainingParts])) {
      return targetMap[remainingParts];
    }
    if (targetMap.containsKey(key) && _hasNonEmptyValue(targetMap[key])) {
      return targetMap[key];
    }

    // Bare-key defaults for SkinSync Admin / Authorized Representative details
    if (SkinSyncDefaultAdminSigner.isSignerNameKey(key)) {
      return SkinSyncDefaultAdminSigner.name;
    }
    if (SkinSyncDefaultAdminSigner.isSignerTitleKey(key)) {
      return SkinSyncDefaultAdminSigner.title;
    }
    if (SkinSyncDefaultAdminSigner.isSignerEmailKey(key)) {
      return SkinSyncDefaultAdminSigner.legalEmail;
    }

    // Alias mapping for common synonymous keys
    final aliases = <String, List<String>>{
      'phone_number': ['phone', 'phoneNumber'],
      'phone': ['phone_number', 'phoneNumber'],
      'date_of_birth': ['dob', 'dateOfBirth'],
      'dob': ['date_of_birth', 'dateOfBirth'],
      'middle_name': ['middleName', 'middle_initial'],
      'preferred_name': ['preferredName'],
      'preferred_language': ['preferredLanguage'],
      'appointment_reminders': ['appointmentReminders'],
      'emergency_contact_name': ['emergency_name', 'emergencyContactName'],
      'emergency_contact_relationship': [
        'emergency_relationship',
        'emergencyContactRelationship',
      ],
      'emergency_contact_phone': ['emergency_phone', 'emergencyContactPhone'],
      'photo_id_status': ['id_document_status', 'photoIdStatus'],
      'id_document_status': ['photo_id_status', 'photoIdStatus'],
      'insurance_card_status': ['insuranceCardStatus'],
      'payment_preference': ['paymentPreference', 'payment_mode'],
      'insurance_insurer': ['insurance_payer', 'insuranceInsurer', 'insurer'],
      'insurance_payer': ['insurance_insurer', 'insuranceInsurer', 'insurer'],
      'insurance_member_id': ['insuranceMemberId', 'member_id'],
      'insurance_group_number': [
        'insurance_group',
        'insuranceGroupNumber',
        'group_number',
      ],
      'insurance_group': [
        'insurance_group_number',
        'insuranceGroupNumber',
        'group_number',
      ],
      'insurance_policyholder_name': [
        'policyholder_name',
        'insurancePolicyholderName',
      ],
      'policyholder_name': [
        'insurance_policyholder_name',
        'insurancePolicyholderName',
      ],
      'insurance_policyholder_dob': [
        'policyholder_dob',
        'insurancePolicyholderDob',
      ],
      'policyholder_dob': [
        'insurance_policyholder_dob',
        'insurancePolicyholderDob',
      ],
      'insurance_policyholder_relationship': [
        'policyholder_relationship',
        'insurancePolicyholderRelationship',
      ],
      'policyholder_relationship': [
        'insurance_policyholder_relationship',
        'insurancePolicyholderRelationship',
      ],
      'name': ['full_name', 'fullName', 'treatment_name', 'clinic_name'],
      'legal_name': ['clinic_legal_name', 'name', 'clinic_name'],
      'owner_name': ['ownerName', 'representative_name'],
      'owner_title': ['ownerTitle', 'representative_title'],
      'platform_fee_percent': ['platformFeePercent', 'platform_fee'],
      'monthly_subscription_fee': ['monthlySubscriptionFee', 'subscription_fee'],
      'full_name': ['name', 'fullName'],
      'treatment_name': ['name', 'treatmentName'],
      'logo': ['logo_url', 'logoUrl', 'clinic_logo', 'clinic_image', 'image'],
      'logo_url': ['logo', 'logoUrl', 'clinic_logo', 'clinic_image', 'image'],
      'credentials': ['role', 'qualifications', 'title', 'specialization'],
      'role': ['credentials', 'title', 'specialization'],
    };

    for (final alias in aliases[remainingParts] ?? const <String>[]) {
      if (targetMap.containsKey(alias)) {
        return targetMap[alias];
      }
    }

    for (final entry in targetMap.entries) {
      if (entry.key.toLowerCase() == remainingParts.toLowerCase()) {
        return entry.value;
      }
    }

    return null;
  }

  /// Flattens context maps into `namespace.key -> String` for conditional/template evaluation
  Map<String, String> toFlatStringMap() {
    final result = <String, String>{};
    void addAll(String prefix, Map<String, dynamic> data) {
      for (final entry in data.entries) {
        if (entry.value != null) {
          final key = entry.key.contains('.') ? entry.key : '$prefix.${entry.key}';
          result[key] = entry.value.toString();
        }
      }
    }

    addAll('patient', patientData);
    addAll('clinic', clinicData);
    addAll('provider', providerData);
    addAll('doctor', providerData);
    addAll('appointment', appointmentData);
    addAll('treatment', treatmentData);
    addAll('clinical', clinicalData);
    addAll('payment', paymentData);
    addAll('custom', customData);
    result['document.signed_date'] =
        (customData['document.signed_date'] ??
                customData['signed_date'] ??
                DateTime.now().toIso8601String().split('T').first)
            .toString();
    final effectiveDate =
        customData['document.effective_date'] ?? customData['effective_date'];
    if (effectiveDate != null) {
      result['document.effective_date'] = effectiveDate.toString();
    }
    final pkgVer =
        customData['document.signed_package_version'] ??
        customData['signed_package_version'] ??
        appointmentData['package_version'];
    if (pkgVer != null) {
      result['document.signed_package_version'] = pkgVer.toString();
    }
    final resolvedAdminName =
        resolveValue('form.skinsync_signer_name')?.toString() ??
        SkinSyncDefaultAdminSigner.name;
    final resolvedAdminTitle =
        resolveValue('form.skinsync_signer_title')?.toString() ??
        SkinSyncDefaultAdminSigner.title;
    final resolvedAdminEmail =
        resolveValue('form.skinsync_signer_email')?.toString() ??
        SkinSyncDefaultAdminSigner.legalEmail;
    result['form.skinsync_signer_name'] = resolvedAdminName;
    result['form.skinsync_signer_title'] = resolvedAdminTitle;
    result['form.skinsync_signer_email'] = resolvedAdminEmail;
    result['form.skinsync_legal_email'] = resolvedAdminEmail;
    return result;
  }

  FormContextHolder copyWith({
    Map<String, dynamic>? patientData,
    Map<String, dynamic>? clinicData,
    Map<String, dynamic>? providerData,
    Map<String, dynamic>? appointmentData,
    Map<String, dynamic>? treatmentData,
    Map<String, dynamic>? clinicalData,
    Map<String, dynamic>? paymentData,
    Map<String, dynamic>? customData,
  }) {
    return FormContextHolder(
      patientData: patientData ?? this.patientData,
      clinicData: clinicData ?? this.clinicData,
      providerData: providerData ?? this.providerData,
      appointmentData: appointmentData ?? this.appointmentData,
      treatmentData: treatmentData ?? this.treatmentData,
      clinicalData: clinicalData ?? this.clinicalData,
      paymentData: paymentData ?? this.paymentData,
      customData: customData ?? this.customData,
    );
  }
}
