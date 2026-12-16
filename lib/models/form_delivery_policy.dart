/// Target SkinSync client application where a form is surfaced at runtime.
enum FormTargetApp {
  patientApp(
    'patient_app',
    'Patient App',
    'Patient',
    'patient_',
    'SkinSync AI mobile app for patients',
  ),
  clinicPortal(
    'clinic_portal',
    'Clinic Portal',
    'Clinic',
    'clinic_',
    'SkinSync Clinic Operations web portal',
  ),
  providerApp(
    'provider_app',
    'Provider App',
    'Provider',
    'provider_',
    'SkinSync Provider mobile app for practitioners',
  ),
  adminPortal(
    'admin_portal',
    'Admin Portal',
    'Admin',
    'admin_',
    'SkinSync Super-Admin & Operations portal',
  );

  const FormTargetApp(
    this.value,
    this.label,
    this.shortLabel,
    this.keyPrefix,
    this.description,
  );

  final String value;
  final String label;
  final String shortLabel;
  final String keyPrefix;
  final String description;

  static FormTargetApp? tryFromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase().replaceAll('-', '_');
    for (final item in FormTargetApp.values) {
      if (item.value == normalized ||
          item.name.toLowerCase() == normalized ||
          item.shortLabel.toLowerCase() == normalized) {
        return item;
      }
    }
    if (normalized == 'patient' || normalized == 'skinsync_ai') {
      return FormTargetApp.patientApp;
    }
    if (normalized == 'clinic' || normalized == 'skinsync_clinic_portal') {
      return FormTargetApp.clinicPortal;
    }
    if (normalized == 'provider' ||
        normalized == 'practitioner' ||
        normalized == 'skinsync_clinic') {
      return FormTargetApp.providerApp;
    }
    if (normalized == 'admin' || normalized == 'skinsync_admin') {
      return FormTargetApp.adminPortal;
    }
    return null;
  }

  static FormTargetApp fromString(String? raw) =>
      tryFromString(raw) ?? FormTargetApp.patientApp;
}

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
    FormTargetApp.patientApp,
  ),
  patientSignupOnboarding(
    'patient_signup_onboarding',
    'Patient Signup / Onboarding',
    'Patient Signup',
    'Triggered when a new patient completes registration or first app onboarding.',
    'Patient App',
    FormTargetApp.patientApp,
  ),
  patientPreFaceScan(
    'patient_pre_face_scan',
    'Before AI Face Scan (Image Capture)',
    'Pre-Face Scan',
    'Triggered immediately before opening the facial scan camera (e.g., BIPA / biometric consent).',
    'Patient App',
    FormTargetApp.patientApp,
  ),
  patientPreAiSimulation(
    'patient_pre_ai_simulation',
    'Before AI Outcome Simulation',
    'Pre-AI Simulation',
    'Triggered before generating or viewing AI facial treatment simulations.',
    'Patient App',
    FormTargetApp.patientApp,
  ),
  patientPreBooking(
    'patient_pre_booking',
    'Before Appointment Booking',
    'Pre-Booking',
    'Triggered during appointment checkout / booking confirmation.',
    'Patient App',
    FormTargetApp.patientApp,
  ),
  appointmentPreVisit(
    'appointment_pre_visit',
    'Appointment Pre-Visit (Before Check-In)',
    'Pre-Visit',
    'Triggered before an appointment begins (patient intake, medical history, pre-visit consents).',
    'Patient & Clinic',
    FormTargetApp.patientApp,
  ),
  appointmentInSession(
    'appointment_in_session',
    'In-Session / Chairside',
    'In-Session',
    'Triggered while a provider or clinic staff conducts the live treatment session.',
    'Provider & Clinic',
    FormTargetApp.providerApp,
  ),
  appointmentPostTreatment(
    'appointment_post_treatment',
    'Post-Treatment / Aftercare',
    'Post-Treatment',
    'Triggered after session completion (aftercare instructions, post-visit acknowledgments).',
    'Patient & Clinic',
    FormTargetApp.patientApp,
  ),
  clinicOnboardingCompliance(
    'clinic_onboarding_compliance',
    'Clinic Onboarding Compliance',
    'Clinic Onboarding',
    'Triggered during Clinic Portal onboarding (e.g., Master BAA, commercial agreements).',
    'Clinic Portal',
    FormTargetApp.clinicPortal,
  ),
  providerOnboarding(
    'provider_onboarding',
    'Provider Onboarding & Credentials',
    'Provider Onboarding',
    'Triggered when an independent or clinic practitioner completes onboarding.',
    'Provider App',
    FormTargetApp.providerApp,
  ),
  adminClinicApproval(
    'admin_clinic_approval',
    'Clinic Verification & Approval',
    'Clinic Approval',
    'Triggered inside Admin Portal when verifying or approving a clinic for activation.',
    'Admin Portal',
    FormTargetApp.adminPortal,
  ),
  adminInternalAudit(
    'admin_internal_audit',
    'Internal Compliance Audit',
    'Internal Audit',
    'Triggered inside Admin Portal during internal governance or compliance reviews.',
    'Admin Portal',
    FormTargetApp.adminPortal,
  );

  const FormTriggerPoint(
    this.value,
    this.label,
    this.shortLabel,
    this.description,
    this.targetSurface,
    this.defaultApp,
  );

  final String value;
  final String label;
  final String shortLabel;
  final String description;
  final String targetSurface;
  final FormTargetApp defaultApp;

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
    'Patient signs once across the entire SkinSync platform — valid at every clinic.',
  ),
  patientPerClinic(
    'patient_per_clinic',
    'Patient — Per Clinic',
    'Per Clinic',
    'Patient signs separately for each clinic they visit.',
  ),
  perAppointment(
    'per_appointment',
    'Per Appointment',
    'Per Appointment',
    'Must be signed specifically for each booked appointment.',
  ),
  perTreatment(
    'per_treatment',
    'Per Treatment / Series',
    'Per Treatment',
    'Must be signed separately for each distinct treatment or service.',
  ),
  perClinic(
    'per_clinic',
    'Per Clinic Account',
    'Clinic Account',
    'Signed once at the clinic organization level (e.g., BAA, clinic onboarding).',
  ),
  perProvider(
    'per_provider',
    'Per Provider Account',
    'Provider Account',
    'Signed separately by each practitioner or provider.',
  );

  const FormSigningScope(
    this.value,
    this.label,
    this.shortLabel,
    this.description,
  );

  final String value;
  final String label;
  final String shortLabel;
  final String description;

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

/// Dynamic trigger point registry entry (persisted in `form_trigger_definitions`).
class FormTriggerDefinition {
  const FormTriggerDefinition({
    this.id,
    required this.triggerKey,
    required this.label,
    this.description = '',
    required this.targetApp,
    this.isSystem = false,
    this.defaultScope = FormSigningScope.perAppointment,
    this.defaultFrequency = FormSigningFrequency.oncePerVersion,
    this.isBlocking = true,
    this.clinicId,
  });

  final int? id;
  final String triggerKey;
  final String label;
  final String description;
  final FormTargetApp targetApp;
  final bool isSystem;
  final FormSigningScope defaultScope;
  final FormSigningFrequency defaultFrequency;
  final bool isBlocking;
  final int? clinicId;

  bool get isAutomaticTrigger => triggerKey != FormTriggerPoint.manualOnly.value;

  static final RegExp _validKeyPattern = RegExp(r'^[a-z][a-z0-9_]{2,63}$');

  static bool isValidTriggerKey(String raw) =>
      _validKeyPattern.hasMatch(raw.trim().toLowerCase());

  /// Generates a clean snake_case trigger key prefixed for [app].
  static String slugifyKey(FormTargetApp app, String label) {
    final normalized = label
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (normalized.isEmpty) return '';
    final prefixed = normalized.startsWith(app.keyPrefix)
        ? normalized
        : '${app.keyPrefix}$normalized';
    return prefixed.length > 64 ? prefixed.substring(0, 64) : prefixed;
  }

  /// Humanizes an arbitrary snake_case key (e.g. `patient_pre_checkout` → `Patient Pre Checkout`).
  static String humanizeKey(String key) {
    final parts = key
        .trim()
        .split('_')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
        .toList();
    return parts.isEmpty ? key : parts.join(' ');
  }

  factory FormTriggerDefinition.fromJson(Map<String, dynamic> json) {
    final key = (json['trigger_key'] ?? json['triggerKey'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final rawApp =
        json['target_app']?.toString() ?? json['targetApp']?.toString();
    final app =
        FormTargetApp.tryFromString(rawApp) ??
        FormDeliveryPolicy.inferTargetApp(key);

    return FormTriggerDefinition(
      id: (json['id'] as num?)?.toInt(),
      triggerKey: key,
      label: (json['label']?.toString().trim().isNotEmpty ?? false)
          ? json['label'].toString().trim()
          : humanizeKey(key),
      description: json['description']?.toString().trim() ?? '',
      targetApp: app,
      isSystem: json['is_system'] as bool? ?? json['isSystem'] as bool? ?? false,
      defaultScope: FormSigningScope.fromString(
        json['default_scope']?.toString() ?? json['defaultScope']?.toString(),
      ),
      defaultFrequency: FormSigningFrequency.fromString(
        json['default_frequency']?.toString() ??
            json['defaultFrequency']?.toString(),
      ),
      isBlocking:
          json['is_blocking'] as bool? ?? json['isBlocking'] as bool? ?? true,
      clinicId: (json['clinic_id'] as num?)?.toInt() ??
          (json['clinicId'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (id != null) 'id': id,
    'trigger_key': triggerKey.trim().toLowerCase(),
    'label': label.trim(),
    if (description.trim().isNotEmpty) 'description': description.trim(),
    'target_app': targetApp.value,
    'default_scope': defaultScope.value,
    'default_frequency': defaultFrequency.value,
    'is_blocking': isBlocking,
  };

  /// Legacy built-in trigger list retained for SDK tests and migration helpers.
  static List<FormTriggerDefinition> builtInForApp(
    FormTargetApp app, {
    bool allowPlatformTriggers = true,
  }) {
    final manual = FormTriggerDefinition(
      triggerKey: FormTriggerPoint.manualOnly.value,
      label: FormTriggerPoint.manualOnly.label,
      description: FormTriggerPoint.manualOnly.description,
      targetApp: app,
      isSystem: true,
      defaultScope: FormSigningScope.perAppointment,
      defaultFrequency: FormSigningFrequency.everyOccurrence,
      isBlocking: true,
    );

    switch (app) {
      case FormTargetApp.patientApp:
        return <FormTriggerDefinition>[
          manual,
          if (allowPlatformTriggers) ...<FormTriggerDefinition>[
            _fromEnum(FormTriggerPoint.patientSignupOnboarding, app),
            _fromEnum(FormTriggerPoint.patientPreFaceScan, app),
            _fromEnum(FormTriggerPoint.patientPreAiSimulation, app),
          ],
          _fromEnum(FormTriggerPoint.patientPreBooking, app),
          _fromEnum(FormTriggerPoint.appointmentPreVisit, app),
          _fromEnum(FormTriggerPoint.appointmentPostTreatment, app),
        ];
      case FormTargetApp.clinicPortal:
        return <FormTriggerDefinition>[
          manual,
          if (allowPlatformTriggers)
            _fromEnum(FormTriggerPoint.clinicOnboardingCompliance, app),
          _fromEnum(FormTriggerPoint.appointmentPreVisit, app),
          _fromEnum(FormTriggerPoint.appointmentInSession, app),
          _fromEnum(FormTriggerPoint.appointmentPostTreatment, app),
        ];
      case FormTargetApp.providerApp:
        return <FormTriggerDefinition>[
          manual,
          _fromEnum(FormTriggerPoint.providerOnboarding, app),
          _fromEnum(FormTriggerPoint.appointmentInSession, app),
          _fromEnum(FormTriggerPoint.appointmentPostTreatment, app),
        ];
      case FormTargetApp.adminPortal:
        return <FormTriggerDefinition>[
          manual,
          _fromEnum(FormTriggerPoint.adminClinicApproval, app),
          _fromEnum(FormTriggerPoint.adminInternalAudit, app),
        ];
    }
  }

  static FormTriggerDefinition _fromEnum(
    FormTriggerPoint tp,
    FormTargetApp app,
  ) {
    final rec = FormDeliveryPolicy.recommendedForTrigger(tp);
    return FormTriggerDefinition(
      triggerKey: tp.value,
      label: tp.label,
      description: tp.description,
      targetApp: app,
      isSystem: true,
      defaultScope: rec.scope,
      defaultFrequency: rec.frequency,
      isBlocking: rec.isBlocking,
    );
  }

  /// Filters backend-registered [customTriggers] for [app], deduplicated by
  /// `triggerKey`. Frontend never injects hardcoded trigger points so the
  /// backend `form_trigger_definitions` table remains the single source of truth.
  static List<FormTriggerDefinition> forApp(
    FormTargetApp app, {
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
    bool allowPlatformTriggers = true,
  }) {
    final result = <FormTriggerDefinition>[];
    final seen = <String>{};
    for (final item in customTriggers) {
      if (item.targetApp != app) continue;
      if (item.triggerKey == FormTriggerPoint.manualOnly.value) continue;
      if (!allowPlatformTriggers && item.targetApp == FormTargetApp.adminPortal) {
        continue;
      }
      if (seen.add(item.triggerKey)) {
        result.add(item);
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FormTriggerDefinition &&
        other.triggerKey == triggerKey &&
        other.targetApp == targetApp &&
        other.label == label;
  }

  @override
  int get hashCode => Object.hash(triggerKey, targetApp, label);
}

/// A single binding between a SkinSync [targetApp] and a runtime [triggerKey].
///
/// Forms can hold zero bindings (`manual_only`), one binding, or multiple
/// bindings across different apps (e.g., Patient App `patient_pre_booking` AND
/// Clinic Portal `clinic_appointment_checkin`).
class FormTriggerBinding {
  const FormTriggerBinding({
    required this.targetApp,
    required this.triggerKey,
  });

  final FormTargetApp targetApp;
  final String triggerKey;

  String get normalizedKey => triggerKey.trim().toLowerCase();

  String displayLabel([
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
  ]) {
    final key = normalizedKey;
    for (final item in customTriggers) {
      if (item.triggerKey == key && item.targetApp == targetApp) {
        return item.label;
      }
    }
    for (final item in customTriggers) {
      if (item.triggerKey == key) return item.label;
    }
    final known = FormTriggerPoint.tryFromString(key);
    if (known != null) return known.label;
    return FormTriggerDefinition.humanizeKey(key);
  }

  String displayShortLabel([
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
  ]) {
    final key = normalizedKey;
    for (final item in customTriggers) {
      if (item.triggerKey == key && item.targetApp == targetApp) {
        return item.label;
      }
    }
    for (final item in customTriggers) {
      if (item.triggerKey == key) return item.label;
    }
    final known = FormTriggerPoint.tryFromString(key);
    if (known != null) return known.shortLabel;
    return FormTriggerDefinition.humanizeKey(key);
  }

  factory FormTriggerBinding.fromJson(Map<String, dynamic> json) {
    final key = (json['trigger_point'] ??
            json['triggerPoint'] ??
            json['trigger_key'] ??
            json['triggerKey'] ??
            '')
        .toString()
        .trim()
        .toLowerCase();
    final app =
        FormTargetApp.tryFromString(
          json['target_app']?.toString() ?? json['targetApp']?.toString(),
        ) ??
        FormDeliveryPolicy.inferTargetApp(key);
    return FormTriggerBinding(targetApp: app, triggerKey: key);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'target_app': targetApp.value,
    'trigger_point': normalizedKey,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FormTriggerBinding &&
        other.targetApp == targetApp &&
        other.normalizedKey == normalizedKey;
  }

  @override
  int get hashCode => Object.hash(targetApp, normalizedKey);
}

/// Unified Delivery, Multi-Trigger & Re-Sign Policy attached to a Form Definition.
///
/// Decouples *organization* (Primary Category + Subcategory) from *runtime
/// routing* ([effectiveTriggers] across 1 or more apps/trigger points) and
/// *re-signing rules* ([scope], [frequency], [validForDays],
/// [resignOnVersionBump], [isBlocking]).
class FormDeliveryPolicy {
  const FormDeliveryPolicy({
    this.triggerPoint = FormTriggerPoint.manualOnly,
    this.customTriggerKey,
    this.targetApp,
    this.triggers = const <FormTriggerBinding>[],
    this.scope = FormSigningScope.perAppointment,
    this.frequency = FormSigningFrequency.everyOccurrence,
    this.validForDays,
    this.resignOnVersionBump = true,
    this.isBlocking = true,
  });

  /// Infers the most natural [FormTargetApp] from a trigger key string when
  /// `target_app` was not explicitly stored on legacy forms.
  static FormTargetApp inferTargetApp(String rawTriggerKey) {
    final key = rawTriggerKey.trim().toLowerCase();
    final matched = FormTriggerPoint.tryFromString(key);
    if (matched != null) return matched.defaultApp;
    if (key.startsWith('clinic_')) return FormTargetApp.clinicPortal;
    if (key.startsWith('provider_') || key.startsWith('practitioner_')) {
      return FormTargetApp.providerApp;
    }
    if (key.startsWith('admin_')) return FormTargetApp.adminPortal;
    return FormTargetApp.patientApp;
  }

  factory FormDeliveryPolicy.recommendedForTrigger(
    FormTriggerPoint trigger, {
    FormTargetApp? targetApp,
  }) {
    final app = targetApp ?? trigger.defaultApp;
    final binding = trigger == FormTriggerPoint.manualOnly
        ? const <FormTriggerBinding>[]
        : <FormTriggerBinding>[
            FormTriggerBinding(targetApp: app, triggerKey: trigger.value),
          ];
    switch (trigger) {
      case FormTriggerPoint.patientSignupOnboarding:
      case FormTriggerPoint.patientPreFaceScan:
      case FormTriggerPoint.patientPreAiSimulation:
        return FormDeliveryPolicy(
          triggerPoint: trigger,
          targetApp: app,
          triggers: binding,
          scope: FormSigningScope.patientGlobal,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.patientPreBooking:
        return FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.patientPreBooking,
          targetApp: app,
          triggers: binding,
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
          targetApp: app,
          triggers: binding,
          scope: FormSigningScope.perAppointment,
          frequency: FormSigningFrequency.everyOccurrence,
          resignOnVersionBump: true,
          isBlocking: trigger != FormTriggerPoint.appointmentPostTreatment,
        );
      case FormTriggerPoint.clinicOnboardingCompliance:
        return FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.clinicOnboardingCompliance,
          targetApp: app,
          triggers: binding,
          scope: FormSigningScope.perClinic,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.providerOnboarding:
        return FormDeliveryPolicy(
          triggerPoint: FormTriggerPoint.providerOnboarding,
          targetApp: app,
          triggers: binding,
          scope: FormSigningScope.perProvider,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.adminClinicApproval:
      case FormTriggerPoint.adminInternalAudit:
        return FormDeliveryPolicy(
          triggerPoint: trigger,
          targetApp: app,
          triggers: binding,
          scope: FormSigningScope.perClinic,
          frequency: FormSigningFrequency.oncePerVersion,
          resignOnVersionBump: true,
          isBlocking: true,
        );
      case FormTriggerPoint.manualOnly:
        return FormDeliveryPolicy(targetApp: app);
    }
  }

  factory FormDeliveryPolicy.recommendedForTriggerDefinition(
    FormTriggerDefinition def,
  ) {
    final normalizedKey = def.triggerKey.trim().toLowerCase();
    final knownEnum = FormTriggerPoint.tryFromString(normalizedKey);
    if (knownEnum != null) {
      return FormDeliveryPolicy.recommendedForTrigger(
        knownEnum,
        targetApp: def.targetApp,
      );
    }
    return FormDeliveryPolicy(
      triggerPoint: FormTriggerPoint.manualOnly,
      customTriggerKey: normalizedKey,
      targetApp: def.targetApp,
      triggers: <FormTriggerBinding>[
        FormTriggerBinding(targetApp: def.targetApp, triggerKey: normalizedKey),
      ],
      scope: def.defaultScope,
      frequency: def.defaultFrequency,
      validForDays: def.defaultFrequency == FormSigningFrequency.everyNDays
          ? 365
          : null,
      resignOnVersionBump:
          def.defaultFrequency != FormSigningFrequency.onceForever,
      isBlocking: def.isBlocking,
    );
  }

  factory FormDeliveryPolicy.fromJson(Map<String, dynamic> json) {
    final rawTrigger =
        (json['trigger_point'] as String? ??
                json['triggerPoint'] as String? ??
                '')
            .trim()
            .toLowerCase();
    final matchedEnum = FormTriggerPoint.tryFromString(rawTrigger);
    final customKey = (matchedEnum == null && rawTrigger.isNotEmpty)
        ? rawTrigger
        : null;
    final parsedTargetApp = FormTargetApp.tryFromString(
      json['target_app']?.toString() ?? json['targetApp']?.toString(),
    );

    // Parse multi-trigger array when present.
    final parsedTriggers = <FormTriggerBinding>[];
    final rawList = json['triggers'];
    if (rawList is List) {
      final seen = <String>{};
      for (final item in rawList) {
        if (item is Map) {
          final b = FormTriggerBinding.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (b.normalizedKey.isEmpty ||
              b.normalizedKey == FormTriggerPoint.manualOnly.value) {
            continue;
          }
          final key = '${b.targetApp.value}::${b.normalizedKey}';
          if (seen.add(key)) {
            parsedTriggers.add(b);
          }
        }
      }
    }

    // Backward-compatible fallback for single-trigger JSON payloads.
    if (parsedTriggers.isEmpty &&
        rawTrigger.isNotEmpty &&
        rawTrigger != FormTriggerPoint.manualOnly.value) {
      parsedTriggers.add(
        FormTriggerBinding(
          targetApp: parsedTargetApp ?? inferTargetApp(rawTrigger),
          triggerKey: rawTrigger,
        ),
      );
    }

    final primaryKey = parsedTriggers.isNotEmpty
        ? parsedTriggers.first.normalizedKey
        : rawTrigger;
    final primaryEnum = FormTriggerPoint.tryFromString(primaryKey);
    final primaryCustom = (primaryEnum == null &&
            primaryKey.isNotEmpty &&
            primaryKey != FormTriggerPoint.manualOnly.value)
        ? primaryKey
        : customKey;
    final primaryApp = parsedTriggers.isNotEmpty
        ? parsedTriggers.first.targetApp
        : parsedTargetApp;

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
      triggerPoint: primaryEnum ?? FormTriggerPoint.manualOnly,
      customTriggerKey: primaryCustom,
      targetApp: primaryApp,
      triggers: List<FormTriggerBinding>.unmodifiable(parsedTriggers),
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

  /// Populated when the primary trigger uses a dynamic trigger key outside
  /// built-in [FormTriggerPoint] enum values.
  final String? customTriggerKey;

  /// Explicit primary target app surface (`patient_app`, `clinic_portal`,
  /// `provider_app`, `admin_portal`). Falls back to [inferTargetApp] when null.
  final FormTargetApp? targetApp;

  /// Multi-app, multi-trigger bindings (0 items = Manual Attachment Only).
  final List<FormTriggerBinding> triggers;

  final FormSigningScope scope;
  final FormSigningFrequency frequency;
  final int? validForDays;
  final bool resignOnVersionBump;
  final bool isBlocking;

  String get _legacySingleTriggerKey {
    final custom = customTriggerKey?.trim().toLowerCase() ?? '';
    return custom.isNotEmpty ? custom : triggerPoint.value;
  }

  /// Normalized, deduplicated list of active runtime trigger bindings across
  /// all target apps. Empty list means `manual_only`.
  List<FormTriggerBinding> get effectiveTriggers {
    if (triggers.isNotEmpty) {
      final result = <FormTriggerBinding>[];
      final seen = <String>{};
      for (final b in triggers) {
        final key = b.normalizedKey;
        if (key.isEmpty || key == FormTriggerPoint.manualOnly.value) continue;
        if (seen.add('${b.targetApp.value}::$key')) {
          result.add(FormTriggerBinding(targetApp: b.targetApp, triggerKey: key));
        }
      }
      return result;
    }
    final legacyKey = _legacySingleTriggerKey;
    if (legacyKey.isNotEmpty && legacyKey != FormTriggerPoint.manualOnly.value) {
      return <FormTriggerBinding>[
        FormTriggerBinding(
          targetApp: targetApp ?? inferTargetApp(legacyKey),
          triggerKey: legacyKey,
        ),
      ];
    }
    return const <FormTriggerBinding>[];
  }

  /// Canonical primary trigger key (1st binding or `manual_only`).
  String get effectiveTriggerKey {
    final list = effectiveTriggers;
    return list.isNotEmpty ? list.first.normalizedKey : FormTriggerPoint.manualOnly.value;
  }

  /// True when using a custom dynamic primary trigger key outside built-in enum values.
  bool get isCustomTrigger =>
      effectiveTriggers.isNotEmpty &&
      FormTriggerPoint.tryFromString(effectiveTriggerKey) == null;

  /// True when this form has at least one automatic runtime trigger binding.
  bool get isAutomaticTrigger => effectiveTriggers.isNotEmpty;

  /// Resolved primary target SkinSync app (1st binding's app).
  FormTargetApp get effectiveTargetApp {
    final list = effectiveTriggers;
    if (list.isNotEmpty) return list.first.targetApp;
    return targetApp ?? inferTargetApp(effectiveTriggerKey);
  }

  /// All distinct target apps configured on this form's triggers.
  List<FormTargetApp> get effectiveTargetApps {
    final apps = <FormTargetApp>[];
    for (final b in effectiveTriggers) {
      if (!apps.contains(b.targetApp)) apps.add(b.targetApp);
    }
    return apps;
  }

  /// Returns true if this policy is bound to [triggerKey] on [app].
  bool hasTrigger(FormTargetApp app, String triggerKey) {
    final normalized = triggerKey.trim().toLowerCase();
    return effectiveTriggers.any(
      (b) => b.targetApp == app && b.normalizedKey == normalized,
    );
  }

  /// Returns true if any binding matches [triggerKey] (across any app).
  bool matchesTriggerKey(String triggerKey) {
    final normalized = triggerKey.trim().toLowerCase();
    return effectiveTriggers.any((b) => b.normalizedKey == normalized);
  }

  /// Count of selected triggers targeting [app].
  int triggerCountForApp(FormTargetApp app) =>
      effectiveTriggers.where((b) => b.targetApp == app).length;

  /// Adds or removes [def] from [triggers], keeping primary fields synced.
  /// When adding the very first trigger onto a manual-only form, adopts the
  /// trigger's recommended default scope, frequency, and blocking behavior.
  FormDeliveryPolicy toggleTrigger(FormTriggerDefinition def) {
    final normalizedKey = def.triggerKey.trim().toLowerCase();
    if (normalizedKey.isEmpty ||
        normalizedKey == FormTriggerPoint.manualOnly.value) {
      return this;
    }
    final binding = FormTriggerBinding(
      targetApp: def.targetApp,
      triggerKey: normalizedKey,
    );
    final current = List<FormTriggerBinding>.from(effectiveTriggers);
    if (current.contains(binding)) {
      current.remove(binding);
      return withTriggers(current);
    }
    if (current.isEmpty) {
      return FormDeliveryPolicy.recommendedForTriggerDefinition(def);
    }
    current.add(binding);
    return withTriggers(current);
  }

  /// Removes a single [binding] from [triggers].
  FormDeliveryPolicy removeTrigger(FormTriggerBinding binding) {
    final next = effectiveTriggers.where((b) => b != binding).toList();
    return withTriggers(next);
  }

  /// Clears all runtime triggers (switches form to `manual_only`).
  FormDeliveryPolicy clearTriggers() => withTriggers(const <FormTriggerBinding>[]);

  /// Replaces the full trigger list while keeping primary `triggerPoint`,
  /// `customTriggerKey`, and `targetApp` synchronized.
  FormDeliveryPolicy withTriggers(List<FormTriggerBinding> nextTriggers) {
    final deduped = <FormTriggerBinding>[];
    final seen = <String>{};
    for (final b in nextTriggers) {
      final key = b.normalizedKey;
      if (key.isEmpty || key == FormTriggerPoint.manualOnly.value) continue;
      if (seen.add('${b.targetApp.value}::$key')) {
        deduped.add(FormTriggerBinding(targetApp: b.targetApp, triggerKey: key));
      }
    }

    if (deduped.isEmpty) {
      return copyWith(
        triggerPoint: FormTriggerPoint.manualOnly,
        clearCustomTriggerKey: true,
        clearTargetApp: true,
        triggers: const <FormTriggerBinding>[],
      );
    }

    final first = deduped.first;
    final knownEnum = FormTriggerPoint.tryFromString(first.normalizedKey);
    return copyWith(
      triggerPoint: knownEnum ?? FormTriggerPoint.manualOnly,
      customTriggerKey: knownEnum == null ? first.normalizedKey : null,
      clearCustomTriggerKey: knownEnum != null,
      targetApp: first.targetApp,
      triggers: List<FormTriggerBinding>.unmodifiable(deduped),
    );
  }

  /// Human-readable primary trigger label, resolving against [customTriggers].
  String displayTriggerLabel([
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
  ]) {
    final list = effectiveTriggers;
    if (list.isEmpty) return FormTriggerPoint.manualOnly.label;
    return list.first.displayLabel(customTriggers);
  }

  /// Compact primary badge label for table listings.
  String displayTriggerShortLabel([
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
  ]) {
    final list = effectiveTriggers;
    if (list.isEmpty) return FormTriggerPoint.manualOnly.shortLabel;
    return list.first.displayShortLabel(customTriggers);
  }

  /// Short scannable badge label for listing tables (e.g. `Pre-Face Scan • Per Version`).
  String get shortBadgeLabel {
    final freqLabel = frequency == FormSigningFrequency.everyNDays
        ? 'Every ${validForDays ?? 365}d'
        : frequency.shortLabel;
    final list = effectiveTriggers;
    if (list.length > 1) {
      return '${displayTriggerShortLabel()} +${list.length - 1} • $freqLabel';
    }
    return '${displayTriggerShortLabel()} • $freqLabel';
  }

  /// Plain-English summary shown in Form Builder, Configuration Dialog & tooltips.
  String plainEnglishSummaryWith([
    List<FormTriggerDefinition> customTriggers =
        const <FormTriggerDefinition>[],
  ]) {
    final active = effectiveTriggers;
    final String triggerSentence;
    if (active.isEmpty) {
      triggerSentence =
          'Manual attachment only — opened when explicitly linked to a treatment, appointment, or profile';
    } else if (active.length == 1) {
      final t = active.first;
      triggerSentence =
          'Opens automatically in ${t.targetApp.label} at "${t.displayLabel(customTriggers)}" [${t.normalizedKey}] (${isBlocking ? 'blocks until signed' : 'optional / non-blocking'})';
    } else {
      final joined = active
          .map(
            (t) =>
                '${t.targetApp.label}: "${t.displayLabel(customTriggers)}" [${t.normalizedKey}]',
          )
          .join('; ');
      triggerSentence =
          'Opens automatically at ${active.length} trigger points ($joined) (${isBlocking ? 'blocks until signed' : 'optional / non-blocking'})';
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
        frequencySentence = 'renews every $days days (${scope.shortLabel})';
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

  String get plainEnglishSummary => plainEnglishSummaryWith();

  /// Derives canonical `supported_contexts` values automatically across ALL
  /// configured [effectiveTriggers].
  List<String> get derivedContextValues {
    final active = effectiveTriggers;
    if (active.isEmpty) {
      return const <String>['patient', 'appointment', 'treatment_session'];
    }
    final contexts = <String>{};
    for (final binding in active) {
      final key = binding.normalizedKey;
      switch (key) {
        case 'patient_signup_onboarding':
          contexts.addAll(const <String>['patient', 'patient_onboarding']);
          continue;
        case 'patient_pre_face_scan':
        case 'patient_pre_ai_simulation':
          contexts.addAll(const <String>['patient', 'treatment_request']);
          continue;
        case 'patient_pre_booking':
        case 'appointment_pre_visit':
          contexts.addAll(const <String>['patient', 'appointment']);
          continue;
        case 'appointment_in_session':
          contexts.addAll(
            const <String>['appointment', 'treatment_session', 'provider'],
          );
          continue;
        case 'appointment_post_treatment':
          contexts.addAll(const <String>['patient', 'appointment', 'follow_up']);
          continue;
        case 'clinic_onboarding_compliance':
        case 'admin_clinic_approval':
        case 'admin_internal_audit':
          contexts.add('clinic');
          continue;
        case 'provider_onboarding':
          contexts.add('provider');
          continue;
      }
      switch (binding.targetApp) {
        case FormTargetApp.patientApp:
          contexts.addAll(
            const <String>['patient', 'appointment', 'treatment_session'],
          );
        case FormTargetApp.clinicPortal:
          contexts.addAll(const <String>['clinic', 'appointment']);
        case FormTargetApp.providerApp:
          contexts.addAll(const <String>['provider', 'treatment_session']);
        case FormTargetApp.adminPortal:
          contexts.add('clinic');
      }
    }
    return contexts.toList(growable: false);
  }

  Map<String, dynamic> toJson() {
    final active = effectiveTriggers;
    return <String, dynamic>{
      if (active.isNotEmpty) 'target_app': active.first.targetApp.value,
      'trigger_point': effectiveTriggerKey,
      'triggers': active.map((b) => b.toJson()).toList(growable: false),
      'scope': scope.value,
      'frequency': frequency.value,
      if (frequency == FormSigningFrequency.everyNDays)
        'valid_for_days': (validForDays != null && validForDays! > 0)
            ? validForDays
            : 365,
      'resign_on_version_bump': resignOnVersionBump,
      'is_blocking': isBlocking,
    };
  }

  FormDeliveryPolicy copyWith({
    FormTriggerPoint? triggerPoint,
    String? customTriggerKey,
    bool clearCustomTriggerKey = false,
    FormTargetApp? targetApp,
    bool clearTargetApp = false,
    List<FormTriggerBinding>? triggers,
    FormSigningScope? scope,
    FormSigningFrequency? frequency,
    int? validForDays,
    bool clearValidForDays = false,
    bool? resignOnVersionBump,
    bool? isBlocking,
  }) {
    final nextFreq = frequency ?? this.frequency;
    final nextCustom = clearCustomTriggerKey
        ? null
        : (customTriggerKey ?? this.customTriggerKey);
    return FormDeliveryPolicy(
      triggerPoint: triggerPoint ?? this.triggerPoint,
      customTriggerKey: nextCustom,
      targetApp: clearTargetApp ? null : (targetApp ?? this.targetApp),
      triggers: triggers ?? this.triggers,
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

  static bool _triggersEqual(
    List<FormTriggerBinding> a,
    List<FormTriggerBinding> b,
  ) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FormDeliveryPolicy &&
        _triggersEqual(other.effectiveTriggers, effectiveTriggers) &&
        other.scope == scope &&
        other.frequency == frequency &&
        other.validForDays == validForDays &&
        other.resignOnVersionBump == resignOnVersionBump &&
        other.isBlocking == isBlocking;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(effectiveTriggers),
    scope,
    frequency,
    validForDays,
    resignOnVersionBump,
    isBlocking,
  );
}
