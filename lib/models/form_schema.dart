import 'form_delivery_policy.dart';

/// Legacy fallback form categories
enum FormCategory {
  treatmentConsent('treatment_consent', 'Treatment Consent'),
  photographyMedia('photography_media', 'Photography & Media Consent'),
  telehealthConsent('telehealth_consent', 'Telehealth Consent'),
  patientForms('patient_forms', 'Patient Forms'),
  patientIntake('patient_intake', 'Patient Intake Form'),
  privacyHipaa('privacy_hipaa', 'Privacy & HIPAA'),
  otherCompliance('other_compliance', 'Other Compliance Forms');

  const FormCategory(this.value, this.label);

  final String value;
  final String label;

  static FormCategory fromString(String? val) {
    if (val == null) {
      return FormCategory.treatmentConsent;
    }
    final lower = val.toLowerCase().trim();
    return FormCategory.values.firstWhere(
      (e) => e.value == lower || e.name.toLowerCase() == lower,
      orElse: () {
        if (lower.contains('patient') ||
            lower.contains('intake') ||
            lower.contains('history')) {
          return FormCategory.patientForms;
        } else if (lower.contains('privacy') || lower.contains('hipaa')) {
          return FormCategory.privacyHipaa;
        } else if (lower.contains('photo') || lower.contains('media')) {
          return FormCategory.photographyMedia;
        } else if (lower.contains('telehealth')) {
          return FormCategory.telehealthConsent;
        } else if (lower.contains('compliance')) {
          return FormCategory.otherCompliance;
        }
        return FormCategory.treatmentConsent;
      },
    );
  }
}

/// Lifecycle status for form definitions
enum FormStatus {
  draft('draft', 'Draft'),
  published('published', 'Published'),
  archived('archived', 'Archived');

  const FormStatus(this.value, this.label);

  final String value;
  final String label;

  static FormStatus fromString(String? val) {
    final v = val?.toLowerCase().trim();
    if (v == 'active') {
      return FormStatus.published;
    }
    return FormStatus.values.firstWhere(
      (e) => e.value == v || e.name == v,
      orElse: () => FormStatus.draft,
    );
  }
}

/// Supported workflow contexts for a Form Template
enum FormContextType {
  patient('patient', 'Patient'),
  clinic('clinic', 'Clinic'),
  provider('provider', 'Provider'),
  appointment('appointment', 'Appointment'),
  treatmentRequest('treatment_request', 'Treatment Request'),
  treatmentPlan('treatment_plan', 'Treatment Plan'),
  treatmentSession('treatment_session', 'Treatment Session'),
  patientOnboarding('patient_onboarding', 'Patient Onboarding'),
  followUp('follow_up', 'Follow-Up');

  const FormContextType(this.value, this.label);

  final String value;
  final String label;

  /// Explicit placement label shown inside Form Builder settings.
  String get placementLabel {
    switch (this) {
      case FormContextType.patient:
        return 'Patient Profile';
      case FormContextType.patientOnboarding:
        return 'Patient Onboarding';
      case FormContextType.clinic:
        return 'Clinic Profile';
      case FormContextType.provider:
        return 'Provider Profile';
      case FormContextType.appointment:
        return 'Appointment';
      case FormContextType.treatmentRequest:
        return 'Treatment Request';
      case FormContextType.treatmentPlan:
        return 'Treatment Plan';
      case FormContextType.treatmentSession:
        return 'Treatment Session';
      case FormContextType.followUp:
        return 'Follow-Up';
    }
  }

  /// Concise badge label for compact form listing tables and cards.
  String get shortLabel {
    switch (this) {
      case FormContextType.patient:
        return 'Patient Profile';
      case FormContextType.patientOnboarding:
        return 'Onboarding';
      case FormContextType.clinic:
        return 'Clinic';
      case FormContextType.provider:
        return 'Provider';
      case FormContextType.appointment:
        return 'Appointment';
      case FormContextType.treatmentRequest:
        return 'Treatment Req.';
      case FormContextType.treatmentPlan:
        return 'Treatment Plan';
      case FormContextType.treatmentSession:
        return 'Session';
      case FormContextType.followUp:
        return 'Follow-Up';
    }
  }

  /// Whether this context belongs to Profile / Account level rather than
  /// Appointment / Treatment clinical execution.
  bool get isProfileLevel {
    switch (this) {
      case FormContextType.patient:
      case FormContextType.patientOnboarding:
      case FormContextType.clinic:
      case FormContextType.provider:
        return true;
      case FormContextType.appointment:
      case FormContextType.treatmentRequest:
      case FormContextType.treatmentPlan:
      case FormContextType.treatmentSession:
      case FormContextType.followUp:
        return false;
    }
  }

  static FormContextType fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return FormContextType.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormContextType.patient,
    );
  }
}

/// Role-based audience for field & section visibility and edit permissions
enum FormAudienceRole {
  patient('patient', 'Patient', 'skinsync_ai'),
  provider('provider', 'Provider / Practitioner', 'skinsync_clinic'),
  clinicStaff('clinic_staff', 'Clinic Staff', 'skinsync_clinic_portal'),
  clinicAdmin('clinic_admin', 'Clinic Admin', 'skinsync_clinic_portal'),
  superAdmin('super_admin', 'Super Admin', 'skinsync_admin');

  const FormAudienceRole(this.value, this.label, this.appTarget);

  final String value;
  final String label;
  final String appTarget;

  static FormAudienceRole fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return FormAudienceRole.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormAudienceRole.patient,
    );
  }
}

/// Controlled Data Binding Namespaces
enum FormBindingNamespace {
  patient('patient', 'Patient Entity (patient.*)'),
  clinic('clinic', 'Clinic Entity (clinic.*)'),
  provider('provider', 'Provider / Practitioner (provider.* / doctor.*)'),
  appointment('appointment', 'Appointment Entity (appointment.*)'),
  treatmentRequest(
    'treatment_request',
    'Treatment Request (treatment_request.*)',
  ),
  treatmentPlan('treatment_plan', 'Treatment Plan / Quote (treatment_plan.*)'),
  treatment('treatment', 'Treatment Catalog & Session (treatment.*)'),
  product('product', 'Product, Material & Inventory (product.*)'),
  clinical('clinical', 'Clinical / Medical Record (clinical.*)'),
  form('form', 'Form / Document Metadata (form.* / document.*)'),
  custom('custom', 'Custom Template Field (custom.*)');

  const FormBindingNamespace(this.prefix, this.label);

  final String prefix;
  final String label;

  static FormBindingNamespace fromKey(String? key) {
    if (key == null || !key.contains('.')) {
      return FormBindingNamespace.custom;
    }
    final prefix = key.split('.').first.toLowerCase().trim();
    if (prefix == 'doctor') {
      return FormBindingNamespace.provider;
    }
    if (prefix == 'document' || prefix == 'payment') {
      return FormBindingNamespace.form;
    }
    return FormBindingNamespace.values.firstWhere(
      (e) => e.prefix == prefix || e.name.toLowerCase() == prefix,
      orElse: () => FormBindingNamespace.custom,
    );
  }
}

/// Data Binding resolution modes
enum FormBindingMode {
  autoPopulate(
    'auto_populate',
    'Auto-Populate',
    'Fetch existing data and populate the field.',
  ),
  readOnly(
    'read_only',
    'Read-Only',
    'Display existing data without allowing user modification.',
  ),
  editable(
    'editable',
    'Editable',
    'Fetch existing data and allow user modification.',
  ),
  writeBack(
    'write_back',
    'Write-Back',
    'Save entered value back to the mapped entity field when supported.',
  ),
  contextBased(
    'context_based',
    'Context-Based',
    'Resolve dynamically from active appointment/treatment/patient context.',
  ),
  customMapping(
    'custom_mapping',
    'Custom Mapping',
    'Map field to a configured backend entity property.',
  );

  const FormBindingMode(this.value, this.label, this.description);

  final String value;
  final String label;
  final String description;

  static FormBindingMode fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return FormBindingMode.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormBindingMode.autoPopulate,
    );
  }
}

/// Authorized signer role for electronic signatures and initials in MedSpa forms
enum FormSignerRole {
  patient('patient', 'Patient', 'Patient'),
  provider('provider', 'Provider / Practitioner', 'Provider'),
  clinicWitness('clinic_witness', 'Clinic Witness / Staff', 'Clinic Staff'),
  skinsyncAdmin(
    'skinsync_admin',
    'SkinSync Admin / Representative',
    'SkinSync Admin',
  ),
  guardian('guardian', 'Parent / Legal Guardian', 'Guardian');

  const FormSignerRole(this.value, this.label, this.shortLabel);

  final String value;
  final String label;
  final String shortLabel;

  /// Whether this signer role is automatically pre-signed by the SkinSync
  /// platform using the fixed authorized representative credentials
  /// (`Yasser Almanaseer` / `HIPAA Compliance Officer`) and therefore never
  /// requires manual interactive counter-signing.
  bool get isAutoSignedByDefault => this == FormSignerRole.skinsyncAdmin;

  /// Primary host app audience role that is authorized to capture this signature.
  FormAudienceRole get primaryAudienceRole {
    switch (this) {
      case FormSignerRole.patient:
      case FormSignerRole.guardian:
        return FormAudienceRole.patient;
      case FormSignerRole.provider:
        return FormAudienceRole.provider;
      case FormSignerRole.clinicWitness:
        return FormAudienceRole.clinicStaff;
      case FormSignerRole.skinsyncAdmin:
        return FormAudienceRole.superAdmin;
    }
  }

  /// Returns `true` when [audienceRole] is authorized to sign for this signer role.
  bool matchesAudienceRole(FormAudienceRole audienceRole) {
    switch (this) {
      case FormSignerRole.patient:
      case FormSignerRole.guardian:
        return audienceRole == FormAudienceRole.patient;
      case FormSignerRole.provider:
        return audienceRole == FormAudienceRole.provider;
      case FormSignerRole.clinicWitness:
        return audienceRole == FormAudienceRole.clinicStaff ||
            audienceRole == FormAudienceRole.clinicAdmin;
      case FormSignerRole.skinsyncAdmin:
        return audienceRole == FormAudienceRole.superAdmin;
    }
  }

  static FormSignerRole? tryFromString(String? val) {
    if (val == null || val.trim().isEmpty) return null;
    final v = val.toLowerCase().trim().replaceAll('-', '_').replaceAll(' ', '_');
    switch (v) {
      case 'patient':
        return FormSignerRole.patient;
      case 'guardian':
      case 'parent':
      case 'legal_guardian':
      case 'representative':
        return FormSignerRole.guardian;
      case 'provider':
      case 'practitioner':
      case 'doctor':
      case 'clinician':
        return FormSignerRole.provider;
      case 'clinic_witness':
      case 'clinic':
      case 'clinic_staff':
      case 'clinic_admin':
      case 'clinic_owner':
      case 'staff':
      case 'witness':
        return FormSignerRole.clinicWitness;
      case 'skinsync_admin':
      case 'super_admin':
      case 'admin':
      case 'skinsync':
      case 'skinsync_rep':
      case 'platform_admin':
        return FormSignerRole.skinsyncAdmin;
      default:
        for (final role in FormSignerRole.values) {
          if (role.value == v || role.name.toLowerCase() == v) {
            return role;
          }
        }
        return null;
    }
  }

  static FormSignerRole fromString(String? val) {
    return tryFromString(val) ?? FormSignerRole.patient;
  }
}

/// Execution order for multi-party signature workflows
enum FormSigningOrder {
  sequential(
    'sequential',
    'Sequential (In Order)',
    'Each required signer signs in order (e.g. Patient -> Provider -> Clinic Staff).',
  ),
  anyOrder(
    'any_order',
    'Any Order (Parallel)',
    'Required signers may sign in any order; form locks once all have signed.',
  );

  const FormSigningOrder(this.value, this.label, this.description);

  final String value;
  final String label;
  final String description;

  static FormSigningOrder fromString(String? val) {
    final v = val?.toLowerCase().trim().replaceAll('-', '_');
    if (v == 'any_order' || v == 'parallel' || v == 'anyorder') {
      return FormSigningOrder.anyOrder;
    }
    return FormSigningOrder.sequential;
  }
}

/// Form-level multi-party signing, co-signature, and PDF lock policy.
///
/// Stored on [FormDefinitionModel] (`signing_policy`). Required signers are
/// automatically synchronized with the required signature widgets on the form
/// canvas so form configuration and rendered signature pads never drift apart.
class FormSigningPolicy {
  const FormSigningPolicy({
    this.requiredSigners = const <FormSignerRole>[],
    this.signingOrder = FormSigningOrder.sequential,
    this.lockOnAllRequiredSigned = true,
    this.lockSignerFieldsAfterSign = true,
  });

  factory FormSigningPolicy.fromJson(Map<String, dynamic> json) {
    final rawSigners =
        json['required_signers'] as List<dynamic>? ??
        json['requiredSigners'] as List<dynamic>?;
    final parsedSigners = <FormSignerRole>[];
    if (rawSigners != null) {
      for (final item in rawSigners) {
        final role = FormSignerRole.tryFromString(item?.toString());
        if (role != null && !parsedSigners.contains(role)) {
          parsedSigners.add(role);
        }
      }
    }

    return FormSigningPolicy(
      requiredSigners: parsedSigners,
      signingOrder: FormSigningOrder.fromString(
        json['signing_order'] as String? ?? json['signingOrder'] as String?,
      ),
      lockOnAllRequiredSigned:
          json['lock_on_all_required_signed'] as bool? ??
          json['lockOnAllRequiredSigned'] as bool? ??
          true,
      lockSignerFieldsAfterSign:
          json['lock_signer_fields_after_sign'] as bool? ??
          json['lockSignerFieldsAfterSign'] as bool? ??
          true,
    );
  }

  final List<FormSignerRole> requiredSigners;
  final FormSigningOrder signingOrder;
  final bool lockOnAllRequiredSigned;
  final bool lockSignerFieldsAfterSign;

  bool get isMultiParty => requiredSigners.length > 1;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'required_signers': requiredSigners.map((r) => r.value).toList(),
    'signing_order': signingOrder.value,
    'lock_on_all_required_signed': lockOnAllRequiredSigned,
    'lock_signer_fields_after_sign': lockSignerFieldsAfterSign,
  };

  FormSigningPolicy copyWith({
    List<FormSignerRole>? requiredSigners,
    FormSigningOrder? signingOrder,
    bool? lockOnAllRequiredSigned,
    bool? lockSignerFieldsAfterSign,
  }) {
    return FormSigningPolicy(
      requiredSigners: requiredSigners ?? this.requiredSigners,
      signingOrder: signingOrder ?? this.signingOrder,
      lockOnAllRequiredSigned:
          lockOnAllRequiredSigned ?? this.lockOnAllRequiredSigned,
      lockSignerFieldsAfterSign:
          lockSignerFieldsAfterSign ?? this.lockSignerFieldsAfterSign,
    );
  }
}

/// Configurable Catalog Data Source for Treatment, Area, and Product widgets
enum CatalogDataSource {
  masterCatalog(
    'master_catalog',
    'Master Treatment / Product Catalog',
    'Retrieve approved items from the Super Admin global master catalog.',
  ),
  clinicCatalog(
    'clinic_catalog',
    'Clinic-Specific Catalog',
    'Retrieve active treatments, products, and SKUs enabled for the clinic.',
  ),
  contextCatalog(
    'context_catalog',
    'Context-Specific (Appointment / Plan)',
    'Resolve items linked to the active Appointment, Request, or Session.',
  ),
  customApproved(
    'custom_approved',
    'Custom Approved Options',
    'Restrict selection to an admin-approved subset of catalog IDs.',
  );

  const CatalogDataSource(this.value, this.label, this.description);

  final String value;
  final String label;
  final String description;

  static CatalogDataSource fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return CatalogDataSource.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => CatalogDataSource.masterCatalog,
    );
  }
}

/// Pricing resolution source for Pricing & Financial widgets
enum PricingSourceType {
  masterCatalogPrice(
    'master_catalog_price',
    'Master Catalog Base Price',
  ),
  clinicCatalogPrice(
    'clinic_catalog_price',
    'Clinic Tier / Location Price',
  ),
  appointmentSessionPrice(
    'appointment_session_price',
    'Active Appointment / Treatment Plan Price',
  ),
  authorizedOverride(
    'authorized_override',
    'Provider / Clinic Admin Authorized Override',
  );

  const PricingSourceType(this.value, this.label);

  final String value;
  final String label;

  static PricingSourceType fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return PricingSourceType.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => PricingSourceType.clinicCatalogPrice,
    );
  }
}

/// Configuration object for Catalog, Area, Product/Inventory, Pricing & Quote Builder widgets
class CatalogWidgetConfig {
  const CatalogWidgetConfig({
    this.dataSource = CatalogDataSource.masterCatalog,
    this.pricingSource = PricingSourceType.clinicCatalogPrice,
    this.subMode = 'selector',
    this.categoryFilter,
    this.clinicContextFilter,
    this.treatmentFilter,
    this.productTypeFilter,
    this.isMultiSelect = false,
    this.searchEnabled = true,
    this.showName = true,
    this.showDescription = true,
    this.showPrice = true,
    this.showDuration = true,
    this.showDowntime = true,
    this.showImage = false,
    this.showSku = true,
    this.showAreas = true,
    this.showProductMaterial = true,
    this.showLotAndExpiry = true,
    this.showDiscount = true,
    this.showEstimatedSessions = true,
    this.currency = 'USD',
    this.taxPercentage = 0.0,
    this.maxDiscountPercent = 25.0,
    this.lockPriceForPatient = true,
    this.authorizeInventoryConsumption = false,
    this.defaultSelectedIds = const <String>[],
  });

  factory CatalogWidgetConfig.fromJson(Map<String, dynamic> json) {
    return CatalogWidgetConfig(
      dataSource: CatalogDataSource.fromString(
        json['data_source'] as String? ?? json['dataSource'] as String?,
      ),
      pricingSource: PricingSourceType.fromString(
        json['pricing_source'] as String? ?? json['pricingSource'] as String?,
      ),
      subMode:
          json['sub_mode'] as String? ?? json['subMode'] as String? ?? 'selector',
      categoryFilter:
          json['category_filter'] as String? ?? json['categoryFilter'] as String?,
      clinicContextFilter:
          json['clinic_context'] as String? ?? json['clinicContext'] as String?,
      treatmentFilter:
          json['treatment_filter'] as String? ??
          json['treatmentFilter'] as String?,
      productTypeFilter:
          json['product_type_filter'] as String? ??
          json['productTypeFilter'] as String?,
      isMultiSelect:
          json['is_multi_select'] as bool? ??
          json['isMultiSelect'] as bool? ??
          false,
      searchEnabled:
          json['search_enabled'] as bool? ??
          json['searchEnabled'] as bool? ??
          true,
      showName: json['show_name'] as bool? ?? true,
      showDescription: json['show_description'] as bool? ?? true,
      showPrice: json['show_price'] as bool? ?? true,
      showDuration: json['show_duration'] as bool? ?? true,
      showDowntime: json['show_downtime'] as bool? ?? true,
      showImage: json['show_image'] as bool? ?? false,
      showSku: json['show_sku'] as bool? ?? true,
      showAreas: json['show_areas'] as bool? ?? true,
      showProductMaterial: json['show_product_material'] as bool? ?? true,
      showLotAndExpiry: json['show_lot_and_expiry'] as bool? ?? true,
      showDiscount: json['show_discount'] as bool? ?? true,
      showEstimatedSessions: json['show_estimated_sessions'] as bool? ?? true,
      currency: json['currency'] as String? ?? 'USD',
      taxPercentage: (json['tax_percentage'] as num?)?.toDouble() ?? 0.0,
      maxDiscountPercent:
          (json['max_discount_percent'] as num?)?.toDouble() ?? 25.0,
      lockPriceForPatient: json['lock_price_for_patient'] as bool? ?? true,
      authorizeInventoryConsumption:
          json['authorize_inventory_consumption'] as bool? ?? false,
      defaultSelectedIds:
          (json['default_selected_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
    );
  }

  final CatalogDataSource dataSource;
  final PricingSourceType pricingSource;
  final String subMode;
  final String? categoryFilter;
  final String? clinicContextFilter;
  final String? treatmentFilter;
  final String? productTypeFilter;
  final bool isMultiSelect;
  final bool searchEnabled;
  final bool showName;
  final bool showDescription;
  final bool showPrice;
  final bool showDuration;
  final bool showDowntime;
  final bool showImage;
  final bool showSku;
  final bool showAreas;
  final bool showProductMaterial;
  final bool showLotAndExpiry;
  final bool showDiscount;
  final bool showEstimatedSessions;
  final String currency;
  final double taxPercentage;
  final double maxDiscountPercent;
  final bool lockPriceForPatient;
  final bool authorizeInventoryConsumption;
  final List<String> defaultSelectedIds;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'data_source': dataSource.value,
    'pricing_source': pricingSource.value,
    'sub_mode': subMode,
    if (categoryFilter != null && categoryFilter!.isNotEmpty)
      'category_filter': categoryFilter,
    if (clinicContextFilter != null && clinicContextFilter!.isNotEmpty)
      'clinic_context': clinicContextFilter,
    if (treatmentFilter != null && treatmentFilter!.isNotEmpty)
      'treatment_filter': treatmentFilter,
    if (productTypeFilter != null && productTypeFilter!.isNotEmpty)
      'product_type_filter': productTypeFilter,
    'is_multi_select': isMultiSelect,
    'search_enabled': searchEnabled,
    'show_name': showName,
    'show_description': showDescription,
    'show_price': showPrice,
    'show_duration': showDuration,
    'show_downtime': showDowntime,
    'show_image': showImage,
    'show_sku': showSku,
    'show_areas': showAreas,
    'show_product_material': showProductMaterial,
    'show_lot_and_expiry': showLotAndExpiry,
    'show_discount': showDiscount,
    'show_estimated_sessions': showEstimatedSessions,
    'currency': currency,
    'tax_percentage': taxPercentage,
    'max_discount_percent': maxDiscountPercent,
    'lock_price_for_patient': lockPriceForPatient,
    'authorize_inventory_consumption': authorizeInventoryConsumption,
    if (defaultSelectedIds.isNotEmpty)
      'default_selected_ids': defaultSelectedIds,
  };

  CatalogWidgetConfig copyWith({
    CatalogDataSource? dataSource,
    PricingSourceType? pricingSource,
    String? subMode,
    String? categoryFilter,
    String? clinicContextFilter,
    String? treatmentFilter,
    String? productTypeFilter,
    bool? isMultiSelect,
    bool? searchEnabled,
    bool? showName,
    bool? showDescription,
    bool? showPrice,
    bool? showDuration,
    bool? showDowntime,
    bool? showImage,
    bool? showSku,
    bool? showAreas,
    bool? showProductMaterial,
    bool? showLotAndExpiry,
    bool? showDiscount,
    bool? showEstimatedSessions,
    String? currency,
    double? taxPercentage,
    double? maxDiscountPercent,
    bool? lockPriceForPatient,
    bool? authorizeInventoryConsumption,
    List<String>? defaultSelectedIds,
    bool clearCategoryFilter = false,
    bool clearTreatmentFilter = false,
  }) {
    return CatalogWidgetConfig(
      dataSource: dataSource ?? this.dataSource,
      pricingSource: pricingSource ?? this.pricingSource,
      subMode: subMode ?? this.subMode,
      categoryFilter: clearCategoryFilter
          ? null
          : (categoryFilter ?? this.categoryFilter),
      clinicContextFilter: clinicContextFilter ?? this.clinicContextFilter,
      treatmentFilter: clearTreatmentFilter
          ? null
          : (treatmentFilter ?? this.treatmentFilter),
      productTypeFilter: productTypeFilter ?? this.productTypeFilter,
      isMultiSelect: isMultiSelect ?? this.isMultiSelect,
      searchEnabled: searchEnabled ?? this.searchEnabled,
      showName: showName ?? this.showName,
      showDescription: showDescription ?? this.showDescription,
      showPrice: showPrice ?? this.showPrice,
      showDuration: showDuration ?? this.showDuration,
      showDowntime: showDowntime ?? this.showDowntime,
      showImage: showImage ?? this.showImage,
      showSku: showSku ?? this.showSku,
      showAreas: showAreas ?? this.showAreas,
      showProductMaterial: showProductMaterial ?? this.showProductMaterial,
      showLotAndExpiry: showLotAndExpiry ?? this.showLotAndExpiry,
      showDiscount: showDiscount ?? this.showDiscount,
      showEstimatedSessions:
          showEstimatedSessions ?? this.showEstimatedSessions,
      currency: currency ?? this.currency,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      maxDiscountPercent: maxDiscountPercent ?? this.maxDiscountPercent,
      lockPriceForPatient: lockPriceForPatient ?? this.lockPriceForPatient,
      authorizeInventoryConsumption:
          authorizeInventoryConsumption ?? this.authorizeInventoryConsumption,
      defaultSelectedIds: defaultSelectedIds ?? this.defaultSelectedIds,
    );
  }
}

/// Structured line item for the Composite Treatment Plan / Quote Builder widget
class TreatmentPlanLineItemModel {
  const TreatmentPlanLineItemModel({
    required this.lineId,
    required this.treatmentId,
    required this.treatmentName,
    this.treatmentSku = '',
    this.categoryName = 'Aesthetic Treatment',
    this.areaIds = const <String>[],
    this.areaNames = const <String>[],
    this.productId,
    this.productName,
    this.productSku,
    this.lotNumber,
    this.expirationDate,
    this.quantity = 1,
    this.unit = 'Session',
    this.unitPrice = 45000,
    this.discountAmount = 0,
    this.estimatedSessions = 1,
    this.durationMinutes = 45,
    this.downtimeLevel = 'Level 1 — Mild (1–2 Days)',
    this.notes = '',
  });

  factory TreatmentPlanLineItemModel.fromJson(Map<String, dynamic> json) {
    return TreatmentPlanLineItemModel(
      lineId: json['line_id']?.toString() ?? 'line_1',
      treatmentId: json['treatment_id']?.toString() ?? 'TRT-101',
      treatmentName:
          json['treatment_name'] as String? ??
          'Botox Neurotoxin Facial Rejuvenation',
      treatmentSku: json['treatment_sku'] as String? ?? 'TRT-BTX-001',
      categoryName:
          json['category_name'] as String? ?? 'Injectables & Neurotoxins',
      areaIds:
          (json['area_ids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      areaNames:
          (json['area_names'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      productId: json['product_id']?.toString(),
      productName: json['product_name'] as String?,
      productSku: json['product_sku'] as String?,
      lotNumber: json['lot_number'] as String?,
      expirationDate: json['expiration_date'] as String?,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unit: json['unit'] as String? ?? 'Units',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 45000,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
      estimatedSessions: (json['estimated_sessions'] as num?)?.toInt() ?? 1,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 45,
      downtimeLevel:
          json['downtime_level'] as String? ?? 'Level 1 — Mild (1–2 Days)',
      notes: json['notes'] as String? ?? '',
    );
  }

  final String lineId;
  final String treatmentId;
  final String treatmentName;
  final String treatmentSku;
  final String categoryName;
  final List<String> areaIds;
  final List<String> areaNames;
  final String? productId;
  final String? productName;
  final String? productSku;
  final String? lotNumber;
  final String? expirationDate;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double discountAmount;
  final int estimatedSessions;
  final int durationMinutes;
  final String downtimeLevel;
  final String notes;

  double get grossTotal => quantity * unitPrice;

  double get lineTotal => (grossTotal - discountAmount).clamp(0, double.infinity);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'line_id': lineId,
    'treatment_id': treatmentId,
    'treatment_name': treatmentName,
    'treatment_sku': treatmentSku,
    'category_name': categoryName,
    'area_ids': areaIds,
    'area_names': areaNames,
    if (productId != null) 'product_id': productId,
    if (productName != null) 'product_name': productName,
    if (productSku != null) 'product_sku': productSku,
    if (lotNumber != null) 'lot_number': lotNumber,
    if (expirationDate != null) 'expiration_date': expirationDate,
    'quantity': quantity,
    'unit': unit,
    'unit_price': unitPrice,
    'discount_amount': discountAmount,
    'line_total': lineTotal,
    'estimated_sessions': estimatedSessions,
    'duration_minutes': durationMinutes,
    'downtime_level': downtimeLevel,
    'notes': notes,
  };

  TreatmentPlanLineItemModel copyWith({
    String? lineId,
    String? treatmentId,
    String? treatmentName,
    String? treatmentSku,
    String? categoryName,
    List<String>? areaIds,
    List<String>? areaNames,
    String? productId,
    String? productName,
    String? productSku,
    String? lotNumber,
    String? expirationDate,
    double? quantity,
    String? unit,
    double? unitPrice,
    double? discountAmount,
    int? estimatedSessions,
    int? durationMinutes,
    String? downtimeLevel,
    String? notes,
  }) {
    return TreatmentPlanLineItemModel(
      lineId: lineId ?? this.lineId,
      treatmentId: treatmentId ?? this.treatmentId,
      treatmentName: treatmentName ?? this.treatmentName,
      treatmentSku: treatmentSku ?? this.treatmentSku,
      categoryName: categoryName ?? this.categoryName,
      areaIds: areaIds ?? this.areaIds,
      areaNames: areaNames ?? this.areaNames,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productSku: productSku ?? this.productSku,
      lotNumber: lotNumber ?? this.lotNumber,
      expirationDate: expirationDate ?? this.expirationDate,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      discountAmount: discountAmount ?? this.discountAmount,
      estimatedSessions: estimatedSessions ?? this.estimatedSessions,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      downtimeLevel: downtimeLevel ?? this.downtimeLevel,
      notes: notes ?? this.notes,
    );
  }
}

/// Dynamic Field Types supported across SkinSync AI Apps
enum FormDynamicFieldType {
  shortText('short_text', 'Text Field'),
  longText('long_text', 'Text Area'),
  email('email', 'Email Field'),
  phone('phone', 'Phone Field'),
  date('date', 'Date Picker'),
  dateTime('date_time', 'Date & Time Picker'),
  time('time', 'Time Picker'),
  number('number', 'Number Field'),
  url('url', 'URL Field'),
  address('address', 'Address Widget'),
  singleSelect('single_select', 'Dropdown'),
  multiSelect('multi_select', 'Multi-Select Dropdown'),
  radioButton('radio_button', 'Radio Buttons'),
  singleCheckbox('single_checkbox', 'Consent Checkbox'),
  multiCheckbox('multi_checkbox', 'Checkboxes'),
  toggleSwitch('toggle_switch', 'Toggle Switch'),
  yesNo('yes_no', 'Yes/No Widget'),
  divider('divider', 'Divider'),
  sectionHeading('section_heading', 'Section Header'),
  instructionalText('instructional_text', 'Instructional Text'),
  alertBlock('alert_block', 'Information / Alert Block'),
  legalClause('legal_clause', 'Consent Paragraph / Legal Clause'),
  initials('initials', 'Initials Box'),
  patientProfile('patient_profile', 'Data-Bound Entity Field'),
  signature('signature', 'Electronic Signature'),
  fileUpload('file_upload', 'Photo / Document / Media Upload'),
  fitzpatrickScale('fitzpatrick_scale', 'Fitzpatrick Skin Type (I–VI)'),
  painComfortScale('pain_comfort_scale', 'Pain / Sensitivity Scale (0–10)'),
  vitalsGroup('vitals_group', 'Clinical Vitals Block'),
  anatomicalMapping('anatomical_mapping', 'Facial / Body Treatment Mapping'),
  repeatableList('repeatable_list', 'Repeatable Clinical / Medication List'),
  mediaInstruction('media_instruction', 'Image / Video / PDF Instruction'),
  appointmentTreatments(
    'appointment_treatments',
    'Appointment Treatments Summary',
  ),
  appointmentTreatmentsTable(
    'appointment_treatments_table',
    'Treatment & Pricing Breakdown Table',
  ),
  treatmentCatalogSelector(
    'treatment_catalog_selector',
    'Treatment Catalog Selector',
  ),
  treatmentDetailCard(
    'treatment_detail_card',
    'Treatment Detail & Comparison Card',
  ),
  treatmentAreaSelector(
    'treatment_area_selector',
    'Treatment Area & Anatomical Selector',
  ),
  productInventorySelector(
    'product_inventory_selector',
    'Product, Material & SKU Selector',
  ),
  productUsageRecord(
    'product_usage_record',
    'Product Lot, Expiry & Usage Record',
  ),
  pricingFinancialField(
    'pricing_financial_field',
    'Pricing & Financial Calculation Widget',
  ),
  paymentAuthorizationSummary(
    'payment_authorization_summary',
    'Payment Authorization Breakdown',
  ),
  treatmentPlanQuoteBuilder(
    'treatment_plan_quote_builder',
    'Treatment Plan / Quote Builder',
  ),
  dynamicDataTable(
    'dynamic_data_table',
    'Dynamic Data Table & Record Listing',
  ),
  policyDisclosureBlock(
    'policy_disclosure_block',
    'Versioned Policy Disclosure Block',
  ),
  attestationCheckboxes(
    'attestation_checkboxes',
    'Attestation & Consent Checkboxes',
  ),
  documentAccessCheck(
    'document_access_check',
    'E-SIGN Sample PDF Access Check',
  );

  const FormDynamicFieldType(this.value, this.label);

  final String value;
  final String label;

  static FormDynamicFieldType fromString(String? val) {
    final v = val?.toLowerCase().trim();
    switch (v) {
      case 'checkbox':
        return FormDynamicFieldType.singleCheckbox;
      case 'heading':
        return FormDynamicFieldType.sectionHeading;
      case 'decimal':
        return FormDynamicFieldType.number;
      case 'photo_gallery':
        return FormDynamicFieldType.fileUpload;
      case 'treatment_selector':
        return FormDynamicFieldType.treatmentCatalogSelector;
      case 'treatment_area':
        return FormDynamicFieldType.treatmentAreaSelector;
      case 'product_selector':
        return FormDynamicFieldType.productInventorySelector;
      case 'pricing_summary':
        return FormDynamicFieldType.pricingFinancialField;
      case 'payment_authorization':
      case 'payment_auth_summary':
        return FormDynamicFieldType.paymentAuthorizationSummary;
      case 'policy_disclosure':
      case 'cancellation_refund_policy':
        return FormDynamicFieldType.policyDisclosureBlock;
      case 'attestation':
      case 'financial_acknowledgment':
        return FormDynamicFieldType.attestationCheckboxes;
      case 'sample_pdf_access':
      case 'esign_access_check':
        return FormDynamicFieldType.documentAccessCheck;
      case 'dynamic_table':
        return FormDynamicFieldType.dynamicDataTable;
    }
    return FormDynamicFieldType.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => FormDynamicFieldType.shortText,
    );
  }

  bool get supportsOptions =>
      this == FormDynamicFieldType.singleSelect ||
      this == FormDynamicFieldType.multiSelect ||
      this == FormDynamicFieldType.radioButton ||
      this == FormDynamicFieldType.multiCheckbox ||
      this == FormDynamicFieldType.yesNo ||
      this == FormDynamicFieldType.anatomicalMapping ||
      this == FormDynamicFieldType.treatmentAreaSelector ||
      this == FormDynamicFieldType.attestationCheckboxes;

  bool get supportsContraindicationAlerts =>
      this == FormDynamicFieldType.yesNo ||
      this == FormDynamicFieldType.radioButton ||
      this == FormDynamicFieldType.singleSelect ||
      this == FormDynamicFieldType.multiSelect ||
      this == FormDynamicFieldType.multiCheckbox ||
      this == FormDynamicFieldType.singleCheckbox ||
      this == FormDynamicFieldType.toggleSwitch;

  bool get isCatalogOrFinancialWidget =>
      this == FormDynamicFieldType.treatmentCatalogSelector ||
      this == FormDynamicFieldType.treatmentDetailCard ||
      this == FormDynamicFieldType.treatmentAreaSelector ||
      this == FormDynamicFieldType.productInventorySelector ||
      this == FormDynamicFieldType.productUsageRecord ||
      this == FormDynamicFieldType.pricingFinancialField ||
      this == FormDynamicFieldType.paymentAuthorizationSummary ||
      this == FormDynamicFieldType.treatmentPlanQuoteBuilder ||
      this == FormDynamicFieldType.dynamicDataTable;

  bool get isDisplayOnlyLayout =>
      this == FormDynamicFieldType.divider ||
      this == FormDynamicFieldType.sectionHeading ||
      this == FormDynamicFieldType.instructionalText ||
      this == FormDynamicFieldType.alertBlock ||
      this == FormDynamicFieldType.mediaInstruction;
}

/// Explicit mapping keys across all 10 conceptual namespaces
enum PatientProfileKey {
  // 1. Patient Entity (patient.*)
  patientId('patient.id', 'Patient: Unique ID', 'Patient'),
  fullName('patient.full_name', 'Patient: Full Name', 'Patient'),
  firstName('patient.first_name', 'Patient: First Name', 'Patient'),
  middleName('patient.middle_name', 'Patient: Middle Name', 'Patient'),
  middleInitial('patient.middle_initial', 'Patient: Middle Initial', 'Patient'),
  lastName('patient.last_name', 'Patient: Last Name', 'Patient'),
  preferredName(
    'patient.preferred_name',
    'Patient: Preferred Name',
    'Patient',
  ),
  dateOfBirth('patient.date_of_birth', 'Patient: Date of Birth', 'Patient'),
  patientAge('patient.age', 'Patient: Age (Derived from DOB)', 'Patient'),
  patientGender('patient.gender', 'Patient: Gender', 'Patient'),
  email('patient.email', 'Patient: Email Address', 'Patient'),
  phoneNumber('patient.phone_number', 'Patient: Phone Number', 'Patient'),
  homePhone('patient.home_phone', 'Patient: Home Phone', 'Patient'),
  workPhone('patient.work_phone', 'Patient: Work Phone', 'Patient'),
  address('patient.address', 'Patient: Address', 'Patient'),
  streetAddress('patient.street_address', 'Patient: Street Address', 'Patient'),
  city('patient.city', 'Patient: City', 'Patient'),
  state('patient.state', 'Patient: State', 'Patient'),
  zip('patient.zip', 'Patient: ZIP / Postal Code', 'Patient'),
  preferredLanguage(
    'patient.preferred_language',
    'Patient: Preferred Language',
    'Patient',
  ),
  appointmentReminders(
    'patient.appointment_reminders',
    'Patient: Appointment Reminders',
    'Patient',
  ),
  title('patient.title', 'Patient: Title (Mr/Ms/Dr)', 'Patient'),
  location('patient.location', 'Patient: Location/City', 'Patient'),
  country('patient.country', 'Patient: Country', 'Patient'),
  patientEmergencyContact(
    'patient.emergency_contact',
    'Patient: Emergency Contact',
    'Patient',
  ),
  emergencyContactName(
    'patient.emergency_contact_name',
    'Patient: Emergency Contact Name',
    'Patient',
  ),
  emergencyContactRelationship(
    'patient.emergency_contact_relationship',
    'Patient: Emergency Contact Relationship',
    'Patient',
  ),
  emergencyContactPhone(
    'patient.emergency_contact_phone',
    'Patient: Emergency Contact Phone',
    'Patient',
  ),
  photoIdStatus(
    'patient.photo_id_status',
    'Patient: Photo ID Status (My Profile)',
    'Patient',
  ),
  insuranceCardStatus(
    'patient.insurance_card_status',
    'Patient: Insurance Card Status (My Profile)',
    'Patient',
  ),
  paymentPreference(
    'patient.payment_preference',
    'Patient: Payment Preference',
    'Patient',
  ),
  insuranceInsurer(
    'patient.insurance_insurer',
    'Patient: Insurance Insurer / Plan',
    'Patient',
  ),
  insuranceMemberId(
    'patient.insurance_member_id',
    'Patient: Insurance Member ID',
    'Patient',
  ),
  insuranceGroupNumber(
    'patient.insurance_group_number',
    'Patient: Insurance Group Number',
    'Patient',
  ),
  insurancePolicyholderName(
    'patient.insurance_policyholder_name',
    'Patient: Insurance Policyholder Name',
    'Patient',
  ),
  insurancePolicyholderDob(
    'patient.insurance_policyholder_dob',
    'Patient: Insurance Policyholder DOB',
    'Patient',
  ),
  insurancePolicyholderRelationship(
    'patient.insurance_policyholder_relationship',
    'Patient: Policyholder Relationship',
    'Patient',
  ),
  patientKnownAllergies(
    'patient.known_allergies',
    'Patient: Known Allergies',
    'Patient',
  ),

  // 2. Clinical & Medical Entity (clinical.*)
  clinicalMedicalHistory(
    'clinical.medical_history',
    'Clinical: Medical History Summary',
    'Clinical',
  ),
  clinicalAllergies('clinical.allergies', 'Clinical: Allergies', 'Clinical'),
  clinicalAllergiesEntries(
    'clinical.allergies_entries',
    'Clinical: Allergies & Sensitivities Table',
    'Clinical',
  ),
  clinicalMedications(
    'clinical.medications',
    'Clinical: Active Medications',
    'Clinical',
  ),
  clinicalMedicationsEntries(
    'clinical.medications_entries',
    'Clinical: Medications & Supplements Table',
    'Clinical',
  ),
  clinicalConditions(
    'clinical.conditions',
    'Clinical: Medical Conditions',
    'Clinical',
  ),
  clinicalConditionsEntries(
    'clinical.conditions_entries',
    'Clinical: Medical Conditions Table',
    'Clinical',
  ),
  clinicalPreviousSurgeries(
    'clinical.previous_surgeries',
    'Clinical: Previous Surgeries',
    'Clinical',
  ),
  clinicalSurgeriesTreatmentsEntries(
    'clinical.surgeries_treatments_entries',
    'Clinical: Surgeries & Previous Treatments Table',
    'Clinical',
  ),
  clinicalPregnancyNursing(
    'clinical.pregnancy_nursing',
    'Clinical: Pregnancy / Nursing Status',
    'Clinical',
  ),
  clinicalSkinType('clinical.skin_type', 'Clinical: Skin Type', 'Clinical'),
  clinicalFitzpatrick(
    'clinical.fitzpatrick_type',
    'Clinical: Fitzpatrick Phototype',
    'Clinical',
  ),
  clinicalSkinConcerns(
    'clinical.skin_concerns',
    'Clinical: Primary Skin Concerns',
    'Clinical',
  ),
  clinicalVitals('clinical.vitals', 'Clinical: Patient Vitals', 'Clinical'),
  clinicalDiagnosis(
    'clinical.diagnosis',
    'Clinical: Provider Diagnosis / Assessment',
    'Clinical',
  ),

  // 3. Provider / Practitioner Entity (provider.* & doctor.*)
  providerId('provider.id', 'Provider: Unique ID', 'Provider'),
  providerCredentials(
    'provider.credentials',
    'Provider: Role & Credentials',
    'Provider',
  ),
  doctorName('doctor.name', 'Provider: Full Name', 'Provider'),
  doctorRole('doctor.role', 'Provider: Clinical Role', 'Provider'),
  doctorLicenseNumber(
    'doctor.license_number',
    'Provider: Medical License / NPI',
    'Provider',
  ),
  doctorEmail('doctor.email', 'Provider: Email', 'Provider'),
  doctorPhone('doctor.phone', 'Provider: Phone Number', 'Provider'),
  doctorSpecialization(
    'doctor.specialization',
    'Provider: Specialization',
    'Provider',
  ),
  doctorQualifications(
    'doctor.qualifications',
    'Provider: Credentials & Qualifications',
    'Provider',
  ),
  doctorFee('doctor.consultation_fee', 'Provider: Consultation Fee', 'Provider'),

  // 4. Clinic Entity (clinic.*)
  clinicId('clinic.id', 'Clinic: Unique ID', 'Clinic'),
  clinicName('clinic.name', 'Clinic: Name', 'Clinic'),
  clinicRegistrationNumber(
    'clinic.registration_number',
    'Clinic: Registration / License No.',
    'Clinic',
  ),
  clinicEmail('clinic.email', 'Clinic: Email', 'Clinic'),
  clinicPhone('clinic.phone', 'Clinic: Contact Phone', 'Clinic'),
  clinicPrivacyOfficerPhone(
    'clinic.privacy_officer_phone',
    'Clinic: Privacy Officer Phone',
    'Clinic',
  ),
  clinicPrivacyOfficerEmail(
    'clinic.privacy_officer_email',
    'Clinic: Privacy Officer Email',
    'Clinic',
  ),
  clinicAddress('clinic.address', 'Clinic: Full Address', 'Clinic'),
  clinicPricingTier(
    'clinic.pricing',
    'Clinic: Active Pricing Catalog Tier',
    'Clinic',
  ),
  clinicCancellationRefundPolicy(
    'clinic.cancellation_refund_policy',
    'Clinic: Cancellation & Refund Policy',
    'Clinic',
  ),
  clinicPolicyVersion(
    'clinic.policy_version',
    'Clinic: Active Policy Version',
    'Clinic',
  ),
  clinicMediaWithdrawalContact(
    'clinic.media_withdrawal_contact',
    'Clinic: Written Media Withdrawal Contact',
    'Clinic',
  ),
  clinicAcceptedPaymentMethods(
    'clinic.accepted_payment_methods',
    'Clinic: Accepted Payment Methods',
    'Clinic',
  ),
  clinicBillingEmail(
    'clinic.billing_email',
    'Clinic: Billing & Refund Email',
    'Clinic',
  ),
  clinicProcessingFeeEnabled(
    'clinic.processing_fee_enabled',
    'Clinic: Processing Fee Enabled Flag',
    'Clinic',
  ),
  clinicProcessingFeeDisclosure(
    'clinic.processing_fee_disclosure',
    'Clinic: Optional Processing Fee Disclosure',
    'Clinic',
  ),
  clinicNoticeHours(
    'clinic.notice_hours',
    'Clinic: Free Change Notice Window (Hours)',
    'Clinic',
  ),
  clinicLateMinutes(
    'clinic.late_minutes',
    'Clinic: Late Arrival Grace Period (Minutes)',
    'Clinic',
  ),
  clinicChangeContact(
    'clinic.change_contact',
    'Clinic: Appointment Change Contact Instructions',
    'Clinic',
  ),
  clinicLateCancellationFeeDisplay(
    'clinic.late_cancellation_fee_display',
    'Clinic: Late Cancellation Fee Label',
    'Clinic',
  ),
  clinicNoShowFeeDisplay(
    'clinic.no_show_fee_display',
    'Clinic: Missed Appointment Fee Label',
    'Clinic',
  ),
  clinicLateArrivalRescheduleFeeDisplay(
    'clinic.late_arrival_reschedule_fee_display',
    'Clinic: Late Arrival Reschedule Fee Label',
    'Clinic',
  ),
  clinicAppointmentPolicyExceptionText(
    'clinic.appointment_policy_exception_text',
    'Clinic: Appointment Fee Exception & Review Text',
    'Clinic',
  ),
  clinicEsignSamplePdfUrl(
    'clinic.esign_sample_pdf_url',
    'Clinic: E-SIGN Sample PDF URL',
    'Clinic',
  ),
  clinicPlatformFeePercent(
    'clinic.platform_fee_percent',
    'Clinic: Platform Fee (%) per Transaction',
    'Clinic',
  ),
  clinicMonthlySubscriptionFee(
    'clinic.monthly_subscription_fee',
    'Clinic: Monthly Subscription Fee (\$)',
    'Clinic',
  ),

  // 5. Appointment Entity (appointment.*)
  appointmentId('appointment.id', 'Appointment: Unique ID', 'Appointment'),
  appointmentKey(
    'appointment.appointment_key',
    'Appointment: Reference Key',
    'Appointment',
  ),
  appointmentMode(
    'appointment.mode',
    'Appointment: Mode (In-Clinic / Telehealth)',
    'Appointment',
  ),
  appointmentType('appointment.type', 'Appointment: Type', 'Appointment'),
  appointmentStatus('appointment.status', 'Appointment: Status', 'Appointment'),
  appointmentDate('appointment.date', 'Appointment: Date', 'Appointment'),
  appointmentStartTime(
    'appointment.start_time',
    'Appointment: Start Time',
    'Appointment',
  ),
  appointmentEndTime(
    'appointment.end_time',
    'Appointment: End Time',
    'Appointment',
  ),
  appointmentCustomMessage(
    'appointment.custom_message',
    'Appointment: Custom Instructions',
    'Appointment',
  ),
  appointmentTreatments(
    'appointment.treatments',
    'Appointment: Linked Catalog Treatments',
    'Appointment',
  ),
  appointmentApprovedScopeVersion(
    'appointment.approved_scope_version',
    'Appointment: Approved Scope Version',
    'Appointment',
  ),
  appointmentPackageVersion(
    'appointment.package_version',
    'Appointment: Package Version',
    'Appointment',
  ),
  appointmentCompletedAt(
    'appointment.completed_at',
    'Appointment: Actual Completion Date & Time',
    'Appointment',
  ),
  appointmentTreatmentRecordId(
    'appointment.treatment_record_id',
    'Appointment: Finalized Treatment Record ID',
    'Appointment',
  ),
  appointmentPacketVersion(
    'appointment.packet_version',
    'Appointment: Post-Treatment Packet Version',
    'Appointment',
  ),
  appointmentAftercareInstructions(
    'appointment.aftercare_instructions',
    'Appointment: Delivered Aftercare Instructions',
    'Appointment',
  ),
  appointmentAftercareVersion(
    'appointment.aftercare_version',
    'Appointment: Aftercare Instruction Version',
    'Appointment',
  ),
  appointmentClinicPacketStatus(
    'appointment.clinic_packet_status',
    'Appointment: Clinic Packet Delivery Status',
    'Appointment',
  ),
  appointmentEhrUploadConfirmation(
    'appointment.ehr_upload_confirmation',
    'Appointment: External EHR Upload Confirmation',
    'Appointment',
  ),
  appointmentHealthUpdateVersion(
    'appointment.health_update_version',
    'Appointment: Health Update Version',
    'Appointment',
  ),
  appointmentHealthUpdateSubmittedAt(
    'appointment.health_update_submitted_at',
    'Appointment: Health Update Submitted Timestamp',
    'Appointment',
  ),
  appointmentScopeSummary(
    'appointment.scope_summary',
    'Appointment: Approved Treatment Scope Summary',
    'Appointment',
  ),
  appointmentConsentVersion(
    'appointment.consent_version',
    'Appointment: Signed Consent Version',
    'Appointment',
  ),
  appointmentScheduledAt(
    'appointment.scheduled_at',
    'Appointment: Scheduled Date & Time',
    'Appointment',
  ),
  appointmentTreatmentScopeDescription(
    'appointment.treatment_scope_description',
    'Appointment: Treatment Scope & Included Service Narrative',
    'Appointment',
  ),
  appointmentDisclosureBenefitsLimitations(
    'appointment.disclosure_benefits_limitations',
    'Appointment: Benefits & Limitations Disclosure',
    'Appointment',
  ),
  appointmentDisclosureRisksAlternatives(
    'appointment.disclosure_risks_alternatives',
    'Appointment: Risks & Alternatives Disclosure',
    'Appointment',
  ),
  appointmentDisclosurePatientSpecific(
    'appointment.disclosure_patient_specific',
    'Appointment: Patient-Specific Matters Disclosure',
    'Appointment',
  ),
  appointmentDisclosurePreparationAftercare(
    'appointment.disclosure_preparation_aftercare',
    'Appointment: Preparation & Aftercare Disclosure',
    'Appointment',
  ),
  appointmentMediaPreviewSummary(
    'appointment.media_preview_summary',
    'Appointment: Attached Media Preview ID & Description',
    'Appointment',
  ),
  appointmentMediaAuthorizationExpirationDate(
    'appointment.media_authorization_expiration_date',
    'Appointment: Media Authorization Expiration Date',
    'Appointment',
  ),
  appointmentMediaThirdPartyRemuneration(
    'appointment.media_third_party_remuneration',
    'Appointment: Media Third-Party Remuneration Disclosure',
    'Appointment',
  ),

  // 6. Treatment Catalog & Session (treatment.*)
  treatmentId('treatment.id', 'Treatment: Catalog ID', 'Treatment'),
  treatmentCategoryId(
    'treatment.category_id',
    'Treatment: Category ID',
    'Treatment',
  ),
  treatmentCategory(
    'treatment.category',
    'Treatment: Category Name',
    'Treatment',
  ),
  treatmentName('treatment.treatment_name', 'Treatment: Name', 'Treatment'),
  treatmentSku('treatment.sku', 'Treatment: Global SKU', 'Treatment'),
  treatmentDescription(
    'treatment.description',
    'Treatment: Clinical Description',
    'Treatment',
  ),
  treatmentPrice('treatment.price', 'Treatment: Catalog Price', 'Treatment'),
  treatmentDuration(
    'treatment.duration',
    'Treatment: Duration (Minutes)',
    'Treatment',
  ),
  treatmentAreas(
    'treatment.areas',
    'Treatment: Selected Anatomical Areas (IDs & SKUs)',
    'Treatment',
  ),
  sessionName('treatment.session_name', 'Treatment: Session Name', 'Treatment'),
  areaName('treatment.area_name', 'Treatment: Target Area Label', 'Treatment'),
  treatmentLotNumber(
    'treatment.lot_number',
    'Treatment: Product / Batch Lot No.',
    'Treatment',
  ),
  treatmentDosageUnits(
    'treatment.dosage_units',
    'Treatment: Dosage / Units',
    'Treatment',
  ),
  treatmentCost('treatment.treatment_cost', 'Treatment: Cost', 'Treatment'),
  treatmentDowntimeLevel(
    'treatment.downtime_level',
    'Treatment: Downtime Level',
    'Treatment',
  ),
  treatmentsSummary(
    'appointment.treatments_summary',
    'Appointment: Treatments & Pricing Breakdown',
    'Treatment',
  ),

  // 7. Products, Materials & Inventory (product.*)
  productId('product.id', 'Product: Catalog ID', 'Products & Inventory'),
  productName('product.name', 'Product: Name & Brand', 'Products & Inventory'),
  productSku('product.sku', 'Product: Global SKU', 'Products & Inventory'),
  productPrice(
    'product.price',
    'Product: Unit Billable Price',
    'Products & Inventory',
  ),
  productUnit(
    'product.unit',
    'Product: Unit (Units / mL / Syringe / Vial)',
    'Products & Inventory',
  ),
  productLotNumber(
    'product.lot_number',
    'Product: Batch / Lot Number',
    'Products & Inventory',
  ),
  productExpirationDate(
    'product.expiration_date',
    'Product: Expiration Date',
    'Products & Inventory',
  ),
  productQuantity(
    'product.quantity',
    'Product: Consumed / Planned Quantity',
    'Products & Inventory',
  ),

  // 8. Treatment Request & Composite Treatment Plan / Quote
  treatmentRequestDetails(
    'treatment_request.details',
    'Treatment Request: Requested Summary',
    'Treatment Plan & Quote',
  ),
  treatmentPlanDetails(
    'treatment_plan.details',
    'Treatment Plan: Prescribed Plan',
    'Treatment Plan & Quote',
  ),
  treatmentPlanItems(
    'treatment_plan.items',
    'Treatment Plan: Line Items (Treatments, Areas, Products, Pricing)',
    'Treatment Plan & Quote',
  ),
  treatmentPlanSubtotal(
    'treatment_plan.subtotal',
    'Treatment Plan: Subtotal',
    'Treatment Plan & Quote',
  ),
  treatmentPlanTotal(
    'treatment_plan.total',
    'Treatment Plan: Final Total',
    'Treatment Plan & Quote',
  ),

  // 9. Payment & Financials (payment.*)
  paymentType(
    'payment.payment_type',
    'Payment: Type (Cash/Card)',
    'Financials',
  ),
  paymentStatus(
    'payment.payment_status',
    'Payment: Status (Paid)',
    'Financials',
  ),
  amountPaid('payment.amount_paid', 'Payment: Amount Paid', 'Financials'),
  payable('payment.payable', 'Payment: Total Payable', 'Financials'),
  totalCharges('payment.total_charges', 'Payment: Total Charges', 'Financials'),
  remainingBalance(
    'payment.remaining_balance',
    'Payment: Remaining Balance',
    'Financials',
  ),
  discount('payment.discount', 'Payment: Discount', 'Financials'),
  paymentDepositCreditApplied(
    'payment.deposit_credit_applied',
    'Payment: Deposit / Credit Applied',
    'Financials',
  ),
  paymentConfirmedChargeAmount(
    'payment.confirmed_charge_amount',
    'Payment: Confirmed Charge Amount',
    'Financials',
  ),
  paymentMaxHoldAmount(
    'payment.max_hold_amount',
    'Payment: Maximum Authorization Hold',
    'Financials',
  ),
  paymentMethodSummary(
    'payment.method_summary',
    'Payment: Method Summary (Card / Last 4)',
    'Financials',
  ),
  paymentTiming(
    'payment.payment_timing',
    'Payment: Charge / Capture Timing',
    'Financials',
  ),
  paymentAuthorizationMode(
    'payment.authorization_mode',
    'Payment: Authorization Mode (Charge / Hold)',
    'Financials',
  ),

  // 10. Form & Document Metadata (form.* / document.*)
  documentEffectiveDate(
    'document.effective_date',
    'Document: Effective Date',
    'Document',
  ),
  documentSignedDate(
    'document.signed_date',
    'Document: Signed Timestamp',
    'Document',
  ),
  documentSignatureAudit(
    'document.signature_audit',
    'Document: E-Signature Audit Hash & IP',
    'Document',
  ),
  documentSignedPackageVersion(
    'document.signed_package_version',
    'Document: Signed Package Version',
    'Document',
  );

  const PatientProfileKey(this.key, this.label, this.group);

  final String key;
  final String label;
  final String group;

  static PatientProfileKey? fromKey(String? key) {
    if (key == null) {
      return null;
    }
    final lower = key.toLowerCase().trim();
    for (final candidate in PatientProfileKey.values) {
      if (candidate.key == lower ||
          candidate.key == key ||
          candidate.name.toLowerCase() == lower) {
        return candidate;
      }
    }
    return null;
  }

  static Map<String, List<PatientProfileKey>> get groupedKeys {
    final map = <String, List<PatientProfileKey>>{};
    for (final k in PatientProfileKey.values) {
      map.putIfAbsent(k.group, () => <PatientProfileKey>[]).add(k);
    }
    return map;
  }

  /// Returns sample value from Appointment / Entity / Catalog DTOs for preview evaluation
  String get sampleValue {
    switch (this) {
      case PatientProfileKey.patientId:
        return 'PAT-2026-0419';
      case PatientProfileKey.fullName:
        return 'Sarah Johnson';
      case PatientProfileKey.firstName:
        return 'Sarah';
      case PatientProfileKey.middleName:
        return 'Marie';
      case PatientProfileKey.middleInitial:
        return 'M';
      case PatientProfileKey.lastName:
        return 'Johnson';
      case PatientProfileKey.preferredName:
        return 'Sarah';
      case PatientProfileKey.dateOfBirth:
        return '1995-08-12';
      case PatientProfileKey.patientAge:
        return '31 Years';
      case PatientProfileKey.patientGender:
        return 'Female';
      case PatientProfileKey.email:
        return 'sarah.johnson@example.com';
      case PatientProfileKey.phoneNumber:
        return '+1 (555) 234-5678';
      case PatientProfileKey.homePhone:
        return '+1 (555) 234-0100';
      case PatientProfileKey.workPhone:
        return '+1 (555) 234-0200';
      case PatientProfileKey.address:
        return '742 Evergreen Terrace, Beverly Hills, CA 90210';
      case PatientProfileKey.streetAddress:
        return '200 Sample Lane, Apt 4';
      case PatientProfileKey.city:
        return 'Chicago';
      case PatientProfileKey.state:
        return 'IL';
      case PatientProfileKey.zip:
        return '60602';
      case PatientProfileKey.preferredLanguage:
        return 'English';
      case PatientProfileKey.appointmentReminders:
        return 'Text, Email';
      case PatientProfileKey.title:
        return 'Ms';
      case PatientProfileKey.location:
        return 'Beverly Hills, CA';
      case PatientProfileKey.country:
        return 'United States';
      case PatientProfileKey.patientEmergencyContact:
        return 'Michael Johnson (+1 555-987-6543)';
      case PatientProfileKey.emergencyContactName:
        return 'Michael Johnson';
      case PatientProfileKey.emergencyContactRelationship:
        return 'Spouse';
      case PatientProfileKey.emergencyContactPhone:
        return '+1 (555) 987-6543';
      case PatientProfileKey.photoIdStatus:
        return 'On file';
      case PatientProfileKey.insuranceCardStatus:
        return 'Both sides';
      case PatientProfileKey.paymentPreference:
        return 'Insurance';
      case PatientProfileKey.insuranceInsurer:
        return 'Blue Cross Blue Shield';
      case PatientProfileKey.insuranceMemberId:
        return 'XYZ987654321';
      case PatientProfileKey.insuranceGroupNumber:
        return 'GRP-44210';
      case PatientProfileKey.insurancePolicyholderName:
        return 'Sarah Johnson';
      case PatientProfileKey.insurancePolicyholderDob:
        return '08/12/1995';
      case PatientProfileKey.insurancePolicyholderRelationship:
        return 'Self';
      case PatientProfileKey.patientKnownAllergies:
        return 'No Known Drug or Latex Allergies';
      case PatientProfileKey.clinicalMedicalHistory:
        return 'No history of keloids, bleeding disorders, or autoimmune disease.';
      case PatientProfileKey.clinicalAllergies:
        return 'None reported (NKDA)';
      case PatientProfileKey.clinicalAllergiesEntries:
        return 'Lidocaine (mild redness, mild)';
      case PatientProfileKey.clinicalMedications:
        return 'Multivitamin daily';
      case PatientProfileKey.clinicalMedicationsEntries:
        return 'Daily Multivitamin (Supplement, 1 tab daily, Active)';
      case PatientProfileKey.clinicalConditions:
        return 'Mild dynamic glabellar & forehead rhytids';
      case PatientProfileKey.clinicalConditionsEntries:
        return 'Rosacea (Current, mild facial flushing since 2022)';
      case PatientProfileKey.clinicalPreviousSurgeries:
        return 'None';
      case PatientProfileKey.clinicalSurgeriesTreatmentsEntries:
        return 'Botox - Glabella (2025, no complications)';
      case PatientProfileKey.clinicalPregnancyNursing:
        return 'No';
      case PatientProfileKey.clinicalSkinType:
        return 'Combination / Normal';
      case PatientProfileKey.clinicalFitzpatrick:
        return 'Type II — Fair (Burns easily, tans minimally)';
      case PatientProfileKey.clinicalSkinConcerns:
        return 'Dynamic forehead lines, periorbital crow\'s feet';
      case PatientProfileKey.clinicalVitals:
        return 'BP: 118/76 mmHg • HR: 72 bpm • Temp: 98.4 °F';
      case PatientProfileKey.clinicalDiagnosis:
        return 'Glogau Type II Dynamic Facial Rhytids suitable for Neurotoxin';
      case PatientProfileKey.providerId:
        return 'PRV-2026-008';
      case PatientProfileKey.providerCredentials:
        return 'MD, Board-Certified Dermatologist';
      case PatientProfileKey.doctorName:
        return 'Dr. Jessica Taylor, M.D.';
      case PatientProfileKey.doctorRole:
        return 'Board-Certified Dermatologist';
      case PatientProfileKey.doctorLicenseNumber:
        return 'MD-CA-94820';
      case PatientProfileKey.doctorEmail:
        return 'dr.taylor@beverlyhillsmedspa.com';
      case PatientProfileKey.doctorPhone:
        return '+1 (555) 876-5432';
      case PatientProfileKey.doctorSpecialization:
        return 'Aesthetic Dermatology & Laser Surgery';
      case PatientProfileKey.doctorQualifications:
        return 'M.D., FAAD (Board-Certified Dermatologist)';
      case PatientProfileKey.doctorFee:
        return '\$150';
      case PatientProfileKey.clinicId:
        return 'CLN-BH-01';
      case PatientProfileKey.clinicName:
        return 'Beverly Hills Aesthetics & MedSpa';
      case PatientProfileKey.clinicRegistrationNumber:
        return 'MEDSPA-CA-2026';
      case PatientProfileKey.clinicEmail:
        return 'concierge@beverlyhillsmedspa.com';
      case PatientProfileKey.clinicPhone:
        return '+1 (555) 321-7654';
      case PatientProfileKey.clinicPrivacyOfficerPhone:
        return '(312) 555-0142';
      case PatientProfileKey.clinicPrivacyOfficerEmail:
        return 'privacy@beverlyhillsmedspa.com';
      case PatientProfileKey.clinicAddress:
        return '9454 Wilshire Blvd, Beverly Hills, CA 90212';
      case PatientProfileKey.clinicPricingTier:
        return 'Flagship Tier A (Beverly Hills)';
      case PatientProfileKey.clinicCancellationRefundPolicy:
        return 'Cancellations require 24 hours advance notice. Deposits are credited toward rescheduled appointments within 30 days.';
      case PatientProfileKey.clinicPolicyVersion:
        return 'Policy v1.0';
      case PatientProfileKey.clinicMediaWithdrawalContact:
        return 'privacy@skinsyncclinic.com | 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210';
      case PatientProfileKey.clinicAcceptedPaymentMethods:
        return 'credit and debit cards';
      case PatientProfileKey.clinicBillingEmail:
        return 'billing@skinsyncclinic.com';
      case PatientProfileKey.clinicProcessingFeeEnabled:
        return 'true';
      case PatientProfileKey.clinicProcessingFeeDisclosure:
        return 'A 2% processing fee applies to eligible credit card payments. When a fee applies, we will show the fee and the total before you approve payment.';
      case PatientProfileKey.clinicNoticeHours:
        return '24';
      case PatientProfileKey.clinicLateMinutes:
        return '15';
      case PatientProfileKey.clinicChangeContact:
        return 'Call or email the clinic using the contact details above. Please call if you will be late.';
      case PatientProfileKey.clinicLateCancellationFeeDisplay:
        return '\$100 fee may apply';
      case PatientProfileKey.clinicNoShowFeeDisplay:
        return '\$100 fee may apply';
      case PatientProfileKey.clinicLateArrivalRescheduleFeeDisplay:
        return '\$100 fee may apply';
      case PatientProfileKey.clinicAppointmentPolicyExceptionText:
        return 'If you arrive late and we can still see you, there is no late-arrival fee. If we initiate a schedule change, there is no fee. Call or email us to request a review, including after an illness or emergency.';
      case PatientProfileKey.clinicEsignSamplePdfUrl:
        return 'https://cdn.skinsyncai.com/samples/esign-sample-document.pdf';
      case PatientProfileKey.clinicPlatformFeePercent:
        return 'As agreed separately';
      case PatientProfileKey.clinicMonthlySubscriptionFee:
        return 'As agreed separately';
      case PatientProfileKey.appointmentId:
        return 'APT-2026-9876';
      case PatientProfileKey.appointmentKey:
        return 'APT-2026-9876';
      case PatientProfileKey.appointmentMode:
        return 'In-Clinic Procedure';
      case PatientProfileKey.appointmentType:
        return 'Aesthetic Treatment Session';
      case PatientProfileKey.appointmentStatus:
        return 'Confirmed';
      case PatientProfileKey.appointmentDate:
        return 'Nov 29, 2026';
      case PatientProfileKey.appointmentStartTime:
        return '11:00 AM';
      case PatientProfileKey.appointmentEndTime:
        return '11:45 AM';
      case PatientProfileKey.appointmentCustomMessage:
        return 'Please arrive 10 minutes early with clean, makeup-free skin.';
      case PatientProfileKey.appointmentTreatments:
        return 'Botox Neurotoxin Facial Rejuvenation (TRT-BTX-001)';
      case PatientProfileKey.appointmentApprovedScopeVersion:
        return 'v3';
      case PatientProfileKey.appointmentPackageVersion:
        return 'v3';
      case PatientProfileKey.appointmentCompletedAt:
        return 'Oct 24, 2026 2:15 PM';
      case PatientProfileKey.appointmentTreatmentRecordId:
        return 'TR-1042-v1';
      case PatientProfileKey.appointmentPacketVersion:
        return 'PKT-1042-v1';
      case PatientProfileKey.appointmentAftercareInstructions:
        return 'Avoid rubbing or massaging the treated area for 24 hours. Remain upright for 4 hours and avoid strenuous exercise today. Contact the clinic immediately if you experience unexpected swelling, vision changes, or signs of infection.';
      case PatientProfileKey.appointmentAftercareVersion:
        return 'Aftercare v1.1';
      case PatientProfileKey.appointmentClinicPacketStatus:
        return 'Notified > Downloaded > External EHR upload confirmed';
      case PatientProfileKey.appointmentEhrUploadConfirmation:
        return 'Dr. Alex Morgan / 2026-10-24 14:35 / EHR-REF-1042';
      case PatientProfileKey.appointmentHealthUpdateVersion:
        return 'HU-1042-v1';
      case PatientProfileKey.appointmentHealthUpdateSubmittedAt:
        return 'Oct 24, 2026 1:40 PM';
      case PatientProfileKey.appointmentScopeSummary:
        return 'Frown-line treatment using Botox Cosmetic, 20 units, at \$280.00';
      case PatientProfileKey.appointmentConsentVersion:
        return 'Consent v1.1';
      case PatientProfileKey.appointmentScheduledAt:
        return 'Nov 5, 2026 10:00 AM';
      case PatientProfileKey.appointmentTreatmentScopeDescription:
        return 'The proposed treatment is intended to temporarily improve the appearance of the selected facial lines. The included service is the treatment appointment and one follow-up assessment within 14 days. Additional injections are excluded unless separately approved.';
      case PatientProfileKey.appointmentDisclosureBenefitsLimitations:
        return 'Temporary softening of dynamic glabellar lines typically develops within 3-7 days, peaks around 14 days, and lasts approximately 3-4 months. Individual results vary and a particular outcome is not guaranteed.';
      case PatientProfileKey.appointmentDisclosureRisksAlternatives:
        return 'Material risks include bruising, swelling, redness, tenderness, headache, asymmetry, eyelid or brow ptosis, and rare allergic or distant spread reactions. Alternatives include no treatment, topical skincare, or alternative neuromodulators.';
      case PatientProfileKey.appointmentDisclosurePatientSpecific:
        return 'No contraindications identified during provider assessment; baseline facial symmetry and dosing plan reviewed with patient.';
      case PatientProfileKey.appointmentDisclosurePreparationAftercare:
        return 'Avoid blood-thinning supplements if cleared by your physician before treatment. Remain upright for 4 hours and avoid rubbing the treated area or strenuous exercise for 24 hours. Contact the clinic or seek urgent care for vision changes, breathing difficulty, or severe swelling.';
      case PatientProfileKey.appointmentMediaPreviewSummary:
        return 'PRV-2026-1042 - Before-and-after frown-line photo pair with neutral background, no caption identifiers';
      case PatientProfileKey.appointmentMediaAuthorizationExpirationDate:
        return 'November 29, 2028';
      case PatientProfileKey.appointmentMediaThirdPartyRemuneration:
        return 'None - The clinic receives no payment from any third party for this promotion.';
      case PatientProfileKey.treatmentId:
        return 'TRT-101';
      case PatientProfileKey.treatmentCategoryId:
        return 'CAT-INJ-01';
      case PatientProfileKey.treatmentCategory:
        return 'Injectables & Neurotoxins';
      case PatientProfileKey.treatmentName:
        return 'Botox Neurotoxin Facial Rejuvenation';
      case PatientProfileKey.treatmentSku:
        return 'TRT-BTX-001';
      case PatientProfileKey.treatmentDescription:
        return 'FDA-approved botulinum toxin type A rejuvenation for dynamic upper-face lines.';
      case PatientProfileKey.treatmentPrice:
        return '\$450';
      case PatientProfileKey.treatmentDuration:
        return '45 Mins';
      case PatientProfileKey.treatmentAreas:
        return 'AREA-FACE-FRN (Forehead / Frontalis), AREA-FACE-GLB (Glabella), AREA-FACE-CRW (Crow\'s Feet)';
      case PatientProfileKey.sessionName:
        return 'Session 1';
      case PatientProfileKey.areaName:
        return 'Forehead & Crow\'s Feet';
      case PatientProfileKey.treatmentLotNumber:
        return 'LOT-BTX-2026-C89 (Exp: 08/2027)';
      case PatientProfileKey.treatmentDosageUnits:
        return '36 Units';
      case PatientProfileKey.treatmentCost:
        return '\$450';
      case PatientProfileKey.treatmentDowntimeLevel:
        return 'Level 1 — Mild (1–2 Days)';
      case PatientProfileKey.treatmentsSummary:
        return 'Botox Neurotoxin (Session 1 — Forehead & Crow\'s Feet) — \$450 [Paid: \$405]';
      case PatientProfileKey.productId:
        return 'PRD-301';
      case PatientProfileKey.productName:
        return 'Botox Cosmetic (OnabotulinumtoxinA) 100U Vial — Allergan';
      case PatientProfileKey.productSku:
        return 'SKU-ALL-BTX-100U';
      case PatientProfileKey.productPrice:
        return '\$12.50 / Unit';
      case PatientProfileKey.productUnit:
        return 'Units';
      case PatientProfileKey.productLotNumber:
        return 'LOT-BTX-2026-C89';
      case PatientProfileKey.productExpirationDate:
        return '2027-08-31';
      case PatientProfileKey.productQuantity:
        return '36 Units';
      case PatientProfileKey.treatmentRequestDetails:
        return 'Requested upper-face neurotoxin smoothing for forehead & crow\'s feet.';
      case PatientProfileKey.treatmentPlanDetails:
        return '36 Units Botox Cosmetic across Frontalis, Glabella & Orbicularis Oculi.';
      case PatientProfileKey.treatmentPlanItems:
        return '1. Botox Neurotoxin (Forehead, Glabella, Crow\'s Feet) • 36 Units • \$450';
      case PatientProfileKey.treatmentPlanSubtotal:
        return '\$450';
      case PatientProfileKey.treatmentPlanTotal:
        return '\$405';
      case PatientProfileKey.paymentType:
        return 'Credit Card';
      case PatientProfileKey.paymentStatus:
        return 'Paid';
      case PatientProfileKey.amountPaid:
        return '\$280.00';
      case PatientProfileKey.payable:
        return '\$280.00';
      case PatientProfileKey.totalCharges:
        return '\$280.00';
      case PatientProfileKey.remainingBalance:
        return '\$0.00';
      case PatientProfileKey.discount:
        return '10%';
      case PatientProfileKey.paymentDepositCreditApplied:
        return '\$0.00';
      case PatientProfileKey.paymentConfirmedChargeAmount:
        return '\$280.00';
      case PatientProfileKey.paymentMaxHoldAmount:
        return '\$350.00';
      case PatientProfileKey.paymentMethodSummary:
        return 'Visa ending 4242';
      case PatientProfileKey.paymentTiming:
        return 'After provider confirms treatment and before treatment begins.';
      case PatientProfileKey.paymentAuthorizationMode:
        return 'charge';
      case PatientProfileKey.documentEffectiveDate:
        return 'November 29, 2026';
      case PatientProfileKey.documentSignedDate:
        return 'Nov 29, 2026 • 11:15 AM';
      case PatientProfileKey.documentSignatureAudit:
        return 'SHA256:9f86d081884c7d659a2feaa0c55ad015 • Verified E-Sign';
      case PatientProfileKey.documentSignedPackageVersion:
        return 'v3';
    }
  }
}

/// Payment authorization settlement mode (Direct Charge vs. Authorization Hold)
enum PaymentAuthorizationMode {
  charge('charge', 'Direct Charge'),
  hold('hold', 'Authorization Hold');

  const PaymentAuthorizationMode(this.value, this.label);

  final String value;
  final String label;

  static PaymentAuthorizationMode fromString(String? val) {
    final v = val?.toLowerCase().trim();
    return PaymentAuthorizationMode.values.firstWhere(
      (e) => e.value == v || e.name.toLowerCase() == v,
      orElse: () => PaymentAuthorizationMode.charge,
    );
  }
}

/// Reusable itemized row inside a Payment Authorization Breakdown table
class PaymentAuthorizationLineItem {
  const PaymentAuthorizationLineItem({
    required this.id,
    required this.label,
    this.calculation = '',
    this.amount = '',
  });

  factory PaymentAuthorizationLineItem.fromJson(Map<String, dynamic> json) {
    return PaymentAuthorizationLineItem(
      id: json['id']?.toString() ?? 'item_1',
      label: json['label'] as String? ?? json['item'] as String? ?? '',
      calculation: json['calculation'] as String? ?? '',
      amount: json['amount']?.toString() ?? '',
    );
  }

  final String id;
  final String label;
  final String calculation;
  final String amount;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'label': label,
    'calculation': calculation,
    'amount': amount,
  };

  PaymentAuthorizationLineItem copyWith({
    String? id,
    String? label,
    String? calculation,
    String? amount,
  }) {
    return PaymentAuthorizationLineItem(
      id: id ?? this.id,
      label: label ?? this.label,
      calculation: calculation ?? this.calculation,
      amount: amount ?? this.amount,
    );
  }
}

/// Reusable configuration for the Payment Authorization Breakdown widget.
/// Supports both Direct Charge mode and Optional Authorization Hold mode without
/// showing charge language when the processor is only placing a hold.
class PaymentAuthorizationConfig {
  const PaymentAuthorizationConfig({
    this.mode = PaymentAuthorizationMode.charge,
    this.currency = 'USD',
    this.itemColumnHeader = 'Item',
    this.calculationColumnHeader = 'Calculation',
    this.amountColumnHeader = 'Amount',
    this.lineItems = const <PaymentAuthorizationLineItem>[],
    this.showDepositCreditRow = true,
    this.depositCreditLabel = 'Deposit / credit applied',
    this.depositCreditNote = 'None',
    this.depositCreditAmount = '{{payment.deposit_credit_applied}}',
    this.confirmedChargeLabel = 'Confirmed amount to charge',
    this.confirmedChargeTimingNote = 'Before treatment',
    this.confirmedChargeAmount = '{{payment.confirmed_charge_amount}}',
    this.maxHoldLabel = 'Maximum authorization hold',
    this.maxHoldAmount = '{{payment.max_hold_amount}}',
    this.actualChargeCalculationText =
        'Actual charge is calculated from confirmed delivered units/items and will not exceed the maximum hold.',
    this.captureTimingText =
        'Final capture occurs after provider confirmation of completed treatment.',
    this.releaseExplanationText =
        'Any unused authorization hold amount is automatically released according to your card issuer timeline.',
    this.showPaymentMethod = true,
    this.paymentMethodLabel = 'Payment method',
    this.paymentMethodTemplate = '{{payment.method_summary}}',
    this.showPaymentTiming = true,
    this.paymentTimingLabel = 'Payment timing',
    this.paymentTimingTemplate = '{{payment.payment_timing}}',
    this.lockForPatient = true,
  });

  factory PaymentAuthorizationConfig.fromJson(Map<String, dynamic> json) {
    final rawItems =
        (json['line_items'] ?? json['lineItems']) as List<dynamic>?;
    return PaymentAuthorizationConfig(
      mode: PaymentAuthorizationMode.fromString(json['mode'] as String?),
      currency: json['currency'] as String? ?? 'USD',
      itemColumnHeader:
          json['item_column_header'] as String? ??
          json['itemColumnHeader'] as String? ??
          'Item',
      calculationColumnHeader:
          json['calculation_column_header'] as String? ??
          json['calculationColumnHeader'] as String? ??
          'Calculation',
      amountColumnHeader:
          json['amount_column_header'] as String? ??
          json['amountColumnHeader'] as String? ??
          'Amount',
      lineItems:
          rawItems
              ?.whereType<Map<String, dynamic>>()
              .map(PaymentAuthorizationLineItem.fromJson)
              .toList() ??
          const <PaymentAuthorizationLineItem>[],
      showDepositCreditRow:
          json['show_deposit_credit_row'] as bool? ??
          json['showDepositCreditRow'] as bool? ??
          true,
      depositCreditLabel:
          json['deposit_credit_label'] as String? ??
          json['depositCreditLabel'] as String? ??
          'Deposit / credit applied',
      depositCreditNote:
          json['deposit_credit_note'] as String? ??
          json['depositCreditNote'] as String? ??
          'None',
      depositCreditAmount:
          json['deposit_credit_amount'] as String? ??
          json['depositCreditAmount'] as String? ??
          '{{payment.deposit_credit_applied}}',
      confirmedChargeLabel:
          json['confirmed_charge_label'] as String? ??
          json['confirmedChargeLabel'] as String? ??
          'Confirmed amount to charge',
      confirmedChargeTimingNote:
          json['confirmed_charge_timing_note'] as String? ??
          json['confirmedChargeTimingNote'] as String? ??
          'Before treatment',
      confirmedChargeAmount:
          json['confirmed_charge_amount'] as String? ??
          json['confirmedChargeAmount'] as String? ??
          '{{payment.confirmed_charge_amount}}',
      maxHoldLabel:
          json['max_hold_label'] as String? ??
          json['maxHoldLabel'] as String? ??
          'Maximum authorization hold',
      maxHoldAmount:
          json['max_hold_amount'] as String? ??
          json['maxHoldAmount'] as String? ??
          '{{payment.max_hold_amount}}',
      actualChargeCalculationText:
          json['actual_charge_calculation_text'] as String? ??
          json['actualChargeCalculationText'] as String? ??
          'Actual charge is calculated from confirmed delivered units/items and will not exceed the maximum hold.',
      captureTimingText:
          json['capture_timing_text'] as String? ??
          json['captureTimingText'] as String? ??
          'Final capture occurs after provider confirmation of completed treatment.',
      releaseExplanationText:
          json['release_explanation_text'] as String? ??
          json['releaseExplanationText'] as String? ??
          'Any unused authorization hold amount is automatically released according to your card issuer timeline.',
      showPaymentMethod:
          json['show_payment_method'] as bool? ??
          json['showPaymentMethod'] as bool? ??
          true,
      paymentMethodLabel:
          json['payment_method_label'] as String? ??
          json['paymentMethodLabel'] as String? ??
          'Payment method',
      paymentMethodTemplate:
          json['payment_method_template'] as String? ??
          json['paymentMethodTemplate'] as String? ??
          '{{payment.method_summary}}',
      showPaymentTiming:
          json['show_payment_timing'] as bool? ??
          json['showPaymentTiming'] as bool? ??
          true,
      paymentTimingLabel:
          json['payment_timing_label'] as String? ??
          json['paymentTimingLabel'] as String? ??
          'Payment timing',
      paymentTimingTemplate:
          json['payment_timing_template'] as String? ??
          json['paymentTimingTemplate'] as String? ??
          '{{payment.payment_timing}}',
      lockForPatient:
          json['lock_for_patient'] as bool? ??
          json['lockForPatient'] as bool? ??
          true,
    );
  }

  final PaymentAuthorizationMode mode;
  final String currency;
  final String itemColumnHeader;
  final String calculationColumnHeader;
  final String amountColumnHeader;
  final List<PaymentAuthorizationLineItem> lineItems;
  final bool showDepositCreditRow;
  final String depositCreditLabel;
  final String depositCreditNote;
  final String depositCreditAmount;
  final String confirmedChargeLabel;
  final String confirmedChargeTimingNote;
  final String confirmedChargeAmount;
  final String maxHoldLabel;
  final String maxHoldAmount;
  final String actualChargeCalculationText;
  final String captureTimingText;
  final String releaseExplanationText;
  final bool showPaymentMethod;
  final String paymentMethodLabel;
  final String paymentMethodTemplate;
  final bool showPaymentTiming;
  final String paymentTimingLabel;
  final String paymentTimingTemplate;
  final bool lockForPatient;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'mode': mode.value,
    'currency': currency,
    'item_column_header': itemColumnHeader,
    'calculation_column_header': calculationColumnHeader,
    'amount_column_header': amountColumnHeader,
    'line_items': lineItems.map((e) => e.toJson()).toList(),
    'show_deposit_credit_row': showDepositCreditRow,
    'deposit_credit_label': depositCreditLabel,
    'deposit_credit_note': depositCreditNote,
    'deposit_credit_amount': depositCreditAmount,
    'confirmed_charge_label': confirmedChargeLabel,
    'confirmed_charge_timing_note': confirmedChargeTimingNote,
    'confirmed_charge_amount': confirmedChargeAmount,
    'max_hold_label': maxHoldLabel,
    'max_hold_amount': maxHoldAmount,
    'actual_charge_calculation_text': actualChargeCalculationText,
    'capture_timing_text': captureTimingText,
    'release_explanation_text': releaseExplanationText,
    'show_payment_method': showPaymentMethod,
    'payment_method_label': paymentMethodLabel,
    'payment_method_template': paymentMethodTemplate,
    'show_payment_timing': showPaymentTiming,
    'payment_timing_label': paymentTimingLabel,
    'payment_timing_template': paymentTimingTemplate,
    'lock_for_patient': lockForPatient,
  };

  PaymentAuthorizationConfig copyWith({
    PaymentAuthorizationMode? mode,
    String? currency,
    String? itemColumnHeader,
    String? calculationColumnHeader,
    String? amountColumnHeader,
    List<PaymentAuthorizationLineItem>? lineItems,
    bool? showDepositCreditRow,
    String? depositCreditLabel,
    String? depositCreditNote,
    String? depositCreditAmount,
    String? confirmedChargeLabel,
    String? confirmedChargeTimingNote,
    String? confirmedChargeAmount,
    String? maxHoldLabel,
    String? maxHoldAmount,
    String? actualChargeCalculationText,
    String? captureTimingText,
    String? releaseExplanationText,
    bool? showPaymentMethod,
    String? paymentMethodLabel,
    String? paymentMethodTemplate,
    bool? showPaymentTiming,
    String? paymentTimingLabel,
    String? paymentTimingTemplate,
    bool? lockForPatient,
  }) {
    return PaymentAuthorizationConfig(
      mode: mode ?? this.mode,
      currency: currency ?? this.currency,
      itemColumnHeader: itemColumnHeader ?? this.itemColumnHeader,
      calculationColumnHeader:
          calculationColumnHeader ?? this.calculationColumnHeader,
      amountColumnHeader: amountColumnHeader ?? this.amountColumnHeader,
      lineItems: lineItems ?? this.lineItems,
      showDepositCreditRow: showDepositCreditRow ?? this.showDepositCreditRow,
      depositCreditLabel: depositCreditLabel ?? this.depositCreditLabel,
      depositCreditNote: depositCreditNote ?? this.depositCreditNote,
      depositCreditAmount: depositCreditAmount ?? this.depositCreditAmount,
      confirmedChargeLabel: confirmedChargeLabel ?? this.confirmedChargeLabel,
      confirmedChargeTimingNote:
          confirmedChargeTimingNote ?? this.confirmedChargeTimingNote,
      confirmedChargeAmount:
          confirmedChargeAmount ?? this.confirmedChargeAmount,
      maxHoldLabel: maxHoldLabel ?? this.maxHoldLabel,
      maxHoldAmount: maxHoldAmount ?? this.maxHoldAmount,
      actualChargeCalculationText:
          actualChargeCalculationText ?? this.actualChargeCalculationText,
      captureTimingText: captureTimingText ?? this.captureTimingText,
      releaseExplanationText:
          releaseExplanationText ?? this.releaseExplanationText,
      showPaymentMethod: showPaymentMethod ?? this.showPaymentMethod,
      paymentMethodLabel: paymentMethodLabel ?? this.paymentMethodLabel,
      paymentMethodTemplate:
          paymentMethodTemplate ?? this.paymentMethodTemplate,
      showPaymentTiming: showPaymentTiming ?? this.showPaymentTiming,
      paymentTimingLabel: paymentTimingLabel ?? this.paymentTimingLabel,
      paymentTimingTemplate:
          paymentTimingTemplate ?? this.paymentTimingTemplate,
      lockForPatient: lockForPatient ?? this.lockForPatient,
    );
  }
}

/// Reusable configuration for the clinic-injected Versioned Policy Disclosure Block
class PolicyDisclosureConfig {
  const PolicyDisclosureConfig({
    this.policySourceKey = 'clinic.cancellation_refund_policy',
    this.policyVersionSourceKey = 'clinic.policy_version',
    this.policyVersionLabel = '',
    this.fallbackPolicyText = '',
    this.emptyPolicyNotice =
        'No clinic policy text is currently supplied for this disclosure block.',
    this.showVersionBadge = true,
    this.warnWhenEmpty = true,
    this.requireAcknowledgment = false,
    this.acknowledgmentLabel =
        'I have reviewed the applicable policy terms above.',
  });

  factory PolicyDisclosureConfig.fromJson(Map<String, dynamic> json) {
    return PolicyDisclosureConfig(
      policySourceKey:
          json['policy_source_key'] as String? ??
          json['policySourceKey'] as String? ??
          'clinic.cancellation_refund_policy',
      policyVersionSourceKey:
          json['policy_version_source_key'] as String? ??
          json['policyVersionSourceKey'] as String? ??
          'clinic.policy_version',
      policyVersionLabel:
          json['policy_version_label'] as String? ??
          json['policyVersionLabel'] as String? ??
          '',
      fallbackPolicyText:
          json['fallback_policy_text'] as String? ??
          json['fallbackPolicyText'] as String? ??
          '',
      emptyPolicyNotice:
          json['empty_policy_notice'] as String? ??
          json['emptyPolicyNotice'] as String? ??
          'No clinic policy text is currently supplied for this disclosure block.',
      showVersionBadge:
          json['show_version_badge'] as bool? ??
          json['showVersionBadge'] as bool? ??
          true,
      warnWhenEmpty:
          json['warn_when_empty'] as bool? ??
          json['warnWhenEmpty'] as bool? ??
          true,
      requireAcknowledgment:
          json['require_acknowledgment'] as bool? ??
          json['requireAcknowledgment'] as bool? ??
          false,
      acknowledgmentLabel:
          json['acknowledgment_label'] as String? ??
          json['acknowledgmentLabel'] as String? ??
          'I have reviewed the applicable policy terms above.',
    );
  }

  final String policySourceKey;
  final String policyVersionSourceKey;
  final String policyVersionLabel;
  final String fallbackPolicyText;
  final String emptyPolicyNotice;
  final bool showVersionBadge;
  final bool warnWhenEmpty;
  final bool requireAcknowledgment;
  final String acknowledgmentLabel;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'policy_source_key': policySourceKey,
    'policy_version_source_key': policyVersionSourceKey,
    if (policyVersionLabel.isNotEmpty)
      'policy_version_label': policyVersionLabel,
    if (fallbackPolicyText.isNotEmpty)
      'fallback_policy_text': fallbackPolicyText,
    'empty_policy_notice': emptyPolicyNotice,
    'show_version_badge': showVersionBadge,
    'warn_when_empty': warnWhenEmpty,
    'require_acknowledgment': requireAcknowledgment,
    'acknowledgment_label': acknowledgmentLabel,
  };

  PolicyDisclosureConfig copyWith({
    String? policySourceKey,
    String? policyVersionSourceKey,
    String? policyVersionLabel,
    String? fallbackPolicyText,
    String? emptyPolicyNotice,
    bool? showVersionBadge,
    bool? warnWhenEmpty,
    bool? requireAcknowledgment,
    String? acknowledgmentLabel,
  }) {
    return PolicyDisclosureConfig(
      policySourceKey: policySourceKey ?? this.policySourceKey,
      policyVersionSourceKey:
          policyVersionSourceKey ?? this.policyVersionSourceKey,
      policyVersionLabel: policyVersionLabel ?? this.policyVersionLabel,
      fallbackPolicyText: fallbackPolicyText ?? this.fallbackPolicyText,
      emptyPolicyNotice: emptyPolicyNotice ?? this.emptyPolicyNotice,
      showVersionBadge: showVersionBadge ?? this.showVersionBadge,
      warnWhenEmpty: warnWhenEmpty ?? this.warnWhenEmpty,
      requireAcknowledgment:
          requireAcknowledgment ?? this.requireAcknowledgment,
      acknowledgmentLabel: acknowledgmentLabel ?? this.acknowledgmentLabel,
    );
  }
}

/// Column descriptor for a structured [DataTableConfig].
class DataTableColumnSpec {
  const DataTableColumnSpec({
    required this.key,
    required this.header,
    this.flex = 1,
    this.align = 'left',
    this.placeholder,
  });

  factory DataTableColumnSpec.fromJson(Map<String, dynamic> json) {
    return DataTableColumnSpec(
      key: json['key']?.toString() ?? 'col',
      header: json['header']?.toString() ?? '',
      flex: (json['flex'] as num?)?.toInt() ?? 1,
      align: json['align']?.toString().toLowerCase() ?? 'left',
      placeholder: json['placeholder']?.toString(),
    );
  }

  final String key;
  final String header;
  final int flex;
  final String align;
  final String? placeholder;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'key': key,
    'header': header,
    if (flex != 1) 'flex': flex,
    if (align != 'left') 'align': align,
    if (placeholder != null && placeholder!.trim().isNotEmpty)
      'placeholder': placeholder,
  };
}

/// Row entry for a structured [DataTableConfig].
/// Cell strings support full `{{token}}` interpolation at runtime.
class DataTableRowSpec {
  const DataTableRowSpec({
    required this.id,
    required this.cells,
    this.isSummary = false,
    this.isHighlighted = false,
  });

  factory DataTableRowSpec.fromJson(Map<String, dynamic> json) {
    final rawCells = json['cells'] as List<dynamic>? ?? const <dynamic>[];
    return DataTableRowSpec(
      id: json['id']?.toString() ?? 'row_1',
      cells: rawCells.map((e) => e?.toString() ?? '').toList(),
      isSummary:
          json['is_summary'] as bool? ?? json['isSummary'] as bool? ?? false,
      isHighlighted:
          json['is_highlighted'] as bool? ??
          json['isHighlighted'] as bool? ??
          false,
    );
  }

  final String id;
  final List<String> cells;
  final bool isSummary;
  final bool isHighlighted;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'cells': cells,
    if (isSummary) 'is_summary': isSummary,
    if (isHighlighted) 'is_highlighted': isHighlighted,
  };
}

/// Reusable configuration for `FormDynamicFieldType.dynamicDataTable`.
///
/// Renders structured multi-column tables (e.g. completed-treatment invoices,
/// clinic packet manifests, clinical summaries, and signer-editable intake
/// tables) consistently across the Form Renderer, App Preview, and A4 PDF
/// Generator.
class DataTableConfig {
  const DataTableConfig({
    this.columns = const <DataTableColumnSpec>[],
    this.rows = const <DataTableRowSpec>[],
    this.dynamicRowsSourceKey,
    this.showHeaderRow = true,
    this.emptyMessage = 'No records available.',
    this.allowUserEditing = false,
    this.addRowLabel = 'Add Entry',
    this.minRows = 0,
  });

  factory DataTableConfig.fromJson(Map<String, dynamic> json) {
    final rawCols = json['columns'] as List<dynamic>? ?? const <dynamic>[];
    final rawRows = json['rows'] as List<dynamic>? ?? const <dynamic>[];
    return DataTableConfig(
      columns: rawCols
          .whereType<Map<String, dynamic>>()
          .map(DataTableColumnSpec.fromJson)
          .toList(),
      rows: rawRows
          .whereType<Map<String, dynamic>>()
          .map(DataTableRowSpec.fromJson)
          .toList(),
      dynamicRowsSourceKey:
          (json['dynamic_rows_source_key'] ?? json['dynamicRowsSourceKey'])
              ?.toString(),
      showHeaderRow:
          json['show_header_row'] as bool? ??
          json['showHeaderRow'] as bool? ??
          true,
      emptyMessage:
          (json['empty_message'] ?? json['emptyMessage'])?.toString() ??
          'No records available.',
      allowUserEditing:
          json['allow_user_editing'] as bool? ??
          json['allowUserEditing'] as bool? ??
          false,
      addRowLabel:
          (json['add_row_label'] ?? json['addRowLabel'])?.toString() ??
          'Add Entry',
      minRows:
          (json['min_rows'] as num?)?.toInt() ??
          (json['minRows'] as num?)?.toInt() ??
          0,
    );
  }

  final List<DataTableColumnSpec> columns;
  final List<DataTableRowSpec> rows;
  final String? dynamicRowsSourceKey;
  final bool showHeaderRow;
  final String emptyMessage;
  final bool allowUserEditing;
  final String addRowLabel;
  final int minRows;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'columns': columns.map((e) => e.toJson()).toList(),
    'rows': rows.map((e) => e.toJson()).toList(),
    if (dynamicRowsSourceKey != null && dynamicRowsSourceKey!.trim().isNotEmpty)
      'dynamic_rows_source_key': dynamicRowsSourceKey,
    if (!showHeaderRow) 'show_header_row': showHeaderRow,
    if (emptyMessage != 'No records available.') 'empty_message': emptyMessage,
    if (allowUserEditing) 'allow_user_editing': allowUserEditing,
    if (addRowLabel != 'Add Entry') 'add_row_label': addRowLabel,
    if (minRows > 0) 'min_rows': minRows,
  };

  DataTableConfig copyWith({
    List<DataTableColumnSpec>? columns,
    List<DataTableRowSpec>? rows,
    String? dynamicRowsSourceKey,
    bool? showHeaderRow,
    String? emptyMessage,
    bool? allowUserEditing,
    String? addRowLabel,
    int? minRows,
    bool clearDynamicRowsSourceKey = false,
  }) {
    return DataTableConfig(
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      dynamicRowsSourceKey: clearDynamicRowsSourceKey
          ? null
          : (dynamicRowsSourceKey ?? this.dynamicRowsSourceKey),
      showHeaderRow: showHeaderRow ?? this.showHeaderRow,
      emptyMessage: emptyMessage ?? this.emptyMessage,
      allowUserEditing: allowUserEditing ?? this.allowUserEditing,
      addRowLabel: addRowLabel ?? this.addRowLabel,
      minRows: minRows ?? this.minRows,
    );
  }
}

/// Reusable configuration for Unprechecked Attestation & Consent Checkboxes with
/// structured timestamped evidence capture.
class AttestationCheckboxesConfig {
  const AttestationCheckboxesConfig({
    this.neverPrecheck = true,
    this.requireAll = true,
    this.captureTimestampEvidence = true,
    this.evidenceTag = 'attestation',
  });

  factory AttestationCheckboxesConfig.fromJson(Map<String, dynamic> json) {
    return AttestationCheckboxesConfig(
      neverPrecheck:
          json['never_precheck'] as bool? ??
          json['neverPrecheck'] as bool? ??
          true,
      requireAll:
          json['require_all'] as bool? ?? json['requireAll'] as bool? ?? true,
      captureTimestampEvidence:
          json['capture_timestamp_evidence'] as bool? ??
          json['captureTimestampEvidence'] as bool? ??
          true,
      evidenceTag:
          json['evidence_tag'] as String? ??
          json['evidenceTag'] as String? ??
          'attestation',
    );
  }

  final bool neverPrecheck;
  final bool requireAll;
  final bool captureTimestampEvidence;
  final String evidenceTag;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'never_precheck': neverPrecheck,
    'require_all': requireAll,
    'capture_timestamp_evidence': captureTimestampEvidence,
    'evidence_tag': evidenceTag,
  };

  AttestationCheckboxesConfig copyWith({
    bool? neverPrecheck,
    bool? requireAll,
    bool? captureTimestampEvidence,
    String? evidenceTag,
  }) {
    return AttestationCheckboxesConfig(
      neverPrecheck: neverPrecheck ?? this.neverPrecheck,
      requireAll: requireAll ?? this.requireAll,
      captureTimestampEvidence:
          captureTimestampEvidence ?? this.captureTimestampEvidence,
      evidenceTag: evidenceTag ?? this.evidenceTag,
    );
  }
}

/// Reusable configuration for E-SIGN "Demonstrate Access" sample PDF checks
/// (Federal E-SIGN Act, 15 U.S.C. 7001(c)).
///
/// Requires opening a sample PDF before confirming readability, captures UTC
/// timestamp evidence, and surfaces clinic contact details on failure.
class DocumentAccessCheckConfig {
  const DocumentAccessCheckConfig({
    this.actionButtonLabel = 'Open sample PDF',
    this.samplePdfUrlKey = 'clinic.esign_sample_pdf_url',
    this.confirmationLabel = 'I opened and could read the sample PDF.',
    this.troubleActionLabel = 'Having trouble opening the sample PDF?',
    this.failureHelpText =
        'If you cannot open or read the sample PDF, call {{clinic.phone}} or email {{clinic.email}} to request free paper copies.',
    this.sampleDocumentTitle = 'Sample Electronic Document (PDF)',
    this.sampleDocumentBody =
        'If you can read this sample PDF on your device, your device and PDF viewer meet the requirements to receive electronic clinic records and notices through SkinSync AI.',
    this.requireOpenBeforeConfirm = true,
    this.neverPrecheck = true,
    this.captureTimestampEvidence = true,
  });

  factory DocumentAccessCheckConfig.fromJson(Map<String, dynamic> json) {
    return DocumentAccessCheckConfig(
      actionButtonLabel:
          (json['action_button_label'] ?? json['actionButtonLabel'])
              ?.toString() ??
          'Open sample PDF',
      samplePdfUrlKey:
          (json['sample_pdf_url_key'] ?? json['samplePdfUrlKey'])?.toString() ??
          'clinic.esign_sample_pdf_url',
      confirmationLabel:
          (json['confirmation_label'] ?? json['confirmationLabel'])
              ?.toString() ??
          'I opened and could read the sample PDF.',
      troubleActionLabel:
          (json['trouble_action_label'] ?? json['troubleActionLabel'])
              ?.toString() ??
          'Having trouble opening the sample PDF?',
      failureHelpText:
          (json['failure_help_text'] ?? json['failureHelpText'])?.toString() ??
          'If you cannot open or read the sample PDF, call {{clinic.phone}} or email {{clinic.email}} to request free paper copies.',
      sampleDocumentTitle:
          (json['sample_document_title'] ?? json['sampleDocumentTitle'])
              ?.toString() ??
          'Sample Electronic Document (PDF)',
      sampleDocumentBody:
          (json['sample_document_body'] ?? json['sampleDocumentBody'])
              ?.toString() ??
          'If you can read this sample PDF on your device, your device and PDF viewer meet the requirements to receive electronic clinic records and notices through SkinSync AI.',
      requireOpenBeforeConfirm:
          json['require_open_before_confirm'] as bool? ??
          json['requireOpenBeforeConfirm'] as bool? ??
          true,
      neverPrecheck:
          json['never_precheck'] as bool? ??
          json['neverPrecheck'] as bool? ??
          true,
      captureTimestampEvidence:
          json['capture_timestamp_evidence'] as bool? ??
          json['captureTimestampEvidence'] as bool? ??
          true,
    );
  }

  final String actionButtonLabel;
  final String samplePdfUrlKey;
  final String confirmationLabel;
  final String troubleActionLabel;
  final String failureHelpText;
  final String sampleDocumentTitle;
  final String sampleDocumentBody;
  final bool requireOpenBeforeConfirm;
  final bool neverPrecheck;
  final bool captureTimestampEvidence;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'action_button_label': actionButtonLabel,
    'sample_pdf_url_key': samplePdfUrlKey,
    'confirmation_label': confirmationLabel,
    'trouble_action_label': troubleActionLabel,
    'failure_help_text': failureHelpText,
    'sample_document_title': sampleDocumentTitle,
    'sample_document_body': sampleDocumentBody,
    'require_open_before_confirm': requireOpenBeforeConfirm,
    'never_precheck': neverPrecheck,
    'capture_timestamp_evidence': captureTimestampEvidence,
  };

  DocumentAccessCheckConfig copyWith({
    String? actionButtonLabel,
    String? samplePdfUrlKey,
    String? confirmationLabel,
    String? troubleActionLabel,
    String? failureHelpText,
    String? sampleDocumentTitle,
    String? sampleDocumentBody,
    bool? requireOpenBeforeConfirm,
    bool? neverPrecheck,
    bool? captureTimestampEvidence,
  }) {
    return DocumentAccessCheckConfig(
      actionButtonLabel: actionButtonLabel ?? this.actionButtonLabel,
      samplePdfUrlKey: samplePdfUrlKey ?? this.samplePdfUrlKey,
      confirmationLabel: confirmationLabel ?? this.confirmationLabel,
      troubleActionLabel: troubleActionLabel ?? this.troubleActionLabel,
      failureHelpText: failureHelpText ?? this.failureHelpText,
      sampleDocumentTitle: sampleDocumentTitle ?? this.sampleDocumentTitle,
      sampleDocumentBody: sampleDocumentBody ?? this.sampleDocumentBody,
      requireOpenBeforeConfirm:
          requireOpenBeforeConfirm ?? this.requireOpenBeforeConfirm,
      neverPrecheck: neverPrecheck ?? this.neverPrecheck,
      captureTimestampEvidence:
          captureTimestampEvidence ?? this.captureTimestampEvidence,
    );
  }
}

/// Dynamic Template Parser that evaluates {{key}} or {key} placeholders against DTO values
class FormTemplateParser {
  static Map<String, String> get sampleMap {
    final map = <String, String>{};
    for (final k in PatientProfileKey.values) {
      map[k.key] = k.sampleValue;
      final shortKey = k.key
          .replaceAll('phone_number', 'phone')
          .replaceAll('full_name', 'name');
      map[shortKey] = k.sampleValue;
    }
    map['patient.name'] = PatientProfileKey.fullName.sampleValue;
    map['patient.phone'] = PatientProfileKey.phoneNumber.sampleValue;
    map['patient.date_of_birth'] = PatientProfileKey.dateOfBirth.sampleValue;
    map['provider.name'] = PatientProfileKey.doctorName.sampleValue;
    map['provider.credentials'] =
        PatientProfileKey.doctorQualifications.sampleValue;
    map['provider.license_number'] =
        PatientProfileKey.doctorLicenseNumber.sampleValue;
    map['doctor.name'] = PatientProfileKey.doctorName.sampleValue;
    map['clinic.name'] = PatientProfileKey.clinicName.sampleValue;
    map['appointment.date'] = PatientProfileKey.appointmentDate.sampleValue;
    map['treatment.name'] = PatientProfileKey.treatmentName.sampleValue;
    map['treatment.treatment_name'] =
        PatientProfileKey.treatmentName.sampleValue;
    map['product.name'] = PatientProfileKey.productName.sampleValue;
    map['payment.amount_paid'] = PatientProfileKey.amountPaid.sampleValue;
    return map;
  }

  /// Parses and evaluates {{key}} or {key} placeholders in any template string
  static String parse(String? template, [Map<String, String>? customValues]) {
    if (template == null || template.trim().isEmpty) {
      return template ?? '';
    }
    final valMap = customValues ?? sampleMap;

    var result = template;
    valMap.forEach((k, v) {
      result = result.replaceAll('{{$k}}', v);
      result = result.replaceAll('{$k}', v);
    });
    return result;
  }
}

/// Structured Data Binding Configuration per Field
class FieldDataBindingConfig {
  const FieldDataBindingConfig({
    this.namespace = FormBindingNamespace.custom,
    this.entityKey,
    this.bindingMode = FormBindingMode.autoPopulate,
    this.fallbackValue,
    this.requiredDataSource = false,
  });

  factory FieldDataBindingConfig.fromJson(Map<String, dynamic> json) {
    final entityKey =
        json['entity_key'] as String? ?? json['entityKey'] as String?;
    return FieldDataBindingConfig(
      namespace: json['namespace'] != null
          ? FormBindingNamespace.values.firstWhere(
              (e) =>
                  e.prefix == json['namespace'] || e.name == json['namespace'],
              orElse: () => FormBindingNamespace.fromKey(entityKey),
            )
          : FormBindingNamespace.fromKey(entityKey),
      entityKey: entityKey,
      bindingMode: FormBindingMode.fromString(
        json['binding_mode'] as String? ?? json['bindingMode'] as String?,
      ),
      fallbackValue:
          json['fallback_value'] as String? ?? json['fallbackValue'] as String?,
      requiredDataSource:
          json['required_data_source'] as bool? ??
          json['requiredDataSource'] as bool? ??
          false,
    );
  }

  final FormBindingNamespace namespace;
  final String? entityKey;
  final FormBindingMode bindingMode;
  final String? fallbackValue;
  final bool requiredDataSource;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'namespace': namespace.prefix,
    if (entityKey != null && entityKey!.isNotEmpty) 'entity_key': entityKey,
    'binding_mode': bindingMode.value,
    if (fallbackValue != null && fallbackValue!.isNotEmpty)
      'fallback_value': fallbackValue,
    'required_data_source': requiredDataSource,
  };

  FieldDataBindingConfig copyWith({
    FormBindingNamespace? namespace,
    String? entityKey,
    FormBindingMode? bindingMode,
    String? fallbackValue,
    bool? requiredDataSource,
    bool clearEntityKey = false,
  }) {
    return FieldDataBindingConfig(
      namespace: namespace ?? this.namespace,
      entityKey: clearEntityKey ? null : (entityKey ?? this.entityKey),
      bindingMode: bindingMode ?? this.bindingMode,
      fallbackValue: fallbackValue ?? this.fallbackValue,
      requiredDataSource: requiredDataSource ?? this.requiredDataSource,
    );
  }
}

/// Role-based visibility & edit permissions for a Field or Section
class FieldRolePermissions {
  const FieldRolePermissions({
    this.visibleTo = const <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    this.editableBy = const <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    this.requiredFor = const <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
    ],
  });

  factory FieldRolePermissions.fromJson(Map<String, dynamic> json) {
    List<FormAudienceRole> parseList(dynamic raw, List<FormAudienceRole> def) {
      if (raw is List) {
        return raw
            .map((e) => FormAudienceRole.fromString(e.toString()))
            .toList();
      }
      return def;
    }

    const defaults = FieldRolePermissions();
    return FieldRolePermissions(
      visibleTo: parseList(
        json['visible_to'] ?? json['visibleTo'],
        defaults.visibleTo,
      ),
      editableBy: parseList(
        json['editable_by'] ?? json['editableBy'],
        defaults.editableBy,
      ),
      requiredFor: parseList(
        json['required_for'] ?? json['requiredFor'],
        defaults.requiredFor,
      ),
    );
  }

  static const FieldRolePermissions providerOnly = FieldRolePermissions(
    visibleTo: <FormAudienceRole>[
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    editableBy: <FormAudienceRole>[
      FormAudienceRole.provider,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    requiredFor: <FormAudienceRole>[FormAudienceRole.provider],
  );

  static const FieldRolePermissions patientSignature = FieldRolePermissions(
    visibleTo: <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    editableBy: <FormAudienceRole>[FormAudienceRole.patient],
    requiredFor: <FormAudienceRole>[FormAudienceRole.patient],
  );

  static const FieldRolePermissions providerSignature = FieldRolePermissions(
    visibleTo: <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    editableBy: <FormAudienceRole>[FormAudienceRole.provider],
    requiredFor: <FormAudienceRole>[FormAudienceRole.provider],
  );

  static const FieldRolePermissions clinicWitnessSignature = FieldRolePermissions(
    visibleTo: <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    editableBy: <FormAudienceRole>[
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
    ],
    requiredFor: <FormAudienceRole>[
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
    ],
  );

  static const FieldRolePermissions skinsyncAdminSignature = FieldRolePermissions(
    visibleTo: <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
      FormAudienceRole.clinicAdmin,
      FormAudienceRole.superAdmin,
    ],
    editableBy: <FormAudienceRole>[FormAudienceRole.superAdmin],
    requiredFor: <FormAudienceRole>[FormAudienceRole.superAdmin],
  );

  /// Returns canonical role permissions for a signature field owned by [role].
  static FieldRolePermissions forSignerRole(FormSignerRole role) {
    switch (role) {
      case FormSignerRole.patient:
      case FormSignerRole.guardian:
        return patientSignature;
      case FormSignerRole.provider:
        return providerSignature;
      case FormSignerRole.clinicWitness:
        return clinicWitnessSignature;
      case FormSignerRole.skinsyncAdmin:
        return skinsyncAdminSignature;
    }
  }

  final List<FormAudienceRole> visibleTo;
  final List<FormAudienceRole> editableBy;
  final List<FormAudienceRole> requiredFor;

  bool isVisibleFor(FormAudienceRole role) =>
      role == FormAudienceRole.superAdmin || visibleTo.contains(role);

  bool isEditableFor(FormAudienceRole role) => editableBy.contains(role);

  bool isRequiredFor(FormAudienceRole role) => requiredFor.contains(role);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'visible_to': visibleTo.map((e) => e.value).toList(),
    'editable_by': editableBy.map((e) => e.value).toList(),
    'required_for': requiredFor.map((e) => e.value).toList(),
  };

  FieldRolePermissions copyWith({
    List<FormAudienceRole>? visibleTo,
    List<FormAudienceRole>? editableBy,
    List<FormAudienceRole>? requiredFor,
  }) {
    return FieldRolePermissions(
      visibleTo: visibleTo ?? this.visibleTo,
      editableBy: editableBy ?? this.editableBy,
      requiredFor: requiredFor ?? this.requiredFor,
    );
  }
}

/// Logical combinator for multi-condition rules
enum LogicalCombinator {
  and('and', 'AND (All conditions match)'),
  or('or', 'OR (Any condition matches)');

  const LogicalCombinator(this.value, this.label);

  final String value;
  final String label;

  static LogicalCombinator fromString(String? val) {
    return LogicalCombinator.values.firstWhere(
      (e) => e.value == val?.toLowerCase() || e.name == val?.toLowerCase(),
      orElse: () => LogicalCombinator.and,
    );
  }
}

/// Conditional rule action type
enum ConditionalActionType {
  show('show', 'Show Field / Section'),
  hide('hide', 'Hide Field / Section'),
  require('require', 'Show & Make Required'),
  requireOnly('require_only', 'Make Required (Always Visible)');

  const ConditionalActionType(this.value, this.label);

  final String value;
  final String label;

  static ConditionalActionType fromString(String? val) {
    return ConditionalActionType.values.firstWhere(
      (e) => e.value == val?.toLowerCase() || e.name == val?.toLowerCase(),
      orElse: () => ConditionalActionType.show,
    );
  }
}

/// Comparison operators for conditional visibility rules
enum VisibilityOperator {
  equals('equals', 'Equals'),
  notEquals('not_equals', 'Does Not Equal'),
  contains('contains', 'Contains'),
  isTrue('is_true', 'Is True / Yes'),
  isFalse('is_false', 'Is False / No');

  const VisibilityOperator(this.value, this.label);

  final String value;
  final String label;

  static VisibilityOperator fromString(String? val) {
    return VisibilityOperator.values.firstWhere(
      (e) => e.value == val?.toLowerCase() || e.name == val?.toLowerCase(),
      orElse: () => VisibilityOperator.equals,
    );
  }
}

/// Single clause within a Conditional Visibility Rule
class ConditionalRuleClause {
  const ConditionalRuleClause({
    required this.sourceKey,
    this.operator = VisibilityOperator.equals,
    this.value,
    this.isContextSource = false,
  });

  factory ConditionalRuleClause.fromJson(Map<String, dynamic> json) {
    return ConditionalRuleClause(
      sourceKey:
          json['source_key'] as String? ??
          json['field_id'] as String? ??
          json['fieldId'] as String? ??
          '',
      operator: VisibilityOperator.fromString(json['operator'] as String?),
      value: json['value'],
      isContextSource:
          json['is_context_source'] as bool? ??
          json['isContextSource'] as bool? ??
          false,
    );
  }

  final String sourceKey;
  final VisibilityOperator operator;
  final dynamic value;
  final bool isContextSource;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'source_key': sourceKey,
    'field_id': sourceKey,
    'operator': operator.value,
    'value': value,
    if (isContextSource) 'is_context_source': isContextSource,
  };

  ConditionalRuleClause copyWith({
    String? sourceKey,
    VisibilityOperator? operator,
    dynamic value,
    bool? isContextSource,
  }) {
    return ConditionalRuleClause(
      sourceKey: sourceKey ?? this.sourceKey,
      operator: operator ?? this.operator,
      value: value ?? this.value,
      isContextSource: isContextSource ?? this.isContextSource,
    );
  }

  bool evaluate(
    Map<String, dynamic> answers, [
    Map<String, String>? contextValues,
  ]) {
    if (sourceKey.isEmpty) {
      return true;
    }
    final dynamic parentAnswer = answers.containsKey(sourceKey)
        ? answers[sourceKey]
        : (contextValues ?? FormTemplateParser.sampleMap)[sourceKey];

    switch (operator) {
      case VisibilityOperator.equals:
        return parentAnswer?.toString().trim().toLowerCase() ==
            value?.toString().trim().toLowerCase();
      case VisibilityOperator.notEquals:
        return parentAnswer?.toString().trim().toLowerCase() !=
            value?.toString().trim().toLowerCase();
      case VisibilityOperator.contains:
        final needle = value?.toString().trim().toLowerCase() ?? '';
        if (parentAnswer is List) {
          return parentAnswer.any((e) {
            if (e is Map) {
              if (e['checked'] != true) return false;
              final stmt = (e['statement'] ?? e['label'] ?? '')
                  .toString()
                  .toLowerCase();
              return stmt == needle || (needle.isNotEmpty && stmt.contains(needle));
            }
            final text = e.toString().toLowerCase();
            return text == needle || (needle.isNotEmpty && text.contains(needle));
          });
        }
        if (parentAnswer is Map) {
          return parentAnswer.values.any(
            (v) => v.toString().toLowerCase().contains(needle),
          );
        }
        return parentAnswer?.toString().toLowerCase().contains(needle) ?? false;
      case VisibilityOperator.isTrue:
        if (parentAnswer is List) {
          if (parentAnswer.isEmpty) return false;
          if (parentAnswer.every((e) => e is Map)) {
            return parentAnswer.every((e) => (e as Map)['checked'] == true);
          }
          return true;
        }
        if (parentAnswer is Map) {
          if (parentAnswer.containsKey('acknowledged')) {
            return parentAnswer['acknowledged'] == true;
          }
          return parentAnswer.isNotEmpty;
        }
        return parentAnswer == true ||
            parentAnswer?.toString().toLowerCase() == 'yes' ||
            parentAnswer?.toString().toLowerCase() == 'true' ||
            (parentAnswer != null &&
                parentAnswer.toString().trim().isNotEmpty &&
                parentAnswer.toString().toLowerCase() != 'no' &&
                parentAnswer.toString().toLowerCase() != 'false');
      case VisibilityOperator.isFalse:
        if (parentAnswer is List) {
          if (parentAnswer.isEmpty) return true;
          if (parentAnswer.every((e) => e is Map)) {
            return !parentAnswer.every((e) => (e as Map)['checked'] == true);
          }
          return false;
        }
        if (parentAnswer is Map) {
          if (parentAnswer.containsKey('acknowledged')) {
            return parentAnswer['acknowledged'] != true;
          }
          return parentAnswer.isEmpty;
        }
        return parentAnswer == false ||
            parentAnswer?.toString().toLowerCase() == 'no' ||
            parentAnswer?.toString().toLowerCase() == 'false' ||
            parentAnswer == null ||
            parentAnswer.toString().trim().isEmpty;
    }
  }
}

/// Conditional rule that determines field or section visibility and dynamic requirement
class ConditionalVisibilityRule {
  const ConditionalVisibilityRule({
    String? fieldId,
    String? dependsOnFieldKey,
    this.operator = VisibilityOperator.equals,
    dynamic value,
    dynamic targetValue,
    this.combinator = LogicalCombinator.and,
    this.action = ConditionalActionType.show,
    this.additionalClauses = const <ConditionalRuleClause>[],
  })  : fieldId = fieldId ?? dependsOnFieldKey ?? '',
        value = value ?? targetValue;

  factory ConditionalVisibilityRule.fromJson(Map<String, dynamic> json) {
    final clausesRaw = json['additional_clauses'] as List<dynamic>?;
    return ConditionalVisibilityRule(
      fieldId:
          json['field_id'] as String? ??
          json['fieldId'] as String? ??
          json['depends_on_field_key'] as String? ??
          '',
      operator: VisibilityOperator.fromString(json['operator'] as String?),
      value: json['value'] ?? json['target_value'],
      combinator: LogicalCombinator.fromString(
        json['combinator'] as String? ?? json['logic_combinator'] as String?,
      ),
      action: ConditionalActionType.fromString(json['action'] as String?),
      additionalClauses:
          clausesRaw
              ?.map(
                (c) =>
                    ConditionalRuleClause.fromJson(c as Map<String, dynamic>),
              )
              .toList() ??
          const <ConditionalRuleClause>[],
    );
  }

  final String fieldId;
  final VisibilityOperator operator;
  final dynamic value;
  final LogicalCombinator combinator;
  final ConditionalActionType action;
  final List<ConditionalRuleClause> additionalClauses;

  String get dependsOnFieldKey => fieldId;
  dynamic get targetValue => value;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'field_id': fieldId,
      'operator': operator.value,
      'value': value,
      'combinator': combinator.value,
      'action': action.value,
      if (additionalClauses.isNotEmpty)
        'additional_clauses': additionalClauses.map((c) => c.toJson()).toList(),
    };
  }

  ConditionalVisibilityRule copyWith({
    String? fieldId,
    VisibilityOperator? operator,
    dynamic value,
    LogicalCombinator? combinator,
    ConditionalActionType? action,
    List<ConditionalRuleClause>? additionalClauses,
  }) {
    return ConditionalVisibilityRule(
      fieldId: fieldId ?? this.fieldId,
      operator: operator ?? this.operator,
      value: value ?? this.value,
      combinator: combinator ?? this.combinator,
      action: action ?? this.action,
      additionalClauses: additionalClauses ?? this.additionalClauses,
    );
  }

  bool evaluateConditionMatch(
    Map<String, dynamic> answers, [
    Map<String, String>? contextValues,
  ]) {
    if (fieldId.isEmpty) {
      return true;
    }
    final primaryClause = ConditionalRuleClause(
      sourceKey: fieldId,
      operator: operator,
      value: value,
      isContextSource: fieldId.contains('.'),
    );
    final allClauses = <ConditionalRuleClause>[
      primaryClause,
      ...additionalClauses.where((c) => c.sourceKey.isNotEmpty),
    ];

    if (combinator == LogicalCombinator.and) {
      return allClauses.every((c) => c.evaluate(answers, contextValues));
    } else {
      return allClauses.any((c) => c.evaluate(answers, contextValues));
    }
  }

  bool evaluate(
    Map<String, dynamic> answers, [
    Map<String, String>? contextValues,
  ]) {
    if (action == ConditionalActionType.requireOnly) {
      return true;
    }
    final matched = evaluateConditionMatch(answers, contextValues);
    if (action == ConditionalActionType.hide) {
      return !matched;
    }
    return matched;
  }

  bool evaluatesToRequired(
    Map<String, dynamic> answers, [
    Map<String, String>? contextValues,
  ]) {
    if (action != ConditionalActionType.require &&
        action != ConditionalActionType.requireOnly) {
      return false;
    }
    return evaluateConditionMatch(answers, contextValues);
  }
}

/// Validation rules for fields
class FieldValidationRules {
  const FieldValidationRules({
    this.minLength,
    this.maxLength,
    num? min,
    num? max,
    num? minValue,
    num? maxValue,
    String? regex,
    String? regexPattern,
    this.customErrorMessage,
    this.requirePatientInitials = false,
  })  : min = min ?? minValue,
        max = max ?? maxValue,
        regex = regex ?? regexPattern;

  factory FieldValidationRules.fromJson(Map<String, dynamic> json) {
    return FieldValidationRules(
      minLength:
          (json['min_length'] as num?)?.toInt() ??
          (json['minLength'] as num?)?.toInt(),
      maxLength:
          (json['max_length'] as num?)?.toInt() ??
          (json['maxLength'] as num?)?.toInt(),
      min: (json['min'] as num?) ?? (json['min_value'] as num?),
      max: (json['max'] as num?) ?? (json['max_value'] as num?),
      regex:
          (json['regex'] as String?) ?? (json['regex_pattern'] as String?),
      customErrorMessage: json['custom_error_message'] as String?,
      requirePatientInitials: json['require_patient_initials'] as bool? ?? false,
    );
  }

  final int? minLength;
  final int? maxLength;
  final num? min;
  final num? max;
  final String? regex;
  final String? customErrorMessage;
  final bool requirePatientInitials;

  num? get minValue => min;
  num? get maxValue => max;
  String? get regexPattern => regex;

  bool get hasAnyRule =>
      minLength != null ||
      maxLength != null ||
      min != null ||
      max != null ||
      (regex != null && regex!.trim().isNotEmpty) ||
      (customErrorMessage != null && customErrorMessage!.trim().isNotEmpty) ||
      requirePatientInitials;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (minLength != null) 'min_length': minLength,
      if (maxLength != null) 'max_length': maxLength,
      if (min != null) 'min': min,
      if (max != null) 'max': max,
      if (regex != null && regex!.trim().isNotEmpty) 'regex': regex,
      if (customErrorMessage != null && customErrorMessage!.trim().isNotEmpty)
        'custom_error_message': customErrorMessage,
      if (requirePatientInitials)
        'require_patient_initials': requirePatientInitials,
    };
  }

  FieldValidationRules copyWith({
    int? minLength,
    int? maxLength,
    num? min,
    num? max,
    String? regex,
    String? customErrorMessage,
    bool? requirePatientInitials,
    bool clearMinLength = false,
    bool clearMaxLength = false,
    bool clearMin = false,
    bool clearMax = false,
    bool clearRegex = false,
  }) {
    return FieldValidationRules(
      minLength: clearMinLength ? null : (minLength ?? this.minLength),
      maxLength: clearMaxLength ? null : (maxLength ?? this.maxLength),
      min: clearMin ? null : (min ?? this.min),
      max: clearMax ? null : (max ?? this.max),
      regex: clearRegex ? null : (regex ?? this.regex),
      customErrorMessage: customErrorMessage ?? this.customErrorMessage,
      requirePatientInitials:
          requirePatientInitials ?? this.requirePatientInitials,
    );
  }
}

/// Dynamic Field Representation with Stable Field Key, Data Binding, Catalog Config, and Role Permissions
class FormDynamicFieldModel {
  const FormDynamicFieldModel({
    String? id,
    String? fieldId,
    FormDynamicFieldType? type,
    FormDynamicFieldType? fieldType,
    required this.label,
    String? fieldKey,
    String? key,
    this.helpText,
    this.placeholder,
    this.isRequired = false,
    this.isReadOnly = false,
    this.defaultValue,
    this.options = const <String>[],
    this.order = 0,
    this.profileMapping,
    this.dataBinding,
    this.catalogConfig,
    this.paymentAuthConfig,
    this.policyConfig,
    this.attestationConfig,
    this.accessCheckConfig,
    this.tableConfig,
    this.rolePermissions = const FieldRolePermissions(),
    this.validationRules,
    ConditionalVisibilityRule? visibility,
    ConditionalVisibilityRule? conditionalRule,
    this.signerRole = FormSignerRole.patient,
    this.requireInitials = false,
    this.contraindicationTriggers = const <String>[],
    this.columnSpan = 1,
    this.photoTagCategory,
  })  : id = id ?? fieldId ?? '',
        type = type ?? fieldType ?? FormDynamicFieldType.shortText,
        fieldKey = fieldKey ?? key,
        visibility = visibility ?? conditionalRule;

  factory FormDynamicFieldModel.fromJson(Map<String, dynamic> json) {
    final profileMapping =
        json['profile_mapping'] as String? ?? json['profileMapping'] as String?;
    final rawFieldKey =
        json['field_key'] as String? ??
        json['fieldKey'] as String? ??
        json['key'] as String? ??
        profileMapping;
    final isReadOnly =
        json['is_read_only'] as bool? ?? json['isReadOnly'] as bool? ?? false;

    return FormDynamicFieldModel(
      id: json['id'] as String? ?? json['field_id'] as String? ?? '',
      type: FormDynamicFieldType.fromString(
        json['type'] as String? ?? json['field_type'] as String?,
      ),
      label: json['label'] as String? ?? '',
      fieldKey: rawFieldKey,
      helpText: json['help_text'] as String? ?? json['helpText'] as String?,
      placeholder:
          json['placeholder'] as String? ?? json['hint_text'] as String?,
      isRequired:
          json['is_required'] as bool? ?? json['isRequired'] as bool? ?? false,
      isReadOnly: isReadOnly,
      defaultValue: json['default_value'] ?? json['defaultValue'],
      options:
          (json['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      order: (json['order'] as num?)?.toInt() ?? 0,
      profileMapping: profileMapping,
      dataBinding: json['data_binding'] is Map<String, dynamic>
          ? FieldDataBindingConfig.fromJson(
              json['data_binding'] as Map<String, dynamic>,
            )
          : (profileMapping != null && profileMapping.isNotEmpty
                ? FieldDataBindingConfig(
                    namespace: FormBindingNamespace.fromKey(profileMapping),
                    entityKey: profileMapping,
                    bindingMode: isReadOnly
                        ? FormBindingMode.readOnly
                        : FormBindingMode.autoPopulate,
                  )
                : null),
      catalogConfig: json['catalog_config'] is Map<String, dynamic>
          ? CatalogWidgetConfig.fromJson(
              json['catalog_config'] as Map<String, dynamic>,
            )
          : null,
      paymentAuthConfig:
          (json['payment_auth_config'] ?? json['paymentAuthConfig'])
              is Map<String, dynamic>
          ? PaymentAuthorizationConfig.fromJson(
              (json['payment_auth_config'] ?? json['paymentAuthConfig'])
                  as Map<String, dynamic>,
            )
          : null,
      policyConfig:
          (json['policy_config'] ?? json['policyConfig']) is Map<String, dynamic>
          ? PolicyDisclosureConfig.fromJson(
              (json['policy_config'] ?? json['policyConfig'])
                  as Map<String, dynamic>,
            )
          : null,
      attestationConfig:
          (json['attestation_config'] ?? json['attestationConfig'])
              is Map<String, dynamic>
          ? AttestationCheckboxesConfig.fromJson(
              (json['attestation_config'] ?? json['attestationConfig'])
                  as Map<String, dynamic>,
            )
          : null,
      accessCheckConfig:
          (json['access_check_config'] ?? json['accessCheckConfig'])
              is Map<String, dynamic>
          ? DocumentAccessCheckConfig.fromJson(
              (json['access_check_config'] ?? json['accessCheckConfig'])
                  as Map<String, dynamic>,
            )
          : null,
      tableConfig:
          (json['table_config'] ?? json['tableConfig']) is Map<String, dynamic>
          ? DataTableConfig.fromJson(
              (json['table_config'] ?? json['tableConfig'])
                  as Map<String, dynamic>,
            )
          : null,
      rolePermissions: json['role_permissions'] is Map<String, dynamic>
          ? FieldRolePermissions.fromJson(
              json['role_permissions'] as Map<String, dynamic>,
            )
          : const FieldRolePermissions(),
      validationRules: json['validation_rules'] != null
          ? FieldValidationRules.fromJson(
              json['validation_rules'] as Map<String, dynamic>,
            )
          : null,
      visibility:
          (json['visibility'] ?? json['conditional_rule'])
              is Map<String, dynamic>
          ? ConditionalVisibilityRule.fromJson(
              (json['visibility'] ?? json['conditional_rule'])
                  as Map<String, dynamic>,
            )
          : null,
      signerRole: FormSignerRole.fromString(
        json['signer_role'] as String? ?? json['signerRole'] as String?,
      ),
      requireInitials:
          json['require_initials'] as bool? ??
          json['requireInitials'] as bool? ??
          false,
      contraindicationTriggers:
          (json['contraindication_triggers'] as List<dynamic>? ??
                  json['contraindicationTriggers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[],
      columnSpan:
          (json['column_span'] as num?)?.toInt() ??
          (json['columnSpan'] as num?)?.toInt() ??
          1,
      photoTagCategory:
          json['photo_tag_category'] as String? ??
          json['photoTagCategory'] as String?,
    );
  }

  final String id;
  final FormDynamicFieldType type;
  final String label;
  final String? fieldKey;
  final String? helpText;
  final String? placeholder;
  final bool isRequired;
  final bool isReadOnly;
  final dynamic defaultValue;
  final List<String> options;
  final int order;
  final String? profileMapping;
  final FieldDataBindingConfig? dataBinding;
  final CatalogWidgetConfig? catalogConfig;
  final PaymentAuthorizationConfig? paymentAuthConfig;
  final PolicyDisclosureConfig? policyConfig;
  final AttestationCheckboxesConfig? attestationConfig;
  final DocumentAccessCheckConfig? accessCheckConfig;
  final DataTableConfig? tableConfig;
  final FieldRolePermissions rolePermissions;
  final FieldValidationRules? validationRules;
  final ConditionalVisibilityRule? visibility;
  final FormSignerRole signerRole;
  final bool requireInitials;
  final List<String> contraindicationTriggers;
  final int columnSpan;
  final String? photoTagCategory;

  // Compatibility aliases for skinsync_forms engine
  String get fieldId => id;
  FormDynamicFieldType get fieldType => type;
  String? get key => fieldKey;
  ConditionalVisibilityRule? get conditionalRule => visibility;
  FormBindingMode get bindingMode =>
      dataBinding?.bindingMode ??
      (isReadOnly ? FormBindingMode.readOnly : FormBindingMode.autoPopulate);

  /// Returns the effective stable machine-readable field key
  String get effectiveFieldKey {
    if (fieldKey != null && fieldKey!.trim().isNotEmpty) {
      return fieldKey!.trim();
    }
    if (profileMapping != null && profileMapping!.trim().isNotEmpty) {
      return profileMapping!.trim();
    }
    return 'custom.$id';
  }

  /// Generates a clean snake_case key from a label when initially creating a widget
  static String generateStableKey(
    String label, {
    String namespace = 'custom',
    String? fallbackSuffix,
  }) {
    final cleaned = label
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp('^_+|_+\$'), '');
    final slug = cleaned.isEmpty ? (fallbackSuffix ?? 'field') : cleaned;
    return '$namespace.$slug';
  }

  /// Evaluates whether a given answer triggers a clinical contraindication red-flag
  bool isContraindicationTriggered(dynamic answer) {
    if (contraindicationTriggers.isEmpty || answer == null) {
      return false;
    }
    final normalizedTriggers = contraindicationTriggers
        .map((t) => t.trim().toLowerCase())
        .toSet();
    if (answer is List) {
      return answer.any(
        (item) =>
            normalizedTriggers.contains(item.toString().trim().toLowerCase()),
      );
    }
    if (answer is bool) {
      return (answer && normalizedTriggers.contains('true')) ||
          (answer && normalizedTriggers.contains('yes')) ||
          (!answer && normalizedTriggers.contains('false')) ||
          (!answer && normalizedTriggers.contains('no'));
    }
    return normalizedTriggers.contains(answer.toString().trim().toLowerCase());
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'field_key': effectiveFieldKey,
      'type': type.value,
      'label': label,
      'help_text': helpText,
      if (placeholder != null && placeholder!.trim().isNotEmpty)
        'placeholder': placeholder,
      'is_required': isRequired,
      'is_read_only': isReadOnly,
      'default_value': defaultValue,
      'options': options,
      'order': order,
      'profile_mapping': profileMapping ?? dataBinding?.entityKey,
      if (dataBinding != null) 'data_binding': dataBinding!.toJson(),
      if (catalogConfig != null) 'catalog_config': catalogConfig!.toJson(),
      if (paymentAuthConfig != null)
        'payment_auth_config': paymentAuthConfig!.toJson(),
      if (policyConfig != null) 'policy_config': policyConfig!.toJson(),
      if (attestationConfig != null)
        'attestation_config': attestationConfig!.toJson(),
      if (accessCheckConfig != null)
        'access_check_config': accessCheckConfig!.toJson(),
      if (tableConfig != null) 'table_config': tableConfig!.toJson(),
      'role_permissions': rolePermissions.toJson(),
      if (validationRules != null && validationRules!.hasAnyRule)
        'validation_rules': validationRules!.toJson(),
      if (visibility != null) 'visibility': visibility!.toJson(),
      if (type == FormDynamicFieldType.signature ||
          type == FormDynamicFieldType.initials ||
          requireInitials)
        'signer_role': signerRole.value,
      if (requireInitials) 'require_initials': requireInitials,
      if (contraindicationTriggers.isNotEmpty)
        'contraindication_triggers': contraindicationTriggers,
      if (columnSpan != 1) 'column_span': columnSpan,
      if (photoTagCategory != null && photoTagCategory!.isNotEmpty)
        'photo_tag_category': photoTagCategory,
    };
  }

  FormDynamicFieldModel copyWith({
    String? id,
    FormDynamicFieldType? type,
    String? label,
    String? fieldKey,
    String? helpText,
    String? placeholder,
    bool? isRequired,
    bool? isReadOnly,
    dynamic defaultValue,
    List<String>? options,
    int? order,
    String? profileMapping,
    FieldDataBindingConfig? dataBinding,
    CatalogWidgetConfig? catalogConfig,
    PaymentAuthorizationConfig? paymentAuthConfig,
    PolicyDisclosureConfig? policyConfig,
    AttestationCheckboxesConfig? attestationConfig,
    DocumentAccessCheckConfig? accessCheckConfig,
    DataTableConfig? tableConfig,
    FieldRolePermissions? rolePermissions,
    FieldValidationRules? validationRules,
    ConditionalVisibilityRule? visibility,
    FormSignerRole? signerRole,
    bool? requireInitials,
    List<String>? contraindicationTriggers,
    int? columnSpan,
    String? photoTagCategory,
    bool clearProfileMapping = false,
    bool clearDataBinding = false,
    bool clearCatalogConfig = false,
    bool clearPaymentAuthConfig = false,
    bool clearPolicyConfig = false,
    bool clearAttestationConfig = false,
    bool clearAccessCheckConfig = false,
    bool clearTableConfig = false,
    bool clearValidationRules = false,
    bool clearVisibility = false,
  }) {
    return FormDynamicFieldModel(
      id: id ?? this.id,
      type: type ?? this.type,
      label: label ?? this.label,
      fieldKey: fieldKey ?? this.fieldKey,
      helpText: helpText ?? this.helpText,
      placeholder: placeholder ?? this.placeholder,
      isRequired: isRequired ?? this.isRequired,
      isReadOnly: isReadOnly ?? this.isReadOnly,
      defaultValue: defaultValue ?? this.defaultValue,
      options: options ?? this.options,
      order: order ?? this.order,
      profileMapping: clearProfileMapping
          ? null
          : (profileMapping ?? this.profileMapping),
      dataBinding: clearDataBinding ? null : (dataBinding ?? this.dataBinding),
      catalogConfig: clearCatalogConfig
          ? null
          : (catalogConfig ?? this.catalogConfig),
      paymentAuthConfig: clearPaymentAuthConfig
          ? null
          : (paymentAuthConfig ?? this.paymentAuthConfig),
      policyConfig: clearPolicyConfig
          ? null
          : (policyConfig ?? this.policyConfig),
      attestationConfig: clearAttestationConfig
          ? null
          : (attestationConfig ?? this.attestationConfig),
      accessCheckConfig: clearAccessCheckConfig
          ? null
          : (accessCheckConfig ?? this.accessCheckConfig),
      tableConfig: clearTableConfig ? null : (tableConfig ?? this.tableConfig),
      rolePermissions: rolePermissions ?? this.rolePermissions,
      validationRules: clearValidationRules
          ? null
          : (validationRules ?? this.validationRules),
      visibility: clearVisibility ? null : (visibility ?? this.visibility),
      signerRole: signerRole ?? this.signerRole,
      requireInitials: requireInitials ?? this.requireInitials,
      contraindicationTriggers:
          contraindicationTriggers ?? this.contraindicationTriggers,
      columnSpan: columnSpan ?? this.columnSpan,
      photoTagCategory: photoTagCategory ?? this.photoTagCategory,
    );
  }
}

/// Section containing dynamic fields (supports Standard, Collapsible, Repeatable, and Conditional sections)
class FormSectionModel {
  const FormSectionModel({
    String? id,
    String? sectionId,
    required this.title,
    this.description,
    this.order = 0,
    this.isCollapsible = false,
    this.isRepeatable = false,
    this.visibility,
    this.rolePermissions = const FieldRolePermissions(),
    this.fields = const <FormDynamicFieldModel>[],
  }) : id = id ?? sectionId ?? '';

  factory FormSectionModel.fromJson(Map<String, dynamic> json) {
    return FormSectionModel(
      id: json['id'] as String? ?? json['section_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      order: (json['order'] as num?)?.toInt() ?? 0,
      isCollapsible:
          json['is_collapsible'] as bool? ??
          json['isCollapsible'] as bool? ??
          false,
      isRepeatable:
          json['is_repeatable'] as bool? ??
          json['isRepeatable'] as bool? ??
          false,
      visibility: json['visibility'] is Map<String, dynamic>
          ? ConditionalVisibilityRule.fromJson(
              json['visibility'] as Map<String, dynamic>,
            )
          : null,
      rolePermissions: json['role_permissions'] is Map<String, dynamic>
          ? FieldRolePermissions.fromJson(
              json['role_permissions'] as Map<String, dynamic>,
            )
          : const FieldRolePermissions(),
      fields:
          (json['fields'] as List<dynamic>?)
              ?.map(
                (f) => FormDynamicFieldModel.fromJson(
                  f as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const <FormDynamicFieldModel>[],
    );
  }

  final String id;
  final String title;
  final String? description;
  final int order;
  final bool isCollapsible;
  final bool isRepeatable;
  final ConditionalVisibilityRule? visibility;
  final FieldRolePermissions rolePermissions;
  final List<FormDynamicFieldModel> fields;

  String get sectionId => id;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'description': description,
      'order': order,
      if (isCollapsible) 'is_collapsible': isCollapsible,
      if (isRepeatable) 'is_repeatable': isRepeatable,
      if (visibility != null) 'visibility': visibility!.toJson(),
      'role_permissions': rolePermissions.toJson(),
      'fields': fields.map((f) => f.toJson()).toList(),
    };
  }

  FormSectionModel copyWith({
    String? id,
    String? title,
    String? description,
    int? order,
    bool? isCollapsible,
    bool? isRepeatable,
    ConditionalVisibilityRule? visibility,
    FieldRolePermissions? rolePermissions,
    List<FormDynamicFieldModel>? fields,
    bool clearVisibility = false,
  }) {
    return FormSectionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      order: order ?? this.order,
      isCollapsible: isCollapsible ?? this.isCollapsible,
      isRepeatable: isRepeatable ?? this.isRepeatable,
      visibility: clearVisibility ? null : (visibility ?? this.visibility),
      rolePermissions: rolePermissions ?? this.rolePermissions,
      fields: fields ?? this.fields,
    );
  }
}

/// Structured diff between two [FormVersionHistoryEntry] snapshots.
class FormVersionDiffSummary {
  const FormVersionDiffSummary({
    this.addedFields = const <String>[],
    this.removedFields = const <String>[],
    this.modifiedFields = const <String>[],
    this.policyChanges = const <String>[],
  });

  final List<String> addedFields;
  final List<String> removedFields;
  final List<String> modifiedFields;
  final List<String> policyChanges;

  bool get hasChanges =>
      addedFields.isNotEmpty ||
      removedFields.isNotEmpty ||
      modifiedFields.isNotEmpty ||
      policyChanges.isNotEmpty;

  static FormVersionDiffSummary compare({
    required FormVersionHistoryEntry older,
    required FormVersionHistoryEntry newer,
  }) {
    final olderFields = <String, FormDynamicFieldModel>{};
    for (final s in older.sectionsSnapshot) {
      for (final f in s.fields) {
        olderFields[f.effectiveFieldKey] = f;
      }
    }
    final newerFields = <String, FormDynamicFieldModel>{};
    for (final s in newer.sectionsSnapshot) {
      for (final f in s.fields) {
        newerFields[f.effectiveFieldKey] = f;
      }
    }

    final added = <String>[];
    final removed = <String>[];
    final modified = <String>[];

    for (final entry in newerFields.entries) {
      final prev = olderFields[entry.key];
      if (prev == null) {
        added.add('${entry.value.label} (${entry.key})');
      } else if (prev.label != entry.value.label ||
          prev.isRequired != entry.value.isRequired ||
          prev.type != entry.value.type) {
        modified.add('${entry.value.label} (${entry.key})');
      }
    }
    for (final entry in olderFields.entries) {
      if (!newerFields.containsKey(entry.key)) {
        removed.add('${entry.value.label} (${entry.key})');
      }
    }

    final policyChanges = <String>[];
    if (older.deliveryPolicySnapshot != newer.deliveryPolicySnapshot) {
      final oldDesc =
          older.deliveryPolicySnapshot?.shortBadgeLabel ?? 'Default';
      final newDesc =
          newer.deliveryPolicySnapshot?.shortBadgeLabel ?? 'Default';
      if (oldDesc != newDesc) {
        policyChanges.add('Delivery rule: $oldDesc → $newDesc');
      } else {
        policyChanges.add('Delivery / re-sign policy updated');
      }
    }
    if (older.signingPolicySnapshot?.signingOrder !=
        newer.signingPolicySnapshot?.signingOrder) {
      policyChanges.add('Signing order updated');
    }

    return FormVersionDiffSummary(
      addedFields: added,
      removedFields: removed,
      modifiedFields: modified,
      policyChanges: policyChanges,
    );
  }
}

/// Immutable Version History Snapshot for a Form Template
class FormVersionHistoryEntry {
  const FormVersionHistoryEntry({
    required this.versionId,
    required this.versionNumber,
    required this.status,
    required this.updatedAt,
    this.updatedBy = 'Super Admin',
    this.notes,
    this.fieldCount = 0,
    this.sectionCount = 0,
    this.deliveryPolicySnapshot,
    this.signingPolicySnapshot,
    this.sectionsSnapshot = const <FormSectionModel>[],
  });

  factory FormVersionHistoryEntry.fromJson(Map<String, dynamic> json) {
    final rawSections =
        json['sections'] as List<dynamic>? ??
        json['sections_snapshot'] as List<dynamic>?;
    final sections =
        rawSections
            ?.whereType<Map>()
            .map(
              (s) => FormSectionModel.fromJson(Map<String, dynamic>.from(s)),
            )
            .toList() ??
        const <FormSectionModel>[];

    final rawDelivery =
        json['delivery_policy'] ?? json['deliveryPolicy'];
    final rawSigning =
        json['signing_policy'] ?? json['signingPolicy'];

    return FormVersionHistoryEntry(
      versionId:
          json['version_id'] as String? ??
          json['versionId'] as String? ??
          'ver_1',
      versionNumber:
          json['version'] as String? ??
          json['version_number'] as String? ??
          'v1.0',
      status: FormStatus.fromString(json['status'] as String?),
      updatedAt:
          DateTime.tryParse(
            (json['updated_at'] ?? json['created_at'])?.toString() ?? '',
          ) ??
          DateTime.now(),
      updatedBy:
          json['updated_by'] as String? ??
          json['created_by'] as String? ??
          'Super Admin',
      notes: json['change_notes'] as String? ?? json['notes'] as String?,
      fieldCount:
          (json['field_count'] as num?)?.toInt() ??
          sections.fold<int>(0, (sum, s) => sum + s.fields.length),
      sectionCount:
          (json['section_count'] as num?)?.toInt() ?? sections.length,
      deliveryPolicySnapshot: rawDelivery is Map
          ? FormDeliveryPolicy.fromJson(Map<String, dynamic>.from(rawDelivery))
          : null,
      signingPolicySnapshot: rawSigning is Map
          ? FormSigningPolicy.fromJson(Map<String, dynamic>.from(rawSigning))
          : null,
      sectionsSnapshot: sections,
    );
  }

  final String versionId;
  final String versionNumber;
  final FormStatus status;
  final DateTime updatedAt;
  final String updatedBy;
  final String? notes;
  final int fieldCount;
  final int sectionCount;
  final FormDeliveryPolicy? deliveryPolicySnapshot;
  final FormSigningPolicy? signingPolicySnapshot;
  final List<FormSectionModel> sectionsSnapshot;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'version_id': versionId,
    'version': versionNumber,
    'status': status.value,
    'updated_at': updatedAt.toIso8601String(),
    'updated_by': updatedBy,
    if (notes != null && notes!.isNotEmpty) 'change_notes': notes,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
    'field_count': fieldCount,
    'section_count': sectionCount > 0 ? sectionCount : sectionsSnapshot.length,
    if (deliveryPolicySnapshot != null)
      'delivery_policy': deliveryPolicySnapshot!.toJson(),
    if (signingPolicySnapshot != null)
      'signing_policy': signingPolicySnapshot!.toJson(),
    'sections': sectionsSnapshot.map((s) => s.toJson()).toList(),
  };
}

/// Root Form Definition Model
class FormDefinitionModel {
  const FormDefinitionModel({
    this.id,
    String? name,
    String? title,
    this.description,
    this.category = FormCategory.treatmentConsent,
    this.customCategory,
    this.categoryKey,
    this.subCategoryId,
    this.status = FormStatus.draft,
    this.globalSku,
    this.version = 'v1.0',
    this.versionId,
    this.submitLabel,
    this.changeNotes,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
    this.supportedContexts = const <FormContextType>[
      FormContextType.patient,
      FormContextType.appointment,
      FormContextType.treatmentSession,
    ],
    this.tags = const <String>[],
    this.versionHistory = const <FormVersionHistoryEntry>[],
    this.signingPolicy,
    this.deliveryPolicy,
    this.sections = const <FormSectionModel>[],
  }) : name = name ?? title ?? 'Untitled Form';

  factory FormDefinitionModel.fromJson(Map<String, dynamic> json) {
    final cat = FormCategory.fromString(
      json['category'] as String? ?? json['type'] as String?,
    );

    final rawContexts =
        json['supported_contexts'] as List<dynamic>? ??
        json['supportedContexts'] as List<dynamic>?;
    final parsedContexts = rawContexts != null && rawContexts.isNotEmpty
        ? rawContexts
              .map((c) => FormContextType.fromString(c.toString()))
              .toList()
        : _defaultContextsForCategory(
            json['category_key'] as String? ?? cat.value,
          );

    final rawId = json['id'] ?? json['form_id'];
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString() ?? '');

    final rawPolicy = json['signing_policy'] ?? json['signingPolicy'];
    FormSigningPolicy? parsedPolicy;
    if (rawPolicy is Map) {
      parsedPolicy = FormSigningPolicy.fromJson(
        Map<String, dynamic>.from(rawPolicy),
      );
    } else if (json['required_signers'] is List ||
        json['requiredSigners'] is List) {
      parsedPolicy = FormSigningPolicy.fromJson(json);
    }

    final rawDeliveryPolicy =
        json['delivery_policy'] ?? json['deliveryPolicy'];
    final FormDeliveryPolicy? parsedDeliveryPolicy = rawDeliveryPolicy is Map
        ? FormDeliveryPolicy.fromJson(
            Map<String, dynamic>.from(rawDeliveryPolicy),
          )
        : null;

    return FormDefinitionModel(
      id: parsedId,
      name:
          json['name'] as String? ??
          json['title'] as String? ??
          'Untitled Form',
      description: json['description'] as String?,
      category: cat,
      customCategory:
          json['custom_category'] as String? ??
          json['customCategory'] as String?,
      categoryKey:
          json['category_key'] as String? ??
          json['categoryKey'] as String? ??
          json['category'] as String?,
      subCategoryId:
          (json['sub_category_id'] as num?)?.toInt() ??
          (json['subCategoryId'] as num?)?.toInt(),
      status: FormStatus.fromString(json['status'] as String?),
      globalSku: json['global_sku'] as String? ?? json['globalSku'] as String?,
      version: json['version'] as String? ?? 'v1.0',
      versionId: json['version_id'] as String? ?? json['versionId'] as String?,
      submitLabel:
          json['submit_label'] as String? ?? json['submitLabel'] as String?,
      changeNotes:
          json['change_notes'] as String? ?? json['changeNotes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      createdBy: json['created_by'] as String? ?? json['createdBy'] as String?,
      updatedBy: json['updated_by'] as String? ?? json['updatedBy'] as String?,
      supportedContexts: parsedContexts,
      tags:
          (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
          const <String>[],
      versionHistory:
          (json['version_history'] as List<dynamic>?)
              ?.map(
                (v) => FormVersionHistoryEntry.fromJson(
                  v as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const <FormVersionHistoryEntry>[],
      signingPolicy: parsedPolicy,
      deliveryPolicy: parsedDeliveryPolicy,
      sections:
          (json['sections'] as List<dynamic>?)
              ?.map(
                (s) => FormSectionModel.fromJson(s as Map<String, dynamic>),
              )
              .toList() ??
          const <FormSectionModel>[],
    );
  }

  /// Smart category-aligned default workflow placements when a form has not
  /// yet specified explicit `supported_contexts`.
  static List<FormContextType> defaultContextsForCategory(String? catKey) {
    final lower = (catKey ?? '').toLowerCase().trim();
    if (lower == 'skinsync_to_clinic' ||
        lower == 'clinic_to_skinsync' ||
        lower == 'internal_compliance') {
      return const <FormContextType>[FormContextType.clinic];
    }
    if (lower == 'employee_hr') {
      return const <FormContextType>[
        FormContextType.provider,
        FormContextType.clinic,
      ];
    }
    if (lower == 'skinsync_to_patient' || lower == 'patient_to_skinsync') {
      return const <FormContextType>[
        FormContextType.patient,
        FormContextType.patientOnboarding,
      ];
    }
    if (lower == 'website_public_policies') {
      return const <FormContextType>[
        FormContextType.patient,
        FormContextType.clinic,
      ];
    }
    if (lower == 'clinic_to_patient' || lower == 'patient_to_clinic') {
      return const <FormContextType>[
        FormContextType.patient,
        FormContextType.appointment,
        FormContextType.treatmentSession,
      ];
    }
    if (lower.contains('intake')) {
      return const <FormContextType>[
        FormContextType.patient,
        FormContextType.patientOnboarding,
        FormContextType.treatmentRequest,
      ];
    }
    if (lower.contains('clinical') || lower.contains('follow')) {
      return const <FormContextType>[
        FormContextType.patient,
        FormContextType.provider,
        FormContextType.appointment,
        FormContextType.followUp,
      ];
    }
    return const <FormContextType>[
      FormContextType.patient,
      FormContextType.appointment,
      FormContextType.treatmentSession,
    ];
  }

  static List<FormContextType> _defaultContextsForCategory(String? catKey) =>
      defaultContextsForCategory(catKey);

  final int? id;
  final String name;
  final String? description;
  final FormCategory category;
  final String? customCategory;
  final FormStatus status;
  final String? globalSku;
  final String version;
  final String? versionId;
  final String? submitLabel;
  final String? changeNotes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;
  final String? categoryKey;
  final int? subCategoryId;
  final List<FormContextType> supportedContexts;
  final List<String> tags;
  final List<FormVersionHistoryEntry> versionHistory;
  final FormSigningPolicy? signingPolicy;
  final FormDeliveryPolicy? deliveryPolicy;
  final List<FormSectionModel> sections;

  // Compatibility getters
  String get title => name;

  String get categoryLabel =>
      (customCategory != null && customCategory!.trim().isNotEmpty)
      ? customCategory!.trim()
      : category.label;

  int get fieldCount => sections.fold(0, (sum, sec) => sum + sec.fields.length);

  int get requiredFieldCount => sections.fold(
    0,
    (sum, sec) => sum + sec.fields.where((f) => f.isRequired).length,
  );

  int get autoFillFieldCount => sections.fold(
    0,
    (sum, sec) =>
        sum +
        sec.fields
            .where(
              (f) =>
                  (f.profileMapping != null &&
                      f.profileMapping!.trim().isNotEmpty) ||
                  (f.dataBinding?.entityKey != null &&
                      f.dataBinding!.entityKey!.trim().isNotEmpty),
            )
            .length,
  );

  /// Ordered list of distinct signer roles derived from required signature
  /// widgets on this form (falls back to [signingPolicy.requiredSigners] when
  /// sections are not yet hydrated, e.g. in list responses).
  List<FormSignerRole> get effectiveRequiredSigners {
    final derived = <FormSignerRole>[];
    for (final section in sections) {
      for (final field in section.fields) {
        if (field.type == FormDynamicFieldType.signature && field.isRequired) {
          if (!derived.contains(field.signerRole)) {
            derived.add(field.signerRole);
          }
        }
      }
    }
    if (derived.isNotEmpty) {
      return derived;
    }
    if (signingPolicy != null && signingPolicy!.requiredSigners.isNotEmpty) {
      return List<FormSignerRole>.from(signingPolicy!.requiredSigners);
    }
    return const <FormSignerRole>[];
  }

  /// Resolved form-level signing policy with [requiredSigners] kept in sync
  /// with the signature widgets placed on the form canvas.
  FormSigningPolicy get effectiveSigningPolicy {
    final base = signingPolicy ?? const FormSigningPolicy();
    return base.copyWith(requiredSigners: effectiveRequiredSigners);
  }

  /// Resolved form-level delivery & re-sign policy (falls back to sensible
  /// manual/per-appointment default when unset on legacy templates).
  FormDeliveryPolicy get effectiveDeliveryPolicy =>
      deliveryPolicy ?? const FormDeliveryPolicy();

  /// True when 2 or more distinct signer roles must sign before PDF lock.
  bool get isMultiPartySignatureForm => effectiveRequiredSigners.length > 1;

  /// Validates that all field keys across all sections are unique
  List<String> get duplicateFieldKeys {
    final seen = <String>{};
    final duplicates = <String>{};
    for (final sec in sections) {
      for (final field in sec.fields) {
        if (field.type.isDisplayOnlyLayout) {
          continue;
        }
        final key = field.effectiveFieldKey.toLowerCase();
        if (!seen.add(key)) {
          duplicates.add(field.effectiveFieldKey);
        }
      }
    }
    return duplicates.toList();
  }

  Map<String, dynamic> toJson() {
    final resolvedPolicy = effectiveSigningPolicy;
    return <String, dynamic>{
      if (id != null) 'id': id,
      'name': name,
      'description': description,
      'category': category.value,
      if (customCategory != null) 'custom_category': customCategory,
      if (categoryKey != null) 'category_key': categoryKey,
      if (subCategoryId != null) 'sub_category_id': subCategoryId,
      'status': status.value,
      'global_sku': globalSku,
      'version': version,
      if (submitLabel != null && submitLabel!.trim().isNotEmpty)
        'submit_label': submitLabel,
      if (changeNotes != null && changeNotes!.trim().isNotEmpty)
        'change_notes': changeNotes!.trim(),
      'field_count': fieldCount,
      if (versionId != null) 'version_id': versionId,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      if (createdBy != null) 'created_by': createdBy,
      if (updatedBy != null) 'updated_by': updatedBy,
      'supported_contexts': supportedContexts.map((c) => c.value).toList(),
      if (tags.isNotEmpty) 'tags': tags,
      if (versionHistory.isNotEmpty)
        'version_history': versionHistory.map((v) => v.toJson()).toList(),
      'signing_policy': resolvedPolicy.toJson(),
      if (deliveryPolicy != null) 'delivery_policy': deliveryPolicy!.toJson(),
      if (resolvedPolicy.requiredSigners.isNotEmpty)
        'required_signers':
            resolvedPolicy.requiredSigners.map((r) => r.value).toList(),
      'sections': sections.map((s) => s.toJson()).toList(),
    };
  }

  FormDefinitionModel copyWith({
    int? id,
    String? name,
    String? description,
    FormCategory? category,
    String? customCategory,
    String? categoryKey,
    int? subCategoryId,
    FormStatus? status,
    String? globalSku,
    String? version,
    String? versionId,
    String? submitLabel,
    String? changeNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
    List<FormContextType>? supportedContexts,
    List<String>? tags,
    List<FormVersionHistoryEntry>? versionHistory,
    FormSigningPolicy? signingPolicy,
    FormDeliveryPolicy? deliveryPolicy,
    List<FormSectionModel>? sections,
  }) {
    return FormDefinitionModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      customCategory: customCategory ?? this.customCategory,
      categoryKey: categoryKey ?? this.categoryKey,
      subCategoryId: subCategoryId ?? this.subCategoryId,
      status: status ?? this.status,
      globalSku: globalSku ?? this.globalSku,
      version: version ?? this.version,
      versionId: versionId ?? this.versionId,
      submitLabel: submitLabel ?? this.submitLabel,
      changeNotes: changeNotes ?? this.changeNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
      supportedContexts: supportedContexts ?? this.supportedContexts,
      tags: tags ?? this.tags,
      versionHistory: versionHistory ?? this.versionHistory,
      signingPolicy: signingPolicy ?? this.signingPolicy,
      deliveryPolicy: deliveryPolicy ?? this.deliveryPolicy,
      sections: sections ?? this.sections,
    );
  }
}

/// Sample material usage DTO for appointment treatment breakdown previews & PDFs
class AppointmentTreatmentMaterial {
  const AppointmentTreatmentMaterial({
    required this.name,
    required this.selectedQuantity,
    required this.unitName,
  });

  final String name;
  final int selectedQuantity;
  final String unitName;
}

/// Sample detailed appointment treatment DTO for appointment treatment breakdown previews & PDFs
class DetailedAppointmentTreatment {
  const DetailedAppointmentTreatment({
    this.treatmentName,
    this.areaName,
    this.sessionName,
    this.treatmentCost,
    this.material,
  });

  final String? treatmentName;
  final String? areaName;
  final String? sessionName;
  final String? treatmentCost;
  final AppointmentTreatmentMaterial? material;

  static const List<DetailedAppointmentTreatment> sampleList =
      <DetailedAppointmentTreatment>[
        DetailedAppointmentTreatment(
          treatmentName: 'Botox Neurotoxin Facial Rejuvenation',
          areaName: 'Forehead, Glabella & Crow\'s Feet',
          sessionName: 'Session 1',
          treatmentCost: '\$450',
          material: AppointmentTreatmentMaterial(
            name: 'Botox Cosmetic 100U (Allergan)',
            selectedQuantity: 36,
            unitName: 'Units',
          ),
        ),
      ];
}
