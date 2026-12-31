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
    test('Curated catalog, importer & contract validator cover all 12 form_templates/', () {
      final files = <String>[
        '../form_templates/SS-015_New_Patient_Intake_Form_v1.0.md',
        '../form_templates/SS-017_Consent_to_Electronic_Records_and_Signatures_v1.0.md',
        '../form_templates/SS-018_Privacy_Notice_and_Communication_Preferences_v1.0.md',
        '../form_templates/SS-019_Appointment_Policy_Acknowledgment_v1.0.md',
        '../form_templates/SS-020_Payment_Policy_Acknowledgment_v1.0.md',
        '../form_templates/SS-021_Clinic_Telemedicine_Consent_v1.0.md',
        '../form_templates/SS-022_Clinical_Photo_and_Video_Consent_v1.0.md',
        '../form_templates/SS-023_Patient_Photo_and_Media_Authorization_v1.0.md',
        '../form_templates/SS-024_Appointment_Treatment_Consent_v1.1.md',
        '../form_templates/SS-025_Provider_Pretreatment_Confirmation_v1.1.md',
        '../form_templates/SS-029_Appointment_Payment_Authorization_v1.1.md',
        '../form_templates/SS-030_Post-Treatment_Packet_v1.1.md',
        '../form_templates/Master BAA.md',
        '../form_templates/SS-011_Clinic_Service_Agreement_archive-r1.md',
        '../form_templates/SS-013_Reciprocal_Business_Associate_Agreement_2026.md',
        '../form_templates/SS-014_Reciprocal_Clinic_Data_Use_and_Participation_Addendum_2026-08-23.md',
        '../form_templates/SkinSync_New_Patient_Intake.md',
      ];

      expect(FormWidgetLibraryCategory.values.length, 7);
      expect(FormWidgetLibraryCatalog.allWidgets.length, 35);
      expect(FormWidgetLibraryCatalog.templateBindingKeys.length, 107);
      expect(FormWidgetLibraryCatalog.templateBindingNamespaces.length, 5);

      final grouped = FormWidgetLibraryCatalog.groupedByCategory();
      final tableIds = grouped[FormWidgetLibraryCategory.tables]!
          .map((w) => w.id)
          .toList();
      expect(tableIds, <String>[
        'fin_structured_data_table',
        'fin_payment_auth_charge',
        'fin_payment_auth_hold',
      ]);
      for (final w in FormWidgetLibraryCatalog.allWidgets) {
        final isTableWidget =
            w.fieldType == FormDynamicFieldType.dynamicDataTable ||
            w.fieldType == FormDynamicFieldType.paymentAuthorizationSummary;
        expect(
          w.category == FormWidgetLibraryCategory.tables,
          isTableWidget,
          reason: 'Widget ${w.id} table categorization mismatch',
        );
      }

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
      expect(find.text('Widget Library (35)'), findsOneWidget);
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

    testWidgets(
      'SS-030 Post-Treatment Packet renders patient vs clinic views and generates role-filtered signature-free PDFs',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-030_Post-Treatment_Packet_v1.1.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-030');
        expect(parsed.version, 'v1.1');
        expect(parsed.sections.length, 4);
        expect(FormContractValidator.validate(parsed), isEmpty);

        // JSON roundtrip fidelity
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);
        expect(
          roundtripped.sections[1].fields.first.tableConfig?.columns.length,
          3,
        );
        expect(
          roundtripped.sections[3].fields.first.tableConfig?.rows.length,
          6,
        );

        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        // 1. Patient role view hides Clinic Packet Manifest (Section 4)
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  isReadOnly: true,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Identity & Provenance'), findsOneWidget);
        expect(find.text('Patient Treatment Summary & Invoice'), findsOneWidget);
        expect(find.text('Frown-line treatment'), findsOneWidget);
        expect(find.text('Aftercare'), findsOneWidget);
        expect(find.text('Clinic Packet Manifest (Clinic Copy Only)'), findsNothing);

        // 2. Provider role view shows Clinic Packet Manifest (Section 4)
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.provider,
                  isReadOnly: true,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Clinic Packet Manifest (Clinic Copy Only)'),
          findsOneWidget,
        );
        expect(find.text('1. Identity and provenance'), findsOneWidget);
        expect(find.text('Automated clinic notice'), findsOneWidget);

        // 3. Role-filtered PDF generation (patient PDF smaller than clinic PDF, no signature footer)
        final submission = FormSubmissionModel(
          templateId: 30,
          templateVersion: roundtripped.version,
          status: FormSubmissionStatus.submitted,
          responses: const <String, dynamic>{},
        );
        final patientPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: submission,
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );
        final clinicPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: submission,
          formContext: ctx,
          audienceRole: FormAudienceRole.provider,
        );
        expect(String.fromCharCodes(patientPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(clinicPdf.take(5)), '%PDF-');
        expect(clinicPdf.length, greaterThan(patientPdf.length));
      },
    );

    testWidgets(
      'SS-025 Provider Pretreatment Confirmation hides from patients, enforces conditional branches, and generates valid clinician PDF',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-025_Provider_Pretreatment_Confirmation_v1.1.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-025');
        expect(parsed.version, 'v1.1');
        expect(parsed.sections.length, 4);
        expect(FormContractValidator.validate(parsed), isEmpty);

        // JSON roundtrip fidelity
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);
        expect(
          roundtripped.sections[1].fields.first.tableConfig?.rows.length,
          7,
        );
        expect(
          roundtripped.sections[1].fields[1].attestationConfig?.neverPrecheck,
          isTrue,
        );
        expect(roundtripped.sections[1].fields[2].defaultValue, isNull);

        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        // 1. Patient role sees nothing (strictly clinician-facing internal form)
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  isReadOnly: true,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appointment & Clinical Provenance'), findsNothing);
        expect(
          find.text('Provider Verification & Pretreatment Discussion'),
          findsNothing,
        );

        // 2. Provider role sees all 4 sections, resolved summary rows, and hidden conditional branches until selected
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.provider,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appointment & Clinical Provenance'), findsOneWidget);
        expect(
          find.text('Provider Verification & Pretreatment Discussion'),
          findsOneWidget,
        );
        expect(find.text('Identity and authority'), findsOneWidget);
        expect(find.text('HU-1042-v1'), findsOneWidget);
        expect(find.text('Original paper signing date & time'), findsNothing);
        expect(
          find.text('Treating Provider Authenticated Signature'),
          findsNothing,
        );

        // 3. Conditional PDF generation: electronic-only submission omits external paper fields
        final electronicPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 25,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.provider,
            responses: const <String, dynamic>{
              'provider_discussion_note':
                  'Discussed Botox benefits, risks, alternatives, and resolved health update notes.',
              'external_paper_consent_used':
                  'No - Consent signed electronically in SkinSync',
              'provider_readiness_action': 'Confirm clinical readiness',
            },
            signatures: const <String, String>{
              'provider': 'Dr. Elena Rostova, MD',
            },
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.provider,
        );

        final externalPaperPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 25,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.provider,
            responses: const <String, dynamic>{
              'provider_discussion_note':
                  'Discussed Botox benefits, risks, alternatives, and verified paper consent.',
              'external_paper_consent_used':
                  'Yes - External paper consent uploaded',
              'external_consent_original_signed_at': '2026-10-24 13:15',
              'external_consent_verified_at': '2026-10-24 13:55',
              'provider_readiness_action': 'Confirm clinical readiness',
            },
            signatures: const <String, String>{
              'provider': 'Dr. Elena Rostova, MD',
            },
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.provider,
        );

        expect(String.fromCharCodes(electronicPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(externalPaperPdf.take(5)), '%PDF-');
        expect(externalPaperPdf.length, greaterThan(electronicPdf.length));
      },
    );

    testWidgets(
      'SS-024 Appointment Treatment Consent parses cleanly, enforces Accept vs Request changes branching, and generates valid PDFs',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-024_Appointment_Treatment_Consent_v1.1.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-024');
        expect(parsed.version, 'v1.1');
        expect(parsed.sections.length, 4);
        expect(FormContractValidator.validate(parsed), isEmpty);

        // JSON roundtrip fidelity
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);
        expect(
          roundtripped.sections[1].fields.first.tableConfig?.columns.length,
          3,
        );
        expect(
          roundtripped.sections[2].fields.first.tableConfig?.rows.length,
          4,
        );

        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        // 1. Default / Accept view renders scope table, 4 disclosures, attestations, and signature
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  initialValues: const <String, dynamic>{
                    'form.consent_action': 'Accept entire package and sign',
                  },
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appointment & Scope Details'), findsOneWidget);
        expect(find.text('Proposed Treatment Scope'), findsOneWidget);
        expect(
          find.text('Botox Cosmetic treatment - Frown lines'),
          findsOneWidget,
        );
        expect(find.text('Benefits / limitations'), findsOneWidget);
        expect(find.byType(SkinSyncSignaturePadField), findsOneWidget);
        expect(
          find.textContaining('Requested changes or questions for your provider'),
          findsNothing,
        );

        // 2. Selecting "Request changes" hides signature/attestations and shows revision request note
        final requestChangesOption = find.text('Request changes');
        await tester.ensureVisible(requestChangesOption);
        await tester.tap(requestChangesOption);
        await tester.pumpAndSettle();

        expect(find.text('Scope Revision Required'), findsOneWidget);
        expect(
          find.textContaining('Requested changes or questions for your provider'),
          findsOneWidget,
        );
        expect(find.byType(SkinSyncSignaturePadField), findsNothing);

        // 3. Valid PDF generation for signed acceptance & change-request submissions
        final acceptedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 24,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.consent_action': 'Accept entire package and sign',
              'form.consent_attestations': <String>[
                'I reviewed the complete appointment scope and applicable treatment information.',
                'I understand I can ask questions and discuss alternatives before treatment.',
                'I understand changes to the agreed scope require review and updated approval.',
                'I intend my electronic signature to record my acceptance of this appointment package.',
              ],
            },
            signatures: const <String, String>{'patient': 'Sarah Johnson'},
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );

        final changeRequestPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 24,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.submitted,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.consent_action': 'Request changes',
              'form.requested_changes_note':
                  'Please remove the additional brow area and keep frown lines only.',
            },
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );

        expect(String.fromCharCodes(acceptedPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(changeRequestPdf.take(5)), '%PDF-');
        expect(acceptedPdf.length, greaterThan(1000));
        expect(changeRequestPdf.length, greaterThan(1000));
      },
    );

    testWidgets(
      'SS-023 Photo and Media Release enforces separate publisher channels, decline/skip flow, and generates valid PDFs',
      (tester) async {
        tester.view.physicalSize = const Size(500, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-023_Patient_Photo_and_Media_Authorization_v1.0.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-023');
        expect(parsed.version, 'v1.0');
        expect(parsed.sections.length, 4);
        expect(FormContractValidator.validate(parsed), isEmpty);

        // JSON roundtrip fidelity
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);

        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        // 1. Default / Authorize view starts with publisher channel groups hidden until checked
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  initialValues: const <String, dynamic>{
                    'form.media_release_decision':
                        'Authorize Selected Promotional Uses and Sign',
                  },
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Photo and Media Release'), findsWidgets);
        expect(find.text('Choose What You Authorize'), findsOneWidget);
        expect(find.text('Clinic approved channels'), findsNothing);
        expect(find.text('SkinSync AI approved channels'), findsNothing);
        expect(find.byType(SkinSyncSignaturePadField), findsOneWidget);

        // 2. Checking Clinic publisher reveals Clinic channels while keeping SkinSync AI hidden
        final clinicPublisherOption = find.text(
          'I authorize the clinic to promote its services.',
        );
        await tester.ensureVisible(clinicPublisherOption);
        await tester.tap(clinicPublisherOption);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Clinic approved channels'),
          findsOneWidget,
        );
        expect(find.textContaining('SkinSync AI approved channels'), findsNothing);

        // 3. Selecting Decline / Skip hides publishers, identifying details, and signature
        final declineOption = find.text(
          'Decline / Skip Photo and Media Release',
        );
        await tester.ensureVisible(declineOption);
        await tester.tap(declineOption);
        await tester.pumpAndSettle();

        expect(
          find.text('Promotional Photo and Media Release Declined'),
          findsOneWidget,
        );
        expect(find.text('Identifying Details'), findsNothing);
        expect(find.byType(SkinSyncSignaturePadField), findsNothing);

        // 4. PDF generation for authorized vs declined submissions
        final authorizedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 23,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.media_release_decision':
                  'Authorize Selected Promotional Uses and Sign',
              'form.authorized_publishers': <String>[
                'I authorize the clinic to promote its services.',
              ],
              'form.clinic_channels': <String>['Website', 'Social media'],
              'form.clinic_paid_advertising': false,
              'form.identifying_details': <String>[
                'My recognizable face may appear as shown.',
              ],
            },
            signatures: const <String, String>{'patient': 'Sarah Johnson'},
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );

        final declinedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 23,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.submitted,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.media_release_decision':
                  'Decline / Skip Photo and Media Release',
            },
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );

        expect(String.fromCharCodes(authorizedPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(declinedPdf.take(5)), '%PDF-');
        expect(authorizedPdf.length, greaterThan(declinedPdf.length));
      },
    );

    testWidgets(
      'SS-020 Payment Policy Acknowledgment toggles optional processing fee, supports Agree vs Decline, and generates valid PDFs',
      (tester) async {
        final file = File(
          '../form_templates/SS-020_Payment_Policy_Acknowledgment_v1.0.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-020');
        expect(parsed.version, 'v1.0');
        expect(FormContractValidator.validate(parsed), isEmpty);

        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.sections.length, parsed.sections.length);
        expect(
          roundtripped.sections.expand((s) => s.fields).length,
          parsed.sections.expand((s) => s.fields).length,
        );

        final ctxFeeEnabled = FormWidgetLibraryCatalog.sampleFormContext();
        final ctxFeeDisabled = ctxFeeEnabled.copyWith(
          clinicData: <String, dynamic>{
            ...ctxFeeEnabled.clinicData,
            'processing_fee_enabled': 'false',
          },
        );

        // 1. Processing fee enabled -> Processing fees paragraph is visible, agreement + blank typed name visible
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss020_fee_enabled'),
                  formDefinition: roundtripped,
                  formContext: ctxFeeEnabled,
                  audienceRole: FormAudienceRole.patient,
                  initialValues: const <String, dynamic>{
                    'form.payment_policy_decision': 'Agree and book',
                  },
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment Policy Acknowledgment'), findsWidgets);
        expect(find.text('Payment for services'), findsOneWidget);
        expect(find.text('Processing fees'), findsOneWidget);
        expect(find.text('Deposits and refunds'), findsOneWidget);
        expect(find.text('Future policy changes'), findsOneWidget);
        expect(find.textContaining('Type your full name'), findsOneWidget);

        // 2. Selecting Decline and exit hides agreement checkbox and typed full name
        final declineOption = find.text('Decline and exit');
        await tester.ensureVisible(declineOption);
        await tester.tap(declineOption);
        await tester.pumpAndSettle();

        expect(find.text('Payment Policy Declined'), findsOneWidget);
        expect(find.textContaining('Type your full name'), findsNothing);

        // 3. Processing fee disabled -> Processing fees paragraph is omitted cleanly
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss020_fee_disabled'),
                  formDefinition: roundtripped,
                  formContext: ctxFeeDisabled,
                  audienceRole: FormAudienceRole.patient,
                  initialValues: const <String, dynamic>{
                    'form.payment_policy_decision': 'Agree and book',
                  },
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment for services'), findsOneWidget);
        expect(find.text('Processing fees'), findsNothing);
        expect(find.text('Deposits and refunds'), findsOneWidget);

        // 4. PDF generation for agreed (with fee) vs declined (fee disabled)
        final agreedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 20,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.payment_policy_decision': 'Agree and book',
              'form.payment_policy_agreement': <String>[
                'I have read and agree to the payment policy for {{clinic.name}}.',
              ],
              'form.typed_full_name': 'Sarah Johnson',
            },
          ),
          formContext: ctxFeeEnabled,
          audienceRole: FormAudienceRole.patient,
        );

        final declinedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 20,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.submitted,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.payment_policy_decision': 'Decline and exit',
            },
          ),
          formContext: ctxFeeDisabled,
          audienceRole: FormAudienceRole.patient,
        );

        expect(String.fromCharCodes(agreedPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(declinedPdf.take(5)), '%PDF-');
        expect(agreedPdf.length, greaterThan(declinedPdf.length));
      },
    );

    testWidgets(
      'SS-019 Appointment Policy Acknowledgment renders dynamic split fee table, optional processing fee, Agree vs Decline, and valid PDFs',
      (tester) async {
        final file = File(
          '../form_templates/SS-019_Appointment_Policy_Acknowledgment_v1.0.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(parsed.globalSku, 'SS-019');
        expect(parsed.version, 'v1.0');
        expect(FormContractValidator.validate(parsed), isEmpty);

        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.sections.length, parsed.sections.length);
        expect(
          roundtripped.sections.expand((s) => s.fields).length,
          parsed.sections.expand((s) => s.fields).length,
        );

        final baseCtx = FormWidgetLibraryCatalog.sampleFormContext();
        final splitFeeCtx = baseCtx.copyWith(
          clinicData: <String, dynamic>{
            ...baseCtx.clinicData,
            'processing_fee_enabled': 'false',
            'appointment_policy_fee_rows': <Map<String, dynamic>>[
              <String, dynamic>{
                'rule':
                    'Cancel or reschedule at least 24 hours before the visit',
                'fee': 'No fee',
              },
              <String, dynamic>{
                'rule': 'Cancel less than 24 hours before the visit',
                'fee': '\$75 fee may apply',
              },
              <String, dynamic>{
                'rule': 'Reschedule less than 24 hours before the visit',
                'fee': '\$50 fee may apply',
              },
              <String, dynamic>{
                'rule': 'Miss the visit without contacting the clinic',
                'fee': '\$100 fee may apply',
              },
            ],
          },
        );

        // 1. Default context -> 4-row fee table + processing fee note visible + Agree/Decline neither preselected
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss019_default'),
                  formDefinition: roundtripped,
                  formContext: baseCtx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appointment Policy Acknowledgment'), findsWidgets);
        expect(find.text('If your plans change'), findsOneWidget);
        expect(
          find.text('Cancel or reschedule at least 24 hours before the visit'),
          findsOneWidget,
        );
        expect(find.text('One appointment fee per visit'), findsOneWidget);
        expect(find.text('Credit card processing fee'), findsOneWidget);
        expect(find.textContaining('Type your full name'), findsOneWidget);

        // 2. Selecting Decline and exit hides agreement checkbox & typed full name
        final declineOption = find.text('Decline and exit');
        await tester.ensureVisible(declineOption);
        await tester.tap(declineOption);
        await tester.pumpAndSettle();

        expect(find.text('Appointment Policy Declined'), findsOneWidget);
        expect(find.textContaining('Type your full name'), findsNothing);

        // 3. Split fee context with processing fee disabled -> separate cancel/reschedule rows & no processing fee note
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss019_split_fees'),
                  formDefinition: roundtripped,
                  formContext: splitFeeCtx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Cancel less than 24 hours before the visit'),
          findsOneWidget,
        );
        expect(
          find.text('Reschedule less than 24 hours before the visit'),
          findsOneWidget,
        );
        expect(find.text('\$75 fee may apply'), findsOneWidget);
        expect(find.text('\$50 fee may apply'), findsOneWidget);
        expect(find.text('Credit card processing fee'), findsNothing);

        // 4. PDF generation for agreed vs declined submissions
        final agreedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 19,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.appointment_policy_decision': 'Agree and book',
              'form.appointment_policy_agreement': <String>[
                'I have read and agree to the appointment policy shown above for {{clinic.name}}, including when a fee may apply and how I can accept or decline future changes.',
              ],
              'form.typed_full_name': 'Sarah Johnson',
            },
          ),
          formContext: baseCtx,
          audienceRole: FormAudienceRole.patient,
        );

        final declinedPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: FormSubmissionModel(
            templateId: 19,
            templateVersion: roundtripped.version,
            status: FormSubmissionStatus.submitted,
            submittedByRole: FormAudienceRole.patient,
            responses: const <String, dynamic>{
              'form.appointment_policy_decision': 'Decline and exit',
            },
          ),
          formContext: splitFeeCtx,
          audienceRole: FormAudienceRole.patient,
        );

        expect(String.fromCharCodes(agreedPdf.take(5)), '%PDF-');
        expect(String.fromCharCodes(declinedPdf.take(5)), '%PDF-');
        expect(agreedPdf.length, greaterThan(declinedPdf.length));
      },
    );

    testWidgets(
      'SS-017 E-SIGN Consent enforces Open sample PDF access check, clinic fallback on failure, Sign and continue, and generates valid PDFs',
      (tester) async {
        tester.view.physicalSize = const Size(600, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-017_Consent_to_Electronic_Records_and_Signatures_v1.0.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(FormContractValidator.validate(parsed), isEmpty);
        expect(parsed.globalSku, 'SS-017');
        expect(parsed.version, 'v1.0');
        expect(parsed.submitLabel, 'Sign and continue');

        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.submitLabel, 'Sign and continue');
        expect(
          roundtripped.sections.expand((s) => s.fields).length,
          parsed.sections.expand((s) => s.fields).length,
        );

        final ctx = FormsBindingRegistry.samplePreviewContext();

        // 1. Failure path: onOpenSamplePdf returns false -> clinic contact fallback shown, submit blocked
        FormSubmissionResult? failedSubmission;
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss017_fail_flow'),
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  onOpenSamplePdf: (_, _) async => false,
                  onSubmissionResult: (res) => failedSubmission = res,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Consent to Electronic Records and Signatures'),
          findsWidgets,
        );
        expect(find.text('Sign and continue'), findsOneWidget);
        expect(find.text('Open sample PDF'), findsOneWidget);

        await tester.tap(find.text('Open sample PDF'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('+1 (310) 555-0199'),
          findsWidgets,
        );

        final failSubmitBtn = find.text('Sign and continue');
        await tester.ensureVisible(failSubmitBtn);
        await tester.tap(failSubmitBtn);
        await tester.pumpAndSettle();
        expect(failedSubmission, isNull);
        expect(
          find.text(
            'Please open the sample PDF and confirm that you can read it before signing.',
          ),
          findsOneWidget,
        );

        // 2. Success path with built-in in-memory sample PDF preview dialog
        FormSubmissionResult? signedSubmission;
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss017_success_flow'),
                  formDefinition: roundtripped,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  onSubmissionResult: (res) => signedSubmission = res,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open built-in sample PDF preview dialog & close it as readable
        await tester.tap(find.text('Open sample PDF'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Verified PDF document'), findsOneWidget);

        await tester.tap(find.text('Close sample PDF'));
        await tester.pumpAndSettle();
        expect(find.text('Sample Opened'), findsOneWidget);

        // Confirm readability checkbox
        final confirmCheckbox = find.byKey(
          const ValueKey('confirm_sample_pdf_field_sample_pdf_access_check'),
        );
        await tester.ensureVisible(confirmCheckbox);
        await tester.tap(confirmCheckbox);
        await tester.pumpAndSettle();

        // Type full name into blank signature field
        final nameField = find.widgetWithText(
          TextFormField,
          'Type full name',
        );
        await tester.ensureVisible(nameField);
        await tester.enterText(nameField, 'Sarah Johnson');
        await tester.pumpAndSettle();

        // Submit via "Sign and continue"
        final submitBtn = find.text('Sign and continue');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(signedSubmission, isNotNull);
        final accessAnswer =
            signedSubmission!.answers['form.sample_pdf_access_check']
                as Map<String, dynamic>;
        expect(accessAnswer['opened'], isTrue);
        expect(accessAnswer['confirmed'], isTrue);
        expect(accessAnswer['opened_at'], isNotNull);
        expect(accessAnswer['confirmed_at'], isNotNull);
        expect(signedSubmission!.answers['form.typed_full_name'], 'Sarah Johnson');

        // 3. Both sample access PDF and signed consent PDF produce valid %PDF- bytes
        final samplePdfBytes = await MedSpaPdfGenerator.generateSampleAccessPdf(
          formContext: ctx,
        );
        final signedPdfBytes = await signedSubmission!.generatePdfBytes();
        expect(String.fromCharCodes(samplePdfBytes.take(5)), '%PDF-');
        expect(String.fromCharCodes(signedPdfBytes.take(5)), '%PDF-');
        expect(samplePdfBytes.length, greaterThan(400));
        expect(signedPdfBytes.length, greaterThan(600));
      },
    );

    testWidgets(
      'SS-015 New Patient Intake Form parses, normalizes gender/title, applies conditional hiding, enforces staff review role, and generates PDF',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File(
          '../form_templates/SS-015_New_Patient_Intake_Form_v1.0.md',
        );
        expect(file.existsSync(), isTrue);

        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        expect(FormContractValidator.validate(parsed), isEmpty);
        expect(parsed.globalSku, 'SS-015');
        expect(parsed.version, 'v1.0');
        expect(parsed.submitLabel, 'Submit Intake Form');
        expect(parsed.sections.length, 14);

        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(
          roundtripped.sections.expand((s) => s.fields).length,
          parsed.sections.expand((s) => s.fields).length,
        );

        // Staff reviewer field is read-only for patient, editable for provider
        final staffField = roundtripped.sections
            .expand((s) => s.fields)
            .firstWhere((f) => f.id == 'fld_reviewed_by_staff');
        expect(
          FormsPermissionResolver.canEditField(
            staffField,
            FormAudienceRole.patient,
            false,
          ),
          isFalse,
        );
        expect(
          FormsPermissionResolver.canEditField(
            staffField,
            FormAudienceRole.provider,
            false,
          ),
          isTrue,
        );

        // Female context with backend "Female" / "Ms." strings -> Female Patients shown
        final baseCtx = FormsBindingRegistry.samplePreviewContext();
        final femaleCtx = baseCtx.copyWith(
          patientData: <String, dynamic>{
            ...baseCtx.patientData,
            'title': 'Ms.',
            'gender': 'Female',
          },
        );

        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss015_female_flow'),
                  formDefinition: roundtripped,
                  formContext: femaleCtx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('New Patient Intake Form'), findsWidgets);
        expect(find.text('Patient Information'), findsOneWidget);
        expect(find.text('Female Patients'), findsOneWidget);
        expect(find.text('Currently pregnant?'), findsOneWidget);

        // Male context -> Female Patients section automatically hidden
        final maleCtx = baseCtx.copyWith(
          patientData: <String, dynamic>{
            ...baseCtx.patientData,
            'gender': 'Male',
          },
        );
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss015_male_flow'),
                  formDefinition: roundtripped,
                  formContext: maleCtx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Female Patients'), findsNothing);
        expect(find.text('Currently pregnant?'), findsNothing);

        // Conditional hiding in renderer for PMH None, Current Medications None, Allergies No known allergies
        await tester.pumpWidget(
          _wrapDesktop(
            Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: const ValueKey('ss015_conditional_hide_flow'),
                  formDefinition: roundtripped,
                  formContext: femaleCtx,
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  initialValues: const <String, dynamic>{
                    'intake.pmh_none': 'Yes',
                    'intake.current_medications_status': <String>['None'],
                    'intake.allergies_selected': <String>['No known allergies'],
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Breast cancer'), findsOneWidget); // Only in Family History, hidden in PMH
        expect(find.text('Medication 1'), findsNothing);
        expect(find.text('Allergy and type of reaction'), findsNothing);

        // PDF generation with multiCheckbox + yesNo + dual signatures
        final submission = FormSubmissionModel(
          formId: 15,
          responses: const <String, dynamic>{
            'patient.title': 'Ms',
            'patient.first_name': 'Sarah',
            'patient.middle_initial': 'M',
            'patient.last_name': 'Johnson',
            'patient.date_of_birth': '1990-01-15',
            'patient.gender': 'F',
            'intake.preferred_contact_method': <String>['Cell', 'Email'],
            'intake.referral_sources': <String>['Google', 'Instagram'],
            'intake.hipaa_home_telephone': 'No',
            'intake.hipaa_cell_voicemail': 'Yes',
            'intake.anesthesia_problems': 'No',
            'intake.pmh_none': 'Yes',
            'intake.current_medications_status': <String>['None'],
            'intake.otc_aspirin': 'No',
            'intake.otc_blood_thinner': 'No',
            'intake.allergies_selected': <String>['No known allergies'],
            'intake.female_currently_pregnant': 'No',
            'intake.female_breastfeeding': 'No',
            'intake.reviewed_by_staff_name': 'Dr. Elena Rostova, MD',
          },
          signatures: const <String, String>{
            'intake.hipaa_patient_signature': 'Signed by Sarah Johnson',
            'intake.patient_guardian_signature': 'Signed by Sarah Johnson',
          },
        );

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtripped,
          submission: submission,
          formContext: femaleCtx,
          audienceRole: FormAudienceRole.patient,
        );
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
        expect(pdfBytes.length, greaterThan(1000));
      },
    );
  });
}
