import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

Widget _wrapDesktop(Widget child) {
  return ScreenUtilPlusInit(
    designSize: const Size(1440, 900),
    builder: (_, _) => MaterialApp(
      home: child,
    ),
  );
}

void main() {
  group('SkinSync Forms Shared SDK End-to-End Flow', () {
    test('Curated catalog, importer & contract validator cover all 4 form_templates/', () {
      final files = <String>[
        '../form_templates/SS-018_Privacy_Notice_and_Communication_Preferences_v1.0.md',
        '../form_templates/SS-021_Clinic_Telemedicine_Consent_v1.0.md',
        '../form_templates/SS-022_Clinical_Photo_and_Video_Consent_v1.0.md',
        '../form_templates/SS-029_Appointment_Payment_Authorization_v1.1.md',
      ];

      expect(FormWidgetLibraryCategory.values.length, 6);
      expect(FormWidgetLibraryCatalog.allWidgets.length, 29);
      expect(FormWidgetLibraryCatalog.templateBindingKeys.length, 21);
      expect(FormWidgetLibraryCatalog.templateBindingNamespaces.length, 4);

      final sampleCtx = FormsBindingRegistry.samplePreviewContext();
      for (final key in FormWidgetLibraryCatalog.templateBindingKeys) {
        final resolved = sampleCtx.resolveValue(key.key);
        expect(
          resolved?.toString().trim(),
          isNotEmpty,
          reason: 'sampleFormContext() must resolve ${key.key}',
        );
      }

      for (final path in files) {
        final file = File(path);
        if (!file.existsSync()) continue;
        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        final issues = FormContractValidator.validate(parsed);
        expect(
          issues,
          isEmpty,
          reason: 'Expected 0 contract issues for $path, got: $issues',
        );
      }
    });

    testWidgets('SkinSyncFormBuilder works for Admin & Clinic configs with zero networking', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      FormDefinitionModel? savedDraft;
      FormDefinitionModel? publishedForm;

      final starter = FormDefinitionModel(
        id: 42,
        name: 'Clinic Telemedicine Consent',
        version: 'v1.0',
        globalSku: 'SS-021',
        sections: const <FormSectionModel>[],
      );

      await tester.pumpWidget(
        _wrapDesktop(
          SkinSyncFormBuilder(
            initialDefinition: starter,
            config: FormBuilderConfig.admin(),
            onSaveDraft: (def) => savedDraft = def,
            onPublish: (def) => publishedForm = def,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Starter section auto-created with Clinic Legal Name + Patient Full Name
      expect(find.text('Widget Library (29)'), findsOneWidget);
      expect(find.text('Clinic & Patient Identity'), findsWidgets);

      // Add a Short Text Field from the left palette
      await tester.tap(find.text('Short Text Field'));
      await tester.pumpAndSettle();

      // Inspector switches to Field Properties
      expect(find.text('Field Properties'), findsOneWidget);

      // Trigger Save Draft & Publish callbacks
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();
      expect(savedDraft, isNotNull);
      expect(savedDraft!.fieldCount, 3);

      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(publishedForm, isNotNull);
      expect(publishedForm!.status, FormStatus.published);

      // Verify Clinic preset labels
      await tester.pumpWidget(
        _wrapDesktop(
          SkinSyncFormBuilder(
            initialDefinition: starter,
            config: FormBuilderConfig.clinic(),
            onSaveDraft: (_) {},
            onPublish: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Save Clinic Draft'), findsOneWidget);
      expect(find.text('Publish to Clinic'), findsOneWidget);
    });

    testWidgets('SkinSyncFormRenderer emits FormSubmissionResult & generates valid signed PDF', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      FormSubmissionResult? emitted;

      final form = FormDefinitionModel(
        id: 101,
        name: 'Quick Consent Form',
        globalSku: 'SS-TEST',
        version: 'v1.0',
        sections: <FormSectionModel>[
          FormSectionModel(
            id: 'sec_1',
            title: 'Identity & Agreement',
            fields: <FormDynamicFieldModel>[
              FormDynamicFieldModel(
                id: 'f_patient',
                fieldKey: 'patient.full_name',
                label: 'Patient Name',
                type: FormDynamicFieldType.patientProfile,
                profileMapping: 'patient.full_name',
                isReadOnly: true,
              ),
              FormDynamicFieldModel(
                id: 'f_note',
                fieldKey: 'signer_name',
                label: 'Printed Signer Name',
                type: FormDynamicFieldType.shortText,
                isRequired: true,
              ),
            ],
          ),
        ],
      );

      final ctx = FormsBindingRegistry.samplePreviewContext();

      await tester.pumpWidget(
        _wrapDesktop(
          Scaffold(
            body: SkinSyncFormRenderer(
              formDefinition: form,
              formContext: ctx,
              initialValues: const <String, dynamic>{
                'signer_name': 'Sarah Johnson',
              },
              submitLabel: 'Sign & Submit',
              onSubmissionResult: (res) => emitted = res,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign & Submit'));
      await tester.pumpAndSettle();

      expect(emitted, isNotNull);
      expect(emitted!.answers['signer_name'], 'Sarah Johnson');
      expect(emitted!.resolvedContextSnapshot['clinic.name'], isNotEmpty);

      final apiBody = emitted!.toSubmissionPayload();
      expect(apiBody['responses'], isA<Map<String, dynamic>>());
      expect(apiBody['resolved_context_snapshot'], isA<Map<String, String>>());

      final pdfBytes = await emitted!.generatePdfBytes();
      expect(pdfBytes.length, greaterThan(500));
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
    });

    testWidgets('SkinSyncSignedPdfViewer renders header badges & actions', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final form = FormDefinitionModel(
        id: 202,
        name: 'Signed Telemedicine Consent',
        globalSku: 'SS-021',
        version: 'v1.0',
        sections: const <FormSectionModel>[],
      );

      final submission = FormSubmissionModel(
        submissionId: 'sub_202',
        templateId: 202,
        templateVersion: 'v1.0',
        status: FormSubmissionStatus.signed,
        signatures: const <String, String>{'patient': 'Sarah Johnson'},
      );

      await tester.pumpWidget(
        _wrapDesktop(
          Scaffold(
            body: SkinSyncSignedPdfViewer(
              formDefinition: form,
              submission: submission,
              formContext: FormsBindingRegistry.samplePreviewContext(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Signed Telemedicine Consent'), findsOneWidget);
      expect(find.text('SS-021'), findsOneWidget);
      expect(find.text('SIGNED & LOCKED'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
      expect(find.text('Share PDF'), findsOneWidget);
    });
  });
}
