import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

FormDefinitionModel _loadTemplate(String fileName) {
  final file = File('../form_templates/$fileName');
  expect(file.existsSync(), isTrue, reason: 'Missing template ${file.path}');
  return FormSchemaJsonImporter.parse(file.readAsStringSync());
}

void main() {
  group('Signature-free & conditional-signature final execution contract', () {
    test(
      'FormSubmissionModel.isFinalExecution is true for submitted signature-free forms and false for draft/partial',
      () {
        const submittedNoSigners = FormSubmissionModel(
          templateId: 18,
          templateVersion: 'v1.0',
          status: FormSubmissionStatus.submitted,
          requiredSigners: <FormSignerRole>[],
        );
        expect(submittedNoSigners.isFinalExecution, isTrue);
        expect(submittedNoSigners.toJson()['is_final'], isTrue);

        const inProgressNoSigners = FormSubmissionModel(
          templateId: 18,
          templateVersion: 'v1.0',
          status: FormSubmissionStatus.inProgress,
          requiredSigners: <FormSignerRole>[],
        );
        expect(inProgressNoSigners.isFinalExecution, isFalse);

        const partialMultiParty = FormSubmissionModel(
          templateId: 99,
          templateVersion: 'v1.0',
          status: FormSubmissionStatus.partiallySigned,
          requiredSigners: <FormSignerRole>[
            FormSignerRole.patient,
            FormSignerRole.provider,
          ],
          completedSigners: <FormSignerRole>[FormSignerRole.patient],
        );
        expect(partialMultiParty.isFinalExecution, isFalse);
      },
    );

    testWidgets(
      'SS-018 (signature-free, empty signing policy) emits shouldGenerateFinalPdf == true on patient submit',
      (tester) async {
        final ss018 = _loadTemplate(
          'SS-018_Privacy_Notice_and_Communication_Preferences_v1.0.md',
        );
        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? emitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: rendererKey,
                  formDefinition: ss018,
                  formContext: FormWidgetLibraryCatalog.sampleFormContext(),
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  initialValues: const <String, dynamic>{
                    'form.privacy_receipt_choice':
                        'I decline to acknowledge receipt. I may continue intake.',
                    'patient.clinic_preferred_phone': '(312) 555-0199',
                    'form.clinic_voicemail_preference': 'No voicemail',
                  },
                  onSubmissionResult: (r) => emitted = r,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(emitted, isNotNull);
        expect(emitted!.submission.status, FormSubmissionStatus.submitted);
        expect(emitted!.shouldGenerateFinalPdf, isTrue);
        expect(emitted!.submission.isFinalExecution, isTrue);
        expect(emitted!.submission.toJson()['is_final'], isTrue);
      },
    );

    testWidgets(
      'SS-018 with explicit signing_policy required_signers=[patient] still emits shouldGenerateFinalPdf == true',
      (tester) async {
        final ss018WithPolicy = _loadTemplate(
          'SS-018_Privacy_Notice_and_Communication_Preferences_v1.0.md',
        ).copyWith(
          signingPolicy: const FormSigningPolicy(
            requiredSigners: <FormSignerRole>[FormSignerRole.patient],
          ),
        );
        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? emitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: rendererKey,
                  formDefinition: ss018WithPolicy,
                  formContext: FormWidgetLibraryCatalog.sampleFormContext(),
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  initialValues: const <String, dynamic>{
                    'form.privacy_receipt_choice':
                        'I decline to acknowledge receipt. I may continue intake.',
                    'patient.clinic_preferred_phone': '(312) 555-0199',
                    'form.clinic_voicemail_preference': 'No voicemail',
                  },
                  onSubmissionResult: (r) => emitted = r,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(emitted, isNotNull);
        expect(emitted!.completedSigners, contains(FormSignerRole.patient));
        expect(emitted!.pendingSigners, isEmpty);
        expect(emitted!.shouldGenerateFinalPdf, isTrue);
        expect(emitted!.submission.status, FormSubmissionStatus.signed);
      },
    );

    testWidgets(
      'SS-024 Request changes branch (hidden patient signature pad) emits shouldGenerateFinalPdf == true',
      (tester) async {
        final ss024 = _loadTemplate(
          'SS-024_Appointment_Treatment_Consent_v1.1.md',
        );
        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? emitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: rendererKey,
                  formDefinition: ss024,
                  formContext: FormWidgetLibraryCatalog.sampleFormContext(),
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  initialValues: const <String, dynamic>{
                    'form.consent_action': 'Request changes',
                    'form.requested_changes_note':
                        'Please remove brow area before treatment.',
                  },
                  onSubmissionResult: (r) => emitted = r,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(emitted, isNotNull);
        expect(emitted!.completedSigners, contains(FormSignerRole.patient));
        expect(emitted!.pendingSigners, isEmpty);
        expect(emitted!.shouldGenerateFinalPdf, isTrue);
      },
    );

    testWidgets(
      'Multi-party [patient, provider] form remains partial (shouldGenerateFinalPdf == false) when patient submits',
      (tester) async {
        const multiPartyForm = FormDefinitionModel(
          id: 200,
          name: 'Multi-Party Attestation',
          version: 'v1.0',
          signingPolicy: FormSigningPolicy(
            requiredSigners: <FormSignerRole>[
              FormSignerRole.patient,
              FormSignerRole.provider,
            ],
          ),
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_1',
              title: 'Patient Ack',
              order: 1,
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'f_ack',
                  fieldKey: 'form.ack_note',
                  label: 'Patient Note',
                  type: FormDynamicFieldType.shortText,
                  isRequired: true,
                  order: 1,
                ),
                FormDynamicFieldModel(
                  id: 'f_patient_sig',
                  fieldKey: 'patient.signature',
                  label: 'Patient Signature',
                  type: FormDynamicFieldType.signature,
                  signerRole: FormSignerRole.patient,
                  isRequired: true,
                  visibility: ConditionalVisibilityRule(
                    dependsOnFieldKey: 'form.ack_note',
                    operator: VisibilityOperator.equals,
                    value: 'Require Drawn Signature',
                  ),
                  order: 2,
                ),
                FormDynamicFieldModel(
                  id: 'f_prov_sig',
                  fieldKey: 'provider.signature',
                  label: 'Provider Signature',
                  type: FormDynamicFieldType.signature,
                  signerRole: FormSignerRole.provider,
                  isRequired: true,
                  order: 3,
                ),
              ],
            ),
          ],
        );

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? emitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormRenderer(
                  key: rendererKey,
                  formDefinition: multiPartyForm,
                  formContext: FormWidgetLibraryCatalog.sampleFormContext(),
                  audienceRole: FormAudienceRole.patient,
                  shrinkWrap: true,
                  initialValues: const <String, dynamic>{
                    'form.ack_note': 'Acknowledged',
                  },
                  onSubmissionResult: (r) => emitted = r,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(emitted, isNotNull);
        expect(emitted!.completedSigners, contains(FormSignerRole.patient));
        expect(emitted!.pendingSigners, <FormSignerRole>[
          FormSignerRole.provider,
        ]);
        expect(emitted!.shouldGenerateFinalPdf, isFalse);
        expect(
          emitted!.submission.status,
          FormSubmissionStatus.partiallySigned,
        );
      },
    );

    test(
      'FormDefinitionModel and FormSubmissionModel do not promote subcategory signed_by into requiredSigners',
      () {
        final def = FormDefinitionModel.fromJson(<String, dynamic>{
          'id': 175,
          'name': 'Notice of Privacy Practices & Communication Preferences',
          'global_sku': 'SS-018',
          'signed_by': <String>['patient', 'provider'],
          'sections': <Map<String, dynamic>>[],
        });

        expect(def.signingPolicy, isNull);
        expect(def.effectiveRequiredSigners, isEmpty);

        final sub = FormSubmissionModel.fromJson(<String, dynamic>{
          'submission_id': 'sub_175',
          'template_id': 175,
          'signed_by': <String>['patient', 'provider'],
        });

        expect(sub.requiredSigners, isEmpty);
      },
    );
  });
}
