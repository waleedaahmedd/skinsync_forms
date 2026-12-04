import '../catalog/form_widget_catalog.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';

/// Registry of all standard and curated SkinSync AI binding keys and metadata.
class FormsBindingRegistry {
  const FormsBindingRegistry._();

  static List<PatientProfileKey> get allStandardKeys => PatientProfileKey.values;

  /// Curated namespaces backed by the active production JSON templates.
  static List<FormBindingNamespace> get curatedNamespaces =>
      FormWidgetLibraryCatalog.templateBindingNamespaces;

  /// Curated 21 entity keys & `{{tokens}}` backed by the active production templates.
  static List<FormTemplateBindingKey> get curatedTemplateKeys =>
      FormWidgetLibraryCatalog.templateBindingKeys;

  static FormContextHolder samplePreviewContext() =>
      FormWidgetLibraryCatalog.sampleFormContext();

  static String? sampleValueForKey(String? key) =>
      FormWidgetLibraryCatalog.sampleValueForKey(key);

  static List<PatientProfileKey> keysForNamespace(
    FormBindingNamespace namespace,
  ) {
    switch (namespace) {
      case FormBindingNamespace.patient:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('patient.'))
            .toList();
      case FormBindingNamespace.clinic:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('clinic.'))
            .toList();
      case FormBindingNamespace.provider:
        return PatientProfileKey.values
            .where(
              (k) =>
                  k.key.startsWith('provider.') || k.key.startsWith('doctor.'),
            )
            .toList();
      case FormBindingNamespace.appointment:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('appointment.'))
            .toList();
      case FormBindingNamespace.treatment:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('treatment.'))
            .toList();
      case FormBindingNamespace.product:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('product.'))
            .toList();
      case FormBindingNamespace.treatmentPlan:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('treatment_plan.'))
            .toList();
      case FormBindingNamespace.treatmentRequest:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('treatment_request.'))
            .toList();
      case FormBindingNamespace.clinical:
        return PatientProfileKey.values
            .where((k) => k.key.startsWith('clinical.'))
            .toList();
      case FormBindingNamespace.form:
        return PatientProfileKey.values
            .where(
              (k) =>
                  k.key.startsWith('document.') ||
                  k.key.startsWith('payment.') ||
                  k.key.startsWith('form.'),
            )
            .toList();
      case FormBindingNamespace.custom:
        return const <PatientProfileKey>[];
    }
  }

  static String? labelForKey(String? key) {
    if (key == null) return null;
    final curated = FormWidgetLibraryCatalog.findBindingKey(key);
    if (curated != null) return curated.label;
    for (final pk in PatientProfileKey.values) {
      if (pk.key == key) return pk.label;
    }
    return key;
  }
}
