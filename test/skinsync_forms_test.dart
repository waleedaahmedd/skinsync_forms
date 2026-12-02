import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  group('SkinSync Forms Engine Tests', () {
    test('FormSchema Serialization & Deserialization', () {
      final field = FormDynamicFieldModel(
        fieldId: 'f1',
        label: 'Patient Full Name',
        fieldType: FormDynamicFieldType.shortText,
        key: 'patient.full_name',
        isRequired: true,
      );

      final section = FormSectionModel(
        sectionId: 'sec1',
        title: 'Personal Information',
        fields: [field],
      );

      final definition = FormDefinitionModel(
        id: 1,
        title: 'Intake Form',
        categoryKey: 'patient_intake',
        sections: [section],
      );

      final json = definition.toJson();
      final parsed = FormDefinitionModel.fromJson(json);

      expect(parsed.id, equals(1));
      expect(parsed.name, equals('Intake Form'));
      expect(parsed.title, equals('Intake Form'));
      expect(parsed.sections.length, equals(1));
      expect(parsed.sections.first.fields.first.id, equals('f1'));
      expect(
        parsed.sections.first.fields.first.label,
        equals('Patient Full Name'),
      );
      expect(parsed.sections.first.fields.first.isRequired, isTrue);
    });

    test('PatientProfileKey, Template Parser & Context Resolution', () {
      expect(PatientProfileKey.doctorName.sampleValue, isNotEmpty);
      expect(PatientProfileKey.documentSignedDate.sampleValue, isNotEmpty);
      expect(PatientProfileKey.appointmentKey.sampleValue, isNotEmpty);

      final context = FormContextHolder(
        patientData: {'full_name': 'Jane Doe', 'email': 'jane@example.com'},
        clinicData: {'name': 'SkinSync Beverly Hills'},
      );

      final resolvedName = context.resolveValue('patient.full_name');
      expect(resolvedName, equals('Jane Doe'));

      final parsed = FormsBindingResolver.parseTemplateString(
        'Welcome {{patient.full_name}} to {{clinic.name}}!',
        context,
      );
      expect(parsed, equals('Welcome Jane Doe to SkinSync Beverly Hills!'));

      final sampleParsed = FormTemplateParser.parse(
        'Provider: {{doctor.name}}',
      );
      expect(sampleParsed, contains(PatientProfileKey.doctorName.sampleValue));
    });

    test('Validation Engine Tests', () {
      final requiredField = FormDynamicFieldModel(
        fieldId: 'f2',
        label: 'Email Address',
        fieldType: FormDynamicFieldType.email,
        isRequired: true,
      );

      final errEmpty = FormsValidationEngine.validateField(requiredField, null);
      expect(errEmpty, isNotNull);

      final errInvalid = FormsValidationEngine.validateField(
        requiredField,
        'notanemail',
      );
      expect(errInvalid, isNotNull);

      final errValid = FormsValidationEngine.validateField(
        requiredField,
        'test@skinsync.ai',
      );
      expect(errValid, isNull);
    });

    test('Conditional Logic Engine Tests', () {
      const rule = ConditionalVisibilityRule(
        dependsOnFieldKey: 'had_surgery',
        operator: VisibilityOperator.equals,
        targetValue: 'Yes',
      );

      final hiddenWhenNo = FormsConditionalEngine.evaluateVisibility(
        rule,
        {'had_surgery': 'No'},
      );
      expect(hiddenWhenNo, isFalse);

      final shownWhenYes = FormsConditionalEngine.evaluateVisibility(
        rule,
        {'had_surgery': 'Yes'},
      );
      expect(shownWhenYes, isTrue);
    });

    test('TreatmentPlanLineItemModel & FormSubmissionModel roundtrip', () {
      const item = TreatmentPlanLineItemModel(
        lineId: 'item_1',
        treatmentId: 'trt_1',
        treatmentName: 'Botox Cosmetic',
        treatmentSku: 'TRT-BOTOX',
        areaIds: ['forehead'],
        areaNames: ['Forehead'],
        productId: 'prd_1',
        productName: 'Botox 100U',
        lotNumber: 'LOT-42',
        expirationDate: '2028-01-01',
        quantity: 20,
        unit: 'units',
        unitPrice: 14,
        estimatedSessions: 1,
      );
      expect(item.lineTotal, equals(280));

      final submission = FormSubmissionModel(
        submissionId: 'sub_1',
        templateId: 10,
        templateVersion: 'v2.0',
        status: FormSubmissionStatus.signed,
        responses: const {'f1': 'Jane Doe'},
      );
      final parsed = FormSubmissionModel.fromJson(submission.toJson());
      expect(parsed.submissionId, equals('sub_1'));
      expect(parsed.templateId, equals(10));
      expect(parsed.status, equals(FormSubmissionStatus.signed));
      expect(parsed.responses['f1'], equals('Jane Doe'));
    });
  });

  group('SkinSync Forms UI Kit Widgets', () {
    testWidgets('SkinSyncFormRenderer renders with skinsync_ui_kit', (
      tester,
    ) async {
      final definition = FormDefinitionModel(
        id: 1,
        name: 'Pre-Treatment Intake',
        description: 'Review details below.',
        sections: [
          FormSectionModel(
            sectionId: 's1',
            title: 'Patient Info',
            fields: [
              FormDynamicFieldModel(
                fieldId: 'full_name',
                label: 'Full Name',
                fieldType: FormDynamicFieldType.shortText,
                isRequired: true,
              ),
              FormDynamicFieldModel(
                fieldId: 'consent',
                label: 'I agree to the terms',
                fieldType: FormDynamicFieldType.singleCheckbox,
                isRequired: true,
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ScreenUtilPlusInit(
          designSize: const Size(390, 844),
          minTextAdapt: true,
          builder: (context, child) => MaterialApp(
            theme: AppTheme.lightTheme(context),
            home: Scaffold(
              body: SkinSyncFormRenderer(
                formDefinition: definition,
                formContext: const FormContextHolder(),
                initialValues: const {'full_name': 'Jane Doe'},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pre-Treatment Intake'), findsOneWidget);
      expect(find.text('Patient Info'), findsOneWidget);
      expect(find.text('Full Name *'), findsOneWidget);
      expect(find.text('I agree to the terms *'), findsOneWidget);
    });

    testWidgets('SkinSyncFormBuilder renders with skinsync_ui_kit', (
      tester,
    ) async {
      final definition = FormDefinitionModel(
        id: 2,
        name: 'Consent Builder',
        sections: [
          FormSectionModel(
            sectionId: 's1',
            title: 'Section 1',
            fields: const [],
          ),
        ],
      );

      await tester.pumpWidget(
        ScreenUtilPlusInit(
          designSize: const Size(1440, 900),
          minTextAdapt: true,
          builder: (context, child) => MaterialApp(
            theme: AppTheme.lightTheme(context),
            home: SkinSyncFormBuilder(
              initialDefinition: definition,
              onSaveDraft: (_) {},
              onPublish: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Consent Builder'), findsOneWidget);
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Publish'), findsOneWidget);
    });

    test('FormPrimaryCategory defines all 9 primary categories', () {
      expect(FormPrimaryCategory.values.length, equals(9));
      expect(FormPrimaryCategory.valuesList.length, equals(9));
      expect(
        FormPrimaryCategory.fromValue('clinic_to_patient'),
        equals(FormPrimaryCategory.clinicToPatient),
      );
      expect(
        FormPrimaryCategory.fromValue('employee_hr'),
        equals(FormPrimaryCategory.employeeHr),
      );
      expect(
        FormPrimaryCategory.tryFromValue(FormPrimaryCategory.allDocumentsValue),
        isNull,
      );
      expect(FormPrimaryCategory.internalCompliance.allowsExternalPublish, isFalse);
      expect(FormPrimaryCategory.websitePublicPolicies.allowsExternalPublish, isTrue);
    });
  });
}
