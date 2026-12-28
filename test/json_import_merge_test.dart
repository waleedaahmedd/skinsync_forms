import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';

void main() {
  group('FormSchemaJsonImporter.mergeIntoExisting', () {
    final createdAt = DateTime.utc(2026, 1, 10, 12);
    final updatedAt = DateTime.utc(2026, 2, 15, 9);

    FormDefinitionModel buildExisting({
      int? id = 42,
      String? globalSku = 'SS-024',
      FormStatus status = FormStatus.published,
      String? categoryKey = 'clinic_to_patient',
      int? subCategoryId = 7,
      String? customCategory = 'Treatment Consent',
    }) {
      return FormDefinitionModel(
        id: id,
        name: 'Appointment Treatment Consent',
        description: 'Original description',
        category: FormCategory.treatmentConsent,
        categoryKey: categoryKey,
        subCategoryId: subCategoryId,
        customCategory: customCategory,
        status: status,
        globalSku: globalSku,
        version: 'v1.0',
        versionId: 'ver-100',
        createdAt: createdAt,
        updatedAt: updatedAt,
        createdBy: 'Admin A',
        updatedBy: 'Admin B',
        versionHistory: <FormVersionHistoryEntry>[
          FormVersionHistoryEntry(
            versionId: 'ver-100',
            versionNumber: 'v1.0',
            status: FormStatus.published,
            updatedAt: updatedAt,
            updatedBy: 'Admin B',
            fieldCount: 1,
            sectionCount: 1,
          ),
        ],
        sections: const <FormSectionModel>[
          FormSectionModel(
            id: 'sec_old',
            title: 'Old Section',
            order: 1,
            fields: <FormDynamicFieldModel>[],
          ),
        ],
      );
    }

    test(
      'preserves existing id, status, audit metadata, and same global_sku when importing template JSON in Edit mode',
      () {
        final existing = buildExisting();
        final imported = FormSchemaJsonImporter.parse('''
{
  "name": "Appointment Treatment Consent (Updated)",
  "description": "Updated template description",
  "global_sku": "SS-024",
  "version": "v1.1",
  "category_key": "clinic_to_patient",
  "custom_category": "Treatment Consent",
  "sections": [
    {
      "id": "sec_new",
      "title": "Updated Section",
      "order": 1,
      "fields": [
        {
          "id": "f_1",
          "field_key": "patient.full_name",
          "label": "Patient Full Name",
          "type": "short_text",
          "order": 1
        }
      ]
    }
  ]
}
''');

        expect(imported.id, isNull);

        final merged = FormSchemaJsonImporter.mergeIntoExisting(
          existing: existing,
          imported: imported,
          allowGlobalSku: true,
        );

        expect(merged.id, 42);
        expect(merged.globalSku, 'SS-024');
        expect(merged.name, 'Appointment Treatment Consent (Updated)');
        expect(merged.description, 'Updated template description');
        expect(merged.version, 'v1.1');
        expect(merged.status, FormStatus.published);
        expect(merged.versionId, 'ver-100');
        expect(merged.subCategoryId, 7);
        expect(merged.createdAt, createdAt);
        expect(merged.updatedAt, updatedAt);
        expect(merged.createdBy, 'Admin A');
        expect(merged.updatedBy, 'Admin B');
        expect(merged.versionHistory.length, 1);
        expect(merged.sections.length, 1);
        expect(merged.sections.first.id, 'sec_new');
      },
    );

    test(
      'keeps id null in Create mode even if imported JSON contains an id from another form',
      () {
        final existingNew = buildExisting(
          id: null,
          globalSku: null,
          status: FormStatus.draft,
        );
        final importedWithOtherId = FormSchemaJsonImporter.parse('''
{
  "id": 999,
  "name": "Cloned From Export",
  "global_sku": "SS-099",
  "version": "v1.0",
  "sections": [
    {
      "id": "sec_1",
      "title": "Section 1",
      "order": 1,
      "fields": []
    }
  ]
}
''');

        expect(importedWithOtherId.id, 999);

        final merged = FormSchemaJsonImporter.mergeIntoExisting(
          existing: existingNew,
          imported: importedWithOtherId,
          allowGlobalSku: true,
        );

        expect(merged.id, isNull);
        expect(merged.globalSku, 'SS-099');
        expect(merged.versionId, isNull);
        expect(merged.versionHistory, isEmpty);
      },
    );

    test(
      'preserves clinic globalSku when allowGlobalSku is false',
      () {
        final existingClinicForm = buildExisting(
          id: 77,
          globalSku: 'CLN-0077',
        );
        final importedAdminTemplate = FormSchemaJsonImporter.parse('''
{
  "name": "Clinic Adapted Consent",
  "global_sku": "SS-024",
  "version": "v1.2",
  "sections": [
    {
      "id": "sec_1",
      "title": "Section 1",
      "order": 1,
      "fields": []
    }
  ]
}
''');

        final merged = FormSchemaJsonImporter.mergeIntoExisting(
          existing: existingClinicForm,
          imported: importedAdminTemplate,
          allowGlobalSku: false,
        );

        expect(merged.id, 77);
        expect(merged.globalSku, 'CLN-0077');
        expect(merged.name, 'Clinic Adapted Consent');
        expect(merged.version, 'v1.2');
      },
    );

    test(
      'clears stale subCategoryId when imported JSON changes custom_category',
      () {
        final existing = buildExisting(
          id: 42,
          categoryKey: 'clinic_to_patient',
          subCategoryId: 7,
          customCategory: 'Treatment Consent',
        );
        final imported = FormSchemaJsonImporter.parse('''
{
  "name": "Aftercare Form",
  "global_sku": "SS-024",
  "version": "v1.1",
  "category_key": "clinic_to_patient",
  "custom_category": "After treatment",
  "sections": [
    {
      "id": "sec_1",
      "title": "Aftercare",
      "order": 1,
      "fields": []
    }
  ]
}
''');

        final merged = FormSchemaJsonImporter.mergeIntoExisting(
          existing: existing,
          imported: imported,
          allowGlobalSku: true,
        );

        expect(merged.id, 42);
        expect(merged.customCategory, 'After treatment');
        expect(merged.subCategoryId, isNull);
      },
    );
  });
}
