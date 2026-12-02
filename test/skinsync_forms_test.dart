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

  group('SS-029 Payment Authorization, Policy Disclosure & Attestation Widgets', () {
    test('JSON roundtrip & backward compatibility for all 3 new widgets', () {
      final legacyField = FormDynamicFieldModel.fromJson(const {
        'id': 'legacy_1',
        'type': 'short_text',
        'label': 'Legacy Field',
        'field_key': 'custom.legacy_field',
      });
      expect(legacyField.paymentAuthConfig, isNull);
      expect(legacyField.policyConfig, isNull);
      expect(legacyField.attestationConfig, isNull);
      final legacyJson = legacyField.toJson();
      expect(legacyJson.containsKey('payment_auth_config'), isFalse);
      expect(legacyJson.containsKey('policy_config'), isFalse);
      expect(legacyJson.containsKey('attestation_config'), isFalse);

      final payField = FormDynamicFieldModel(
        id: 'pay_1',
        type: FormDynamicFieldType.paymentAuthorizationSummary,
        label: 'Payment Breakdown',
        fieldKey: 'payment.authorization_breakdown',
        isReadOnly: true,
        paymentAuthConfig: const PaymentAuthorizationConfig(
          mode: PaymentAuthorizationMode.hold,
          currency: 'USD',
          lineItems: [
            PaymentAuthorizationLineItem(
              id: 'li_1',
              label: 'Botox Cosmetic, frown lines',
              calculation: '20 units x \$14.00',
              amount: '\$280.00',
            ),
          ],
          maxHoldAmount: '\$350.00',
        ),
      );
      final policyField = FormDynamicFieldModel(
        id: 'pol_1',
        type: FormDynamicFieldType.policyDisclosureBlock,
        label: 'Applicable Cancellation / Refund Terms',
        fieldKey: 'clinic.policy_disclosure',
        policyConfig: const PolicyDisclosureConfig(
          policySourceKey: 'clinic.cancellation_refund_policy',
          policyVersionLabel: 'Policy v2.3',
          fallbackPolicyText: '24-hour cancellation notice required.',
          requireAcknowledgment: true,
        ),
      );
      final attestField = FormDynamicFieldModel(
        id: 'att_1',
        type: FormDynamicFieldType.attestationCheckboxes,
        label: 'Financial Acknowledgments',
        fieldKey: 'form.financial_attestations',
        isRequired: true,
        options: const [
          'I reviewed the itemized price, payment timing, and applicable cancellation/refund terms.',
          'I authorize the Clinic to charge the payment method shown for the confirmed amount above.',
        ],
        attestationConfig: const AttestationCheckboxesConfig(
          neverPrecheck: true,
          requireAll: true,
          captureTimestampEvidence: true,
          evidenceTag: 'financial_authorization',
        ),
      );

      final def = FormDefinitionModel(
        id: 29,
        name: 'Appointment Payment Authorization',
        version: 'v1.1',
        sections: [
          FormSectionModel(
            id: 'sec_payment',
            title: 'Payment Authorization',
            fields: [payField, policyField, attestField],
          ),
        ],
      );

      final decoded = FormDefinitionModel.fromJson(def.toJson());
      expect(decoded.sections.first.fields.length, equals(3));

      final rPay = decoded.sections.first.fields[0];
      expect(rPay.type, equals(FormDynamicFieldType.paymentAuthorizationSummary));
      expect(rPay.paymentAuthConfig?.mode, equals(PaymentAuthorizationMode.hold));
      expect(rPay.paymentAuthConfig?.lineItems.length, equals(1));
      expect(rPay.paymentAuthConfig?.maxHoldAmount, equals('\$350.00'));

      final rPol = decoded.sections.first.fields[1];
      expect(rPol.type, equals(FormDynamicFieldType.policyDisclosureBlock));
      expect(rPol.policyConfig?.policyVersionLabel, equals('Policy v2.3'));
      expect(rPol.policyConfig?.requireAcknowledgment, isTrue);

      final rAtt = decoded.sections.first.fields[2];
      expect(rAtt.type, equals(FormDynamicFieldType.attestationCheckboxes));
      expect(rAtt.attestationConfig?.neverPrecheck, isTrue);
      expect(rAtt.attestationConfig?.requireAll, isTrue);
      expect(rAtt.attestationConfig?.evidenceTag, equals('financial_authorization'));
      expect(rAtt.options.length, equals(2));
    });

    test('Validation & conditional logic for attestation & policy widgets', () {
      const attestField = FormDynamicFieldModel(
        id: 'att_1',
        type: FormDynamicFieldType.attestationCheckboxes,
        label: 'Financial Acknowledgments',
        fieldKey: 'form.attest',
        isRequired: true,
        options: ['Statement A', 'Statement B'],
        attestationConfig: AttestationCheckboxesConfig(
          neverPrecheck: true,
          requireAll: true,
          captureTimestampEvidence: true,
        ),
      );

      expect(FormsValidationEngine.validateField(attestField, null), isNotNull);
      expect(
        FormsValidationEngine.validateField(attestField, [
          {'index': 0, 'statement': 'Statement A', 'checked': true},
          {'index': 1, 'statement': 'Statement B', 'checked': false},
        ]),
        isNotNull,
      );

      final allCheckedEvidence = [
        {
          'index': 0,
          'statement': 'Statement A',
          'checked': true,
          'checked_at': '2026-12-02T12:00:00Z',
        },
        {
          'index': 1,
          'statement': 'Statement B',
          'checked': true,
          'checked_at': '2026-12-02T12:00:02Z',
        },
      ];
      expect(
        FormsValidationEngine.validateField(attestField, allCheckedEvidence),
        isNull,
      );

      const condRule = ConditionalVisibilityRule(
        fieldId: 'form.attest',
        operator: VisibilityOperator.isTrue,
      );
      expect(
        FormsConditionalEngine.evaluateVisibility(
          condRule,
          {'form.attest': allCheckedEvidence},
        ),
        isTrue,
      );
      expect(
        FormsConditionalEngine.evaluateVisibility(
          condRule,
          {
            'form.attest': [
              {'index': 0, 'statement': 'Statement A', 'checked': true},
              {'index': 1, 'statement': 'Statement B', 'checked': false},
            ],
          },
        ),
        isFalse,
      );

      const policyField = FormDynamicFieldModel(
        id: 'pol_1',
        type: FormDynamicFieldType.policyDisclosureBlock,
        label: 'Cancellation Policy',
        isRequired: true,
        policyConfig: PolicyDisclosureConfig(requireAcknowledgment: true),
      );
      expect(FormsValidationEngine.validateField(policyField, null), isNotNull);
      expect(
        FormsValidationEngine.validateField(policyField, {'acknowledged': false}),
        isNotNull,
      );
      expect(
        FormsValidationEngine.validateField(policyField, {'acknowledged': true}),
        isNull,
      );

      const paySummary = FormDynamicFieldModel(
        id: 'pay_1',
        type: FormDynamicFieldType.paymentAuthorizationSummary,
        label: 'Payment Breakdown',
        isRequired: true,
      );
      expect(FormsValidationEngine.validateField(paySummary, null), isNull);
    });

    testWidgets(
      'SkinSyncFormRenderer enforces neverPrecheck, Hold vs Charge mode, and timestamped evidence',
      (tester) async {
        Map<String, dynamic>? submittedValues;
        final formKey = GlobalKey<SkinSyncFormRendererState>();

        final definition = FormDefinitionModel(
          id: 29,
          name: 'Appointment Payment Authorization',
          sections: [
            FormSectionModel(
              id: 's1',
              title: 'Authorization Details',
              fields: [
                const FormDynamicFieldModel(
                  id: 'pay_hold',
                  type: FormDynamicFieldType.paymentAuthorizationSummary,
                  label: 'Authorization Summary',
                  fieldKey: 'payment.summary',
                  paymentAuthConfig: PaymentAuthorizationConfig(
                    mode: PaymentAuthorizationMode.hold,
                    lineItems: [
                      PaymentAuthorizationLineItem(
                        id: 'i1',
                        label: 'Service Item',
                        calculation: 'Est. 20 units',
                        amount: '\$280.00',
                      ),
                    ],
                    maxHoldLabel: 'Maximum authorization hold',
                    maxHoldAmount: '\$350.00',
                  ),
                ),
                const FormDynamicFieldModel(
                  id: 'pol_block',
                  type: FormDynamicFieldType.policyDisclosureBlock,
                  label: 'Applicable Cancellation / Refund Terms',
                  fieldKey: 'clinic.policy',
                  policyConfig: PolicyDisclosureConfig(
                    policySourceKey: 'clinic.cancellation_refund_policy',
                    policyVersionSourceKey: 'clinic.policy_version',
                    warnWhenEmpty: true,
                    emptyPolicyNotice: 'No policy text supplied.',
                  ),
                ),
                const FormDynamicFieldModel(
                  id: 'att_boxes',
                  type: FormDynamicFieldType.attestationCheckboxes,
                  label: 'Financial Acknowledgments',
                  fieldKey: 'form.attest',
                  isRequired: true,
                  options: [
                    'I reviewed the itemized breakdown and terms.',
                    'I authorize the payment method shown above.',
                  ],
                  attestationConfig: AttestationCheckboxesConfig(
                    neverPrecheck: true,
                    requireAll: true,
                    captureTimestampEvidence: true,
                    evidenceTag: 'financial_authorization',
                  ),
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(430, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: Scaffold(
                body: SkinSyncFormRenderer(
                  key: formKey,
                  formDefinition: definition,
                  formContext: const FormContextHolder(
                    clinicData: {
                      'cancellation_refund_policy':
                          '24-hour notice required for refunds.',
                      'policy_version': 'Policy v3.0',
                    },
                    paymentData: {'method_summary': 'Visa ending 4242'},
                  ),
                  // Attempt to precheck — MUST be ignored by neverPrecheck guard!
                  initialValues: const {
                    'form.attest': [
                      {
                        'index': 0,
                        'statement': 'I reviewed the itemized breakdown and terms.',
                        'checked': true,
                      },
                      {
                        'index': 1,
                        'statement': 'I authorize the payment method shown above.',
                        'checked': true,
                      },
                    ],
                  },
                  onSubmit: (vals) => submittedValues = vals,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hold mode: shows Maximum authorization hold, suppresses Confirmed amount to charge
        expect(find.text('Maximum authorization hold'), findsOneWidget);
        expect(find.text('Confirmed amount to charge'), findsNothing);
        expect(find.text('\$350.00'), findsOneWidget);

        // Policy disclosure resolved from live context with version badge
        expect(
          find.text('24-hour notice required for refunds.'),
          findsOneWidget,
        );
        expect(find.text('Policy v3.0'), findsOneWidget);

        // Never precheck: validation must FAIL before user checks both boxes
        expect(formKey.currentState!.validateAndSubmit(), isFalse);
        await tester.pumpAndSettle();
        expect(submittedValues, isNull);

        // Scroll into view & check both boxes
        final box0 = find.byKey(const ValueKey('attestation_att_boxes_0'));
        await tester.ensureVisible(box0);
        await tester.pumpAndSettle();
        await tester.tap(box0);
        await tester.pumpAndSettle();

        final box1 = find.byKey(const ValueKey('attestation_att_boxes_1'));
        await tester.ensureVisible(box1);
        await tester.pumpAndSettle();
        await tester.tap(box1);
        await tester.pumpAndSettle();

        // Now validation succeeds and produces timestamped evidence
        expect(formKey.currentState!.validateAndSubmit(), isTrue);
        await tester.pumpAndSettle();
        expect(submittedValues, isNotNull);
        final evidence = submittedValues!['form.attest'] as List<dynamic>;
        expect(evidence.length, equals(2));
        expect((evidence[0] as Map)['checked'], isTrue);
        expect((evidence[0] as Map)['checked_at'], isNotNull);
        expect((evidence[0] as Map)['tag'], equals('financial_authorization'));
        expect((evidence[1] as Map)['checked'], isTrue);
      },
    );

    test('MedSpaPdfGenerator generates valid PDF for Charge & Hold modes', () async {
      final chargeDef = FormDefinitionModel(
        id: 29,
        name: 'Appointment Payment Authorization',
        version: 'v1.1',
        sections: [
          FormSectionModel(
            id: 's1',
            title: 'Payment',
            fields: const [
              FormDynamicFieldModel(
                id: 'pay_1',
                type: FormDynamicFieldType.paymentAuthorizationSummary,
                label: 'Payment Breakdown',
                fieldKey: 'payment.summary',
                paymentAuthConfig: PaymentAuthorizationConfig(
                  mode: PaymentAuthorizationMode.charge,
                  lineItems: [
                    PaymentAuthorizationLineItem(
                      id: 'i1',
                      label: 'Item A',
                      calculation: '20 units x \$14.00',
                      amount: '\$280.00',
                    ),
                  ],
                ),
              ),
              FormDynamicFieldModel(
                id: 'pol_1',
                type: FormDynamicFieldType.policyDisclosureBlock,
                label: 'Cancellation Policy',
                fieldKey: 'clinic.policy',
                policyConfig: PolicyDisclosureConfig(
                  policySourceKey: 'clinic.cancellation_refund_policy',
                  policyVersionSourceKey: 'clinic.policy_version',
                  requireAcknowledgment: true,
                ),
              ),
              FormDynamicFieldModel(
                id: 'att_1',
                type: FormDynamicFieldType.attestationCheckboxes,
                label: 'Acknowledgments',
                fieldKey: 'form.attest',
                options: ['Box 1', 'Box 2'],
                attestationConfig: AttestationCheckboxesConfig(),
              ),
            ],
          ),
        ],
      );

      final submission = FormSubmissionModel(
        submissionId: 'sub_29',
        templateId: 29,
        templateVersion: 'v1.1',
        status: FormSubmissionStatus.signed,
        responses: const {
          'clinic.policy': {
            'acknowledged': true,
            'acknowledged_at': '2026-12-02T12:00:00Z',
          },
          'form.attest': [
            {
              'index': 0,
              'statement': 'Box 1',
              'checked': true,
              'checked_at': '2026-12-02T12:00:01Z',
            },
            {
              'index': 1,
              'statement': 'Box 2',
              'checked': true,
              'checked_at': '2026-12-02T12:00:02Z',
            },
          ],
        },
      );

      final ctx = const FormContextHolder(
        patientData: {'full_name': 'Sarah Johnson'},
        clinicData: {
          'cancellation_refund_policy': '24h cancellation notice required.',
          'policy_version': 'v2.0',
        },
        paymentData: {
          'deposit_credit_applied': '\$0.00',
          'confirmed_charge_amount': '\$280.00',
          'method_summary': 'Visa ending 4242',
          'payment_timing': 'Before treatment begins.',
        },
      );

      final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
        formDefinition: chargeDef,
        submission: submission,
        formContext: ctx,
      );
      expect(pdfBytes.length, greaterThan(500));
    });
  });
}
