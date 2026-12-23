import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

Widget _wrapTestApp(Widget child) {
  return ScreenUtilPlusInit(
    designSize: const Size(600, 1800),
    builder: (_, _) => MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('New Patient Intake v1.2 (SS-NPI-V12) SDK & Template Tests', () {
    test('Markdown template is pure fenced JSON with ASCII punctuation and 0 contract issues', () {
      final file = File('../form_templates/SkinSync_New_Patient_Intake.md');
      expect(file.existsSync(), isTrue);

      final raw = file.readAsStringSync().trim();
      expect(raw.startsWith('```json'), isTrue);
      expect(raw.endsWith('```'), isTrue);
      // Enforce ASCII punctuation only (no smart quotes or em-dashes).
      expect(raw.contains('\u2018'), isFalse);
      expect(raw.contains('\u2019'), isFalse);
      expect(raw.contains('\u201C'), isFalse);
      expect(raw.contains('\u201D'), isFalse);
      expect(raw.contains('\u2014'), isFalse);

      final parsed = FormSchemaJsonImporter.parse(raw);
      expect(parsed.name, 'New Patient Intake');
      expect(parsed.globalSku, 'SS-NPI-V12');
      expect(parsed.version, 'v1.2');
      expect(parsed.categoryKey, FormPrimaryCategory.skinsyncToPatient.value);
      expect(parsed.customCategory, 'Patient Intake');
      expect(parsed.submitLabel, 'Confirm & Save Intake');
      expect(
        parsed.supportedContexts,
        containsAll(<FormContextType>[
          FormContextType.patient,
          FormContextType.patientOnboarding,
        ]),
      );

      // CreateNewFormDialog delivery & signing policy checks
      final dp = parsed.deliveryPolicy;
      expect(dp, isNotNull);
      expect(dp!.targetApp, FormTargetApp.patientApp);
      expect(dp.triggerPoint, FormTriggerPoint.patientSignupOnboarding);
      expect(dp.scope, FormSigningScope.patientGlobal);
      expect(dp.frequency, FormSigningFrequency.oncePerVersion);
      expect(dp.resignOnVersionBump, isTrue);
      expect(dp.isBlocking, isFalse);

      final sp = parsed.signingPolicy;
      expect(sp, isNotNull);
      expect(sp!.requiredSigners, equals(<FormSignerRole>[FormSignerRole.patient]));
      expect(sp.lockOnAllRequiredSigned, isTrue);
      expect(sp.lockSignerFieldsAfterSign, isTrue);

      // Zero contract issues and zero duplicate keys
      expect(FormContractValidator.validate(parsed), isEmpty);
      expect(parsed.duplicateFieldKeys, isEmpty);
      expect(parsed.sections.length, 9);

      // Roundtrip preserves editable DataTableConfig attributes
      final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
      expect(roundtripped.fieldCount, parsed.fieldCount);
      final condField = roundtripped.sections
          .expand((s) => s.fields)
          .firstWhere((f) => f.effectiveFieldKey == 'clinical.conditions_entries');
      expect(condField.tableConfig?.allowUserEditing, isTrue);
      expect(condField.tableConfig?.addRowLabel, 'Add Medical Condition');
      expect(condField.tableConfig?.minRows, 1);
      expect(condField.tableConfig?.columns.length, 3);
      expect(condField.tableConfig?.columns.first.placeholder, isNotEmpty);

      // Attestation compliance guardrail: neverPrecheck == true
      final attestField = roundtripped.sections
          .expand((s) => s.fields)
          .firstWhere((f) => f.effectiveFieldKey == 'patient_accuracy_attestation');
      expect(attestField.attestationConfig?.neverPrecheck, isTrue);
      expect(attestField.attestationConfig?.requireAll, isTrue);
    });

    test('FormContextHolder resolves all new PatientProfileKey aliases cleanly', () {
      const ctx = FormContextHolder(
        patientData: <String, dynamic>{
          'id_document_status': 'On file',
          'insurance_card_status': 'Both sides',
          'payment_mode': 'Insurance',
          'insurance_payer': 'Aetna PPO',
          'member_id': 'AET-12345',
          'insurance_group': 'GRP-99',
          'policyholder_name': 'Jane Doe',
          'policyholder_dob': '02/03/1988',
          'policyholder_relationship': 'Self',
          'emergency_name': 'John Doe',
          'emergency_relationship': 'Spouse',
          'emergency_phone': '(312) 555-0188',
        },
      );

      expect(ctx.resolveValue('patient.photo_id_status'), 'On file');
      expect(ctx.resolveValue('patient.insurance_card_status'), 'Both sides');
      expect(ctx.resolveValue('patient.payment_preference'), 'Insurance');
      expect(ctx.resolveValue('patient.insurance_insurer'), 'Aetna PPO');
      expect(ctx.resolveValue('patient.insurance_member_id'), 'AET-12345');
      expect(ctx.resolveValue('patient.insurance_group_number'), 'GRP-99');
      expect(ctx.resolveValue('patient.insurance_policyholder_name'), 'Jane Doe');
      expect(ctx.resolveValue('patient.insurance_policyholder_dob'), '02/03/1988');
      expect(ctx.resolveValue('patient.insurance_policyholder_relationship'), 'Self');
      expect(ctx.resolveValue('patient.emergency_contact_name'), 'John Doe');
      expect(ctx.resolveValue('patient.emergency_contact_relationship'), 'Spouse');
      expect(ctx.resolveValue('patient.emergency_contact_phone'), '(312) 555-0188');
    });

    test('FormsValidationEngine validates editable DataTableConfig minRows', () {
      const editableTableField = FormDynamicFieldModel(
        id: 'tbl_cond',
        fieldKey: 'clinical.conditions_entries',
        type: FormDynamicFieldType.dynamicDataTable,
        label: 'Medical conditions list',
        isRequired: true,
        isReadOnly: false,
        tableConfig: DataTableConfig(
          allowUserEditing: true,
          minRows: 1,
          columns: <DataTableColumnSpec>[
            DataTableColumnSpec(key: 'condition', header: 'Condition'),
            DataTableColumnSpec(key: 'status', header: 'Current or past'),
          ],
        ),
      );

      expect(FormsValidationEngine.validateField(editableTableField, null), isNotNull);
      expect(
        FormsValidationEngine.validateField(editableTableField, <Map<String, String>>[
          <String, String>{'condition': '', 'status': ''},
        ]),
        isNotNull,
      );
      expect(
        FormsValidationEngine.validateField(editableTableField, <Map<String, String>>[
          <String, String>{'condition': 'Rosacea', 'status': 'Current'},
        ]),
        isNull,
      );
    });

    testWidgets(
      'SkinSyncFormRenderer renders Intake v1.2, toggles Self-pay insurance visibility, edits table rows, and generates PDF',
      (tester) async {
        tester.view.physicalSize = const Size(600, 1800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final file = File('../form_templates/SkinSync_New_Patient_Intake.md');
        final parsed = FormSchemaJsonImporter.parse(file.readAsStringSync());
        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        Map<String, dynamic> latestValues = <String, dynamic>{};

        await tester.pumpWidget(
          _wrapTestApp(
            SingleChildScrollView(
              child: SkinSyncFormRenderer(
                formDefinition: parsed,
                formContext: ctx,
                audienceRole: FormAudienceRole.patient,
                shrinkWrap: true,
                onValuesChanged: (v) => latestValues = v,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sample context defaults payment_preference to Insurance -> Insurer visible.
        expect(find.text('Identity and Payment (From My Profile)'), findsOneWidget);
        expect(find.text('Insurer'), findsOneWidget);
        expect(find.text('Blue Cross Blue Shield'), findsOneWidget);

        // Switching to Self-pay hides all read-only Insurance detail fields.
        await tester.ensureVisible(find.text('Self-pay'));
        await tester.tap(find.text('Self-pay'));
        await tester.pumpAndSettle();
        expect(find.text('Insurer'), findsNothing);
        expect(find.text('Member ID'), findsNothing);

        // Prior reaction details hidden initially; shown on Yes or Not sure; hidden on No.
        expect(
          find.textContaining(
            'Treatment or product, reaction, date and whether it resolved',
          ),
          findsNothing,
        );
        await tester.ensureVisible(find.text('Yes'));
        await tester.tap(find.text('Yes'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Treatment or product, reaction, date and whether it resolved',
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('No'));
        await tester.tap(find.text('No'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'Treatment or product, reaction, date and whether it resolved',
          ),
          findsNothing,
        );

        // Select "Listed below" for Medical Conditions -> editable table appears.
        await tester.ensureVisible(find.text('Listed below').first);
        await tester.tap(find.text('Listed below').first);
        await tester.pumpAndSettle();

        expect(find.text('Add Medical Condition'), findsOneWidget);
        final condCell = find.byKey(
          const ValueKey('cell_field_medical_conditions_table_0_0_condition'),
        );
        expect(condCell, findsOneWidget);
        await tester.ensureVisible(condCell);
        await tester.enterText(condCell, 'Mild rosacea');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Add Medical Condition'));
        await tester.tap(find.text('Add Medical Condition'));
        await tester.pumpAndSettle();

        final rows = latestValues['clinical.conditions_entries'] as List<dynamic>?;
        expect(rows, isNotNull);
        expect(rows!.length, 2);
        expect((rows.first as Map)['condition'], 'Mild rosacea');

        // Generate A4 PDF with submitted editable clinical tables.
        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: parsed,
          submission: FormSubmissionModel(
            templateId: 120,
            templateVersion: parsed.version,
            status: FormSubmissionStatus.signed,
            submittedByRole: FormAudienceRole.patient,
            responses: <String, dynamic>{
              'patient.first_name': 'Sarah',
              'patient.last_name': 'Johnson',
              'patient.payment_preference': 'Insurance',
              'medical_conditions_status': 'Listed below',
              'clinical.conditions_entries': <Map<String, String>>[
                <String, String>{
                  'condition': 'Mild rosacea',
                  'status': 'Current',
                  'details': 'Mild facial flushing since 2022',
                },
              ],
              'surgeries_treatments_status': 'None',
              'prior_treatment_reaction': 'No',
              'medications_status': 'I take none',
              'allergies_status': 'No known allergies',
            },
            signatures: const <String, String>{'patient': 'Sarah Johnson'},
          ),
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
        expect(pdfBytes.length, greaterThan(1500));
      },
    );
  });
}
