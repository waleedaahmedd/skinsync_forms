/// Explicit runtime workflow trigger points across the SkinSync ecosystem.
///
/// Controls *where* a form is automatically surfaced by backend trigger gates
/// (`GET /api/{v1|practitioner|clinic}/forms/trigger/:trigger_point`) without
/// hardcoding Form Identifiers or IDs in mobile/web clients.
enum FormTriggerPoint {
  manualOnly(
    'manual_only',
    'Manual / Linked Only',
    'Manual',
    'Opened only when explicitly linked to a treatment session or assigned to a clinic.',
    'Assigned / Linked',
  ),
  patientSignupOnboarding(
    'patient_signup_onboarding',
    'Patient Signup / Onboarding',
    'Patient Signup',
    'Triggered when a new patient completes registration or first app onboarding.',
    'Patient App',
  ),
  patientPreFaceScan(
    'patient_pre_face_scan',
    'Before AI Face Scan (Image Capture)',
    'Pre-Face Scan',
    'Triggered immediately before opening the facial scan camera (e.g., BIPA / biometric consent).',
    'Patient App',
  ),
  patientPreAiSimulation(
    'patient_pre_ai_simulation',
    'Before AI Outcome Simulation',
    'Pre-AI Simulation',
    'Triggered before generating or viewing AI facial treatment simulations.',
    'Patient App',
  ),
  patientPreBooking(
    'patient_pre_booking',
    'Before Appointment Booking',
    'Pre-Booking',
    'Triggered during appointment checkout / booking confirmation.',
    'Patient App',
  ),
  appointmentPreVisit(
    'appointment_pre_visit',
    'Appointment Pre-Visit (Before Check-In)',
    'Pre-Visit',
    'Triggered before an appointment begins (patient intake, medical history, pre-visit consents).',
    'Patient & Clinic',
  ),
  appointmentInSession(
    'appointment_in_session',
    'In-Session / Chairside',
    'In-Session',
    'Triggered while a provider or clinic staff conducts the live treatment session.',
    'Provider & Clinic',
  ),
  appointmentPostTreatment(
    'appointment_post_treatment',
    'Post-Treatment / Aftercare',
    'Post-Treatment',
    'Triggered after session completion (aftercare instructions, post-visit acknowledgments).',
    'Patient & Clinic',
  ),
  clinicOnboardingCompliance(
    'clinic_onboarding_compliance',
    'Clinic Onboarding Compliance',
    'Clinic Onboarding',
    'Triggered during Clinic Portal onboarding (e.g., Master BAA, commercial agreements).',
    'Clinic Portal',
  ),
  providerOnboarding(
    'provider_onboarding',
    'Provider Onboarding & Credentials',
    'Provider Onboarding',
    'Triggered when an independent or clinic practitioner completes onboarding.',
    'Provider App',
  );

  const FormTriggerPoint(
    this.value,
    this.label,
    this.shortLabel,
    this.description,
    this.targetSurface,
  );

  final String value;
  final String label;
  final String shortLabel;
  final String description;
  final String targetSurface;

  bool get isAutomaticTrigger => this != FormTriggerPoint.manualOnly;

  static FormTriggerPoint? tryFromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase().replaceAll('-', '_');
    for (final item in FormTriggerPoint.values) {
      if (item.value == normalized || item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }

  static FormTriggerPoint fromString(String? raw) =>
      tryFromString(raw) ?? FormTriggerPoint.manualOnly;
}

/// Entity scope within which a signed submission satisfies a form requirement.
enum FormSigningScope {
  patientGlobal(
    'patient_global',
    'Patient — Platform-Wide (All Clinics)',
    'Platform-Wide',
  ),
  patientPerClinic(
    'patient_per_clinic',
    'Patient — Per Clinic',
    'Per Clinic',
  ),
  perAppointment(
    'per_appointment',
    'Per Appointment',
    'Per Appointment',
  ),
  perTreatment(
    'per_treatment',
    'Per Treatment / Series',
    'Per Treatment',
  ),
  perClinic(
    'per_clinic',
    'Per Clinic Account',
    'Clinic Account',
  ),
  perProvider(
    'per_provider',
    'Per Provider Account',
    'Provider Account',
  );

  const FormSigningScope(this.value, this.label, this.shortLabel);

  final String value;
  final String label;
  final String shortLabel;

  static FormSigningScope? tryFromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase().replaceAll('-', '_');
    for (final item in FormSigningScope.values) {
      if (item.value == normalized || item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }

  static FormSigningScope fromString(String? raw) =>
      tryFromString(raw) ?? FormSigningScope.perAppointment;
}

/// How frequently a user must sign or re-sign a form within its [FormSigningScope].
enum FormSigningFrequency {
  onceForever(
    'once_forever',
    'Once (Never Re-Ask)',
    'Once',
  ),
  oncePerVersion(
    'once_per_version',
    'Once Per Version (Re-Sign on Version Bump)',
    'Per Version',
  ),
  everyNDays(
    'every_n_days',
    'Renew Every N Days (e.g. Annually)',
    'Periodic Renewal',
  ),
  everyOccurrence(
    'every_occurrence',
    'Every Time Triggered / Every Visit',
    'Every Visit',
  );

  const FormSigningFrequency(this.value, this.label, this.shortLabel);

  final String value;
  final String label;
  final String shortLabel;

  static FormSigningFrequency? tryFromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase().replaceAll('-', '_');
    for (final item in FormSigningFrequency.values) {
      if (item.value == normalized || item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return null;
  }

  static FormSigningFrequency fromString(String? raw) =>
      tryFromString(raw) ?? FormSigningFrequency.everyOccurrence;
}

/// Server-reported reason explaining why a pending trigger form requires signing.
enum FormResignReason {
  neverSigned('never_signed', 'Not yet signed'),
  versionUpdated('version_updated', 'Form updated to a new version'),
  expired('expired', 'Previous signature expired'),
  requiredEveryOccurrence(
    'required_every_occurrence',
    'Required for each visit / occurrence',
  );

  const FormResignReason(this.value, this.label);

  final String value;
  final String label;

  static FormResignReason fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase().replaceAll('-', '_');
    for (final item in FormResignReason.values) {
      if (item.value == normalized || item.name.toLowerCase() == normalized) {
        return item;
      }
    }
    return FormResignReason.neverSigned;
  }
}

/// Unified Delivery, Trigger & Re-Sign Policy attached to a Form Definition.
///
/// Decouples *organization* (Primary Category + Subcategory) from *runtime
/// routing* ([triggerPoint]) and *re-signing rules* ([scope], [frequency],
/// [validForDays], [resignOnVersionBump], [isBlocking]).
class FormDeliveryPolicy {
  const FormDeliveryPolicy({
    this.triggerPoint = FormTriggerPoint.manualOnly,
    this.scope = FormSigningScope.perAppointment,
    this.frequency = FormSigningFrequency.everyOccurrence,
    this.validForDays,
    this.resignOnVersionBump = true,
    this.isBlocking = true,
  });

  factory FormDeliveryPolicy.recommendedForTrigger(FormTriggerPoint trigger) {
    switch (trigger) {
      case FormTriggerPoint.patientSignupOnboarding:
      case FormTriggerPoint.patientPreFaceScan:
      case FormTriggerPoint.patientPreAiSimulation:
        return FormDeliveryPolicy(
          triggerPoint: trigger,
          scope: FormSigningScope.patientGlobal,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.patientPreBooking:
        return const FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.patientPreBooking,
          scope: FormSigningScope.patientPerClinic,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.appointmentPreVisit:
      case FormTriggerPoint.appointmentInSession:
      case FormTriggerPoint.appointmentPostTreatment:
        return FormDeliveryPolicy(
          triggerPoint: trigger,
          scope: FormSigningScope.perAppointment,
          frequency: FormSigningFrequency.everyOccurrence,
          resignOnVersionBump: true,
          isBlocking: trigger != FormTriggerPoint.appointmentPostTreatment,
        );
      case FormTriggerPoint.clinicOnboardingCompliance:
        return const FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.clinicOnboardingCompliance,
          scope: FormSigningScope.perClinic,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.providerOnboarding:
        return const FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.providerOnboarding,
          scope: FormSigningScope.perProvider,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.manualOnly:
        return const FormDeliveryPolicy();
    }
  }

  factory FormDeliveryPolicy.fromJson(Map<String, dynamic> json) {
    final trigger = FormTriggerPoint.fromString(
      json['trigger_point'] as String? ?? json['triggerPoint'] as String?,
    );
    final scope = FormSigningScope.fromString(json['scope'] as String?);
    final frequency = FormSigningFrequency.fromString(
      json['frequency'] as String?,
    );
    final rawDays = json['valid_for_days'] ?? json['validForDays'];
    final parsedDays = rawDays is num
        ? rawDays.toInt()
        : int.tryParse(rawDays?.toString() ?? '');
    final resignOnBump =
        json['resign_on_version_bump'] as bool? ??
        json['resignOnVersionBump'] as bool? ??
        (frequency != FormSigningFrequency.onceForever);
    final blocking =
        json['is_blocking'] as bool? ?? json['isBlocking'] as bool? ?? true;

    return FormDeliveryPolicy(
      triggerPoint: trigger,
      scope: scope,
      frequency: frequency,
      validForDays: frequency == FormSigningFrequency.everyNDays
          ? ((parsedDays != null && parsedDays > 0) ? parsedDays : 365)
          : null,
      resignOnVersionBump: resignOnBump,
      isBlocking: blocking,
    );
  }

  final FormTriggerPoint triggerPoint;
  final FormSigningScope scope;
  final FormSigningFrequency frequency;
  final int? validForDays;
  final bool resignOnVersionBump;
  final bool isBlocking;

  /// Short scannable badge label for listing tables (e.g. `Pre-Face Scan • Per Version`).
  String get shortBadgeLabel {
    final freqLabel = frequency == FormSigningFrequency.everyNDays
        ? 'Every ${validForDays ?? 365}d'
        : frequency.shortLabel;
    return '${triggerPoint.shortLabel} • $freqLabel';
  }

  /// Plain-English summary shown in Form Builder so non-technical admins can
  /// immediately verify when and how often users will be prompted.
  String get plainEnglishSummary {
    final String triggerSentence;
    if (triggerPoint == FormTriggerPoint.manualOnly) {
      triggerSentence =
          'Opened only when manually linked to a treatment session or assigned to a clinic';
    } else {
      triggerSentence =
          'Opens automatically at "${triggerPoint.label}" (${isBlocking ? 'blocks until signed' : 'optional / non-blocking'})';
    }

    final String frequencySentence;
    switch (frequency) {
      case FormSigningFrequency.onceForever:
        frequencySentence =
            'signed once (${scope.shortLabel}) and never re-prompted';
      case FormSigningFrequency.oncePerVersion:
        frequencySentence =
            'signed once per version (${scope.shortLabel})';
      case FormSigningFrequency.everyNDays:
        final days = (validForDays != null && validForDays! > 0)
            ? validForDays!
            : 365;
        frequencySentence =
            'renews every $days days (${scope.shortLabel})';
      case FormSigningFrequency.everyOccurrence:
        frequencySentence =
            'required on every occurrence (${scope.shortLabel})';
    }

    final String versionClause;
    if (frequency == FormSigningFrequency.everyOccurrence) {
      versionClause = '.';
    } else if (resignOnVersionBump) {
      versionClause = ' — re-prompts automatically when form version updates.';
    } else {
      versionClause = ' — existing signatures stay valid across minor updates.';
    }

    return '$triggerSentence; $frequencySentence$versionClause';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'trigger_point': triggerPoint.value,
    'scope': scope.value,
    'frequency': frequency.value,
    if (frequency == FormSigningFrequency.everyNDays)
      'valid_for_days': (validForDays != null && validForDays! > 0)
          ? validForDays
          : 365,
    'resign_on_version_bump': resignOnVersionBump,
    'is_blocking': isBlocking,
  };

  FormDeliveryPolicy copyWith({
    FormTriggerPoint? triggerPoint,
    FormSigningScope? scope,
    FormSigningFrequency? frequency,
    int? validForDays,
    bool clearValidForDays = false,
    bool? resignOnVersionBump,
    bool? isBlocking,
  }) {
    final nextFreq = frequency ?? this.frequency;
    return FormDeliveryPolicy(
      triggerPoint: triggerPoint ?? this.triggerPoint,
      scope: scope ?? this.scope,
      frequency: nextFreq,
      validForDays: clearValidForDays
          ? null
          : (nextFreq == FormSigningFrequency.everyNDays
                ? (validForDays ?? this.validForDays ?? 365)
                : null),
      resignOnVersionBump: resignOnVersionBump ?? this.resignOnVersionBump,
      isBlocking: isBlocking ?? this.isBlocking,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FormDeliveryPolicy &&
        other.triggerPoint == triggerPoint &&
        other.scope == scope &&
        other.frequency == frequency &&
        other.validForDays == validForDays &&
        other.resignOnVersionBump == resignOnVersionBump &&
        other.isBlocking == isBlocking;
  }

  @override
  int get hashCode => Object.hash(
    triggerPoint,
    scope,
    frequency,
    validForDays,
    resignOnVersionBump,
    isBlocking,
  );
}
