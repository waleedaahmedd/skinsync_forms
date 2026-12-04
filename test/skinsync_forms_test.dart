import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import 'package:syncfusion_flutter_signaturepad/signaturepad.dart';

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

      expect(find.text('Consent Builder'), findsAtLeastNWidgets(1));
      expect(find.text('Form Listing Details'), findsOneWidget);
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

    test('Document metadata tokens resolve via PatientProfileKey & FormContextHolder', () {
      expect(
        PatientProfileKey.fromKey('document.effective_date'),
        equals(PatientProfileKey.documentEffectiveDate),
      );
      expect(
        FormTemplateParser.parse('Effective {{document.effective_date}}'),
        equals('Effective November 29, 2026'),
      );

      const ctx = FormContextHolder(
        appointmentData: {'package_version': 'v4'},
        customData: {
          'effective_date': 'November 29, 2026',
          'signed_date': '2026-11-29T15:30:00Z',
        },
      );
      expect(ctx.resolveValue('document.effective_date'), equals('November 29, 2026'));
      expect(ctx.resolveValue('document.signed_date'), equals('2026-11-29T15:30:00Z'));
      expect(ctx.resolveValue('document.signed_package_version'), equals('v4'));

      final flat = ctx.toFlatStringMap();
      expect(flat['document.effective_date'], equals('November 29, 2026'));
      expect(flat['document.signed_date'], equals('2026-11-29T15:30:00Z'));
      expect(flat['document.signed_package_version'], equals('v4'));
    });

    testWidgets(
      'SkinSyncFormRenderer supports SS-022 Sign vs Decline dual-key conditional branching & 2-col PDF',
      (tester) async {
        Map<String, dynamic>? submittedValues;
        final formKey = GlobalKey<SkinSyncFormRendererState>();

        const def = FormDefinitionModel(
          id: 22,
          name: 'Consent to Clinical Photos and Videos',
          description: 'Version 1.0 | Effective date {{document.effective_date}}',
          version: 'v1.0',
          sections: [
            FormSectionModel(
              id: 'sec_terms',
              title: 'Consent Scope & Terms',
              fields: [
                FormDynamicFieldModel(
                  id: 'field_what_i_authorize',
                  fieldKey: 'form.photo_video_authorization_scope',
                  type: FormDynamicFieldType.legalClause,
                  label: 'What I authorize',
                  helpText:
                      'I give the clinic named above permission to take still photos and short video clips.',
                  isReadOnly: true,
                ),
              ],
            ),
            FormSectionModel(
              id: 'sec_decision',
              title: 'Consent Decision & Signature',
              fields: [
                FormDynamicFieldModel(
                  id: 'field_consent_decision',
                  fieldKey: 'form.consent_decision',
                  type: FormDynamicFieldType.radioButton,
                  label: 'Consent Decision',
                  isRequired: true,
                  options: [
                    'Consent and Sign',
                    'Decline Clinical Photos and Videos',
                  ],
                ),
                FormDynamicFieldModel(
                  id: 'field_decline_notice',
                  fieldKey: 'form.decline_capture_notice',
                  type: FormDynamicFieldType.alertBlock,
                  label: 'Capture Disabled',
                  helpText: 'Clinical capture remains disabled.',
                  visibility: ConditionalVisibilityRule(
                    fieldId: 'field_consent_decision',
                    operator: VisibilityOperator.equals,
                    value: 'Decline Clinical Photos and Videos',
                    action: ConditionalActionType.show,
                  ),
                ),
                FormDynamicFieldModel(
                  id: 'field_attest',
                  fieldKey: 'form.photo_video_attestation',
                  type: FormDynamicFieldType.attestationCheckboxes,
                  label: 'Confirmation',
                  isRequired: true,
                  options: ['I consent to clinical photos and short video clips.'],
                  attestationConfig: AttestationCheckboxesConfig(
                    neverPrecheck: true,
                    requireAll: true,
                    captureTimestampEvidence: true,
                    evidenceTag: 'clinical_photo_video_consent',
                  ),
                  visibility: ConditionalVisibilityRule(
                    fieldId: 'field_consent_decision',
                    operator: VisibilityOperator.equals,
                    value: 'Decline Clinical Photos and Videos',
                    action: ConditionalActionType.hide,
                  ),
                ),
                FormDynamicFieldModel(
                  id: 'field_rep_name',
                  fieldKey: 'form.representative_name',
                  type: FormDynamicFieldType.shortText,
                  label: 'Representative name, if applicable',
                  columnSpan: 2,
                  visibility: ConditionalVisibilityRule(
                    fieldId: 'field_consent_decision',
                    operator: VisibilityOperator.equals,
                    value: 'Decline Clinical Photos and Videos',
                    action: ConditionalActionType.hide,
                  ),
                ),
                FormDynamicFieldModel(
                  id: 'field_rep_authority',
                  fieldKey: 'form.representative_authority',
                  type: FormDynamicFieldType.shortText,
                  label: 'Authority to act for the patient',
                  columnSpan: 2,
                  visibility: ConditionalVisibilityRule(
                    fieldId: 'field_consent_decision',
                    operator: VisibilityOperator.equals,
                    value: 'Decline Clinical Photos and Videos',
                    action: ConditionalActionType.hide,
                  ),
                ),
              ],
            ),
          ],
        );

        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(430, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: Scaffold(
                body: SkinSyncFormRenderer(
                  key: formKey,
                  formDefinition: def,
                  formContext: const FormContextHolder(
                    patientData: {'full_name': 'Alex Morgan'},
                    clinicData: {'name': 'Example Aesthetic Clinic'},
                    customData: {'effective_date': 'November 29, 2026'},
                  ),
                  onSubmit: (vals) => submittedValues = vals,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially: Decline notice is hidden, attestation is visible & required
        expect(find.text('Capture Disabled'), findsNothing);
        expect(find.text('I consent to clinical photos and short video clips.'), findsOneWidget);
        expect(formKey.currentState!.validateAndSubmit(), isFalse);

        // Select Decline -> notice appears, attestation hides, and submit succeeds!
        final declineOption = find.text('Decline Clinical Photos and Videos');
        await tester.ensureVisible(declineOption);
        await tester.tap(declineOption);
        await tester.pumpAndSettle();

        expect(find.text('Capture Disabled'), findsOneWidget);
        expect(find.text('I consent to clinical photos and short video clips.'), findsNothing);
        expect(formKey.currentState!.validateAndSubmit(), isTrue);
        expect(
          submittedValues?['form.consent_decision'],
          equals('Decline Clinical Photos and Videos'),
        );

        // Verify MedSpaPdfGenerator renders valid PDF bytes with legal_clause & 2-col pairs
        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: def,
          submission: const FormSubmissionModel(
            submissionId: 'sub_22',
            templateId: 22,
            templateVersion: 'v1.0',
            status: FormSubmissionStatus.signed,
            responses: {
              'form.consent_decision': 'Consent and Sign',
              'form.representative_name': 'Jordan Morgan',
              'form.representative_authority': 'Legal Guardian',
            },
          ),
          formContext: const FormContextHolder(
            patientData: {'full_name': 'Alex Morgan'},
            clinicData: {'name': 'Example Aesthetic Clinic'},
            customData: {'effective_date': 'November 29, 2026'},
          ),
        );
        expect(String.fromCharCodes(pdfBytes.take(5)), equals('%PDF-'));
      },
    );

    test(
      'Privacy officer tokens & ConditionalActionType.requireOnly evaluate correctly',
      () {
        expect(
          PatientProfileKey.fromKey('clinic.privacy_officer_phone'),
          equals(PatientProfileKey.clinicPrivacyOfficerPhone),
        );
        expect(
          PatientProfileKey.fromKey('clinic.privacy_officer_email'),
          equals(PatientProfileKey.clinicPrivacyOfficerEmail),
        );
        expect(
          FormTemplateParser.parse(
            'Contact {{clinic.privacy_officer_phone}} or {{clinic.privacy_officer_email}}',
          ),
          equals('Contact (312) 555-0142 or privacy@beverlyhillsmedspa.com'),
        );

        const promoEmailRule = ConditionalVisibilityRule(
          fieldId: 'field_clinic_promo_offers',
          operator: VisibilityOperator.contains,
          value: 'Email me clinic offers',
          combinator: LogicalCombinator.or,
          action: ConditionalActionType.requireOnly,
          additionalClauses: [
            ConditionalRuleClause(
              sourceKey: 'field_platform_promo_offers',
              operator: VisibilityOperator.contains,
              value: 'Email me SkinSync AI offers',
            ),
          ],
        );

        // Always visible even when unchecked, but NOT required when skipping
        expect(promoEmailRule.evaluate(const <String, dynamic>{}), isTrue);
        expect(
          promoEmailRule.evaluatesToRequired(const <String, dynamic>{}),
          isFalse,
        );

        // Required once either email opt-in is checked
        final clinicEmailChecked = <String, dynamic>{
          'field_clinic_promo_offers': [
            {
              'index': 0,
              'statement': 'Email me clinic offers through SkinSync AI.',
              'checked': true,
              'checked_at': '2026-11-29T10:00:00Z',
            },
            {
              'index': 1,
              'statement':
                  'Text me recurring automated clinic offers through SkinSync AI.',
              'checked': false,
            },
          ],
        };
        expect(promoEmailRule.evaluate(clinicEmailChecked), isTrue);
        expect(promoEmailRule.evaluatesToRequired(clinicEmailChecked), isTrue);

        // Roundtrip JSON fidelity for require_only
        final roundtrippedRule = ConditionalVisibilityRule.fromJson(
          promoEmailRule.toJson(),
        );
        expect(roundtrippedRule.action, equals(ConditionalActionType.requireOnly));
        expect(roundtrippedRule.evaluate(const <String, dynamic>{}), isTrue);
        expect(roundtrippedRule.evaluatesToRequired(clinicEmailChecked), isTrue);
      },
    );

    testWidgets(
      'SkinSyncFormRenderer resolves tokens in radio options, hides read-only legal_clause checkboxes, and enforces requireOnly',
      (tester) async {
        Map<String, dynamic>? submittedValues;
        final formKey = GlobalKey<SkinSyncFormRendererState>();

        const def = FormDefinitionModel(
          id: 18,
          name: 'Notice of Privacy Practices & Communication Preferences',
          version: 'v1.0',
          sections: [
            FormSectionModel(
              id: 'sec_npp',
              title: 'Notice of Privacy Practices',
              fields: [
                FormDynamicFieldModel(
                  id: 'field_who_to_contact',
                  fieldKey: 'form.npp_who_to_contact',
                  type: FormDynamicFieldType.legalClause,
                  label: 'Who to contact',
                  helpText:
                      'Contact the Clinic Privacy Officer at {{clinic.privacy_officer_phone}} or {{clinic.privacy_officer_email}}.',
                  isReadOnly: true,
                ),
              ],
            ),
            FormSectionModel(
              id: 'sec_receipt',
              title: 'Privacy Receipt',
              fields: [
                FormDynamicFieldModel(
                  id: 'field_privacy_receipt_choice',
                  fieldKey: 'form.privacy_receipt_choice',
                  type: FormDynamicFieldType.radioButton,
                  label: 'Receipt of the clinic privacy notice',
                  isRequired: true,
                  options: [
                    'I received the clinic Notice of Privacy Practices effective {{document.effective_date}}.',
                    'I decline to acknowledge receipt. I may continue intake.',
                  ],
                ),
                FormDynamicFieldModel(
                  id: 'field_promo_offers',
                  fieldKey: 'form.clinic_promotional_offers',
                  type: FormDynamicFieldType.attestationCheckboxes,
                  label: 'Offers from {{clinic.name}}',
                  helpText:
                      'I authorize {{clinic.name}} to send promotional offers.',
                  isRequired: false,
                  options: [
                    'Email me clinic offers through SkinSync AI.',
                  ],
                  attestationConfig: AttestationCheckboxesConfig(
                    neverPrecheck: true,
                    requireAll: false,
                    captureTimestampEvidence: true,
                    evidenceTag: 'clinic_promotional_opt_in',
                  ),
                ),
                FormDynamicFieldModel(
                  id: 'field_promo_email',
                  fieldKey: 'form.promotional_email',
                  type: FormDynamicFieldType.email,
                  label: 'Email address for any promotional emails you select',
                  isRequired: false,
                  visibility: ConditionalVisibilityRule(
                    fieldId: 'field_promo_offers',
                    operator: VisibilityOperator.contains,
                    value: 'Email me clinic offers',
                    action: ConditionalActionType.requireOnly,
                  ),
                ),
              ],
            ),
          ],
        );

        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(430, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: Scaffold(
                body: SkinSyncFormRenderer(
                  key: formKey,
                  formDefinition: def,
                  formContext: const FormContextHolder(
                    clinicData: {
                      'name': 'Example Aesthetic Clinic',
                      'privacy_officer_phone': '(312) 555-0142',
                      'privacy_officer_email': 'privacy@example.org',
                    },
                    customData: {'effective_date': 'November 29, 2026'},
                  ),
                  onSubmit: (vals) => submittedValues = vals,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Read-only legal clause displays resolved privacy officer contact without extraneous checkbox
        expect(
          find.text(
            'Contact the Clinic Privacy Officer at (312) 555-0142 or privacy@example.org.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'I have read, understood, and agree to the above legal & risk disclosures.',
          ),
          findsNothing,
        );

        // Radio option resolves {{document.effective_date}}
        expect(
          find.text(
            'I received the clinic Notice of Privacy Practices effective November 29, 2026.',
          ),
          findsOneWidget,
        );

        // Promo email is always visible even when promo checkbox is unchecked
        expect(
          find.text('Email address for any promotional emails you select'),
          findsOneWidget,
        );

        // Select Decline -> form submits cleanly with promo email left blank
        await tester.tap(
          find.text('I decline to acknowledge receipt. I may continue intake.'),
        );
        await tester.pumpAndSettle();
        expect(formKey.currentState!.validateAndSubmit(), isTrue);
        expect(submittedValues, isNotNull);

        // Now opt into promotional email -> promo email becomes required and blocks submit until filled
        final promoBox = find.byKey(
          const ValueKey('attestation_field_promo_offers_0'),
        );
        await tester.ensureVisible(promoBox);
        await tester.tap(promoBox);
        await tester.pumpAndSettle();

        expect(formKey.currentState!.validateAndSubmit(), isFalse);
      },
    );

    test(
      'FormDocumentHeaderData resolves clinic details and falls back to SkinSync Ai + splashLogo',
      () {
        final clinicHeader = FormDocumentHeaderData.resolve(
          const FormContextHolder(
            clinicData: {
              'name': 'Beverly Hills MedSpa',
              'logo': 'https://cdn.example.com/clinic-logo.png',
              'address': '450 N Bedford Dr, Beverly Hills, CA',
              'phone': '+1 (310) 555-0199',
              'email': 'care@bhmedspa.com',
            },
          ),
        );
        expect(clinicHeader.isClinicBranded, isTrue);
        expect(clinicHeader.organizationName, equals('Beverly Hills MedSpa'));
        expect(
          clinicHeader.logoUrl,
          equals('https://cdn.example.com/clinic-logo.png'),
        );
        expect(
          clinicHeader.address,
          equals('450 N Bedford Dr, Beverly Hills, CA'),
        );
        expect(clinicHeader.phone, equals('+1 (310) 555-0199'));
        expect(clinicHeader.email, equals('care@bhmedspa.com'));

        // Empty clinic details -> SkinSync Ai fallback
        final fallbackHeader = FormDocumentHeaderData.resolve(
          const FormContextHolder(
            patientData: {'full_name': 'Jane Doe'},
            clinicData: {'name': '', 'address': '   '},
          ),
        );
        expect(fallbackHeader.isClinicBranded, isFalse);
        expect(fallbackHeader.organizationName, equals('SkinSync Ai'));
        expect(fallbackHeader.logoUrl, isNull);
        expect(fallbackHeader.address, isNull);
        expect(fallbackHeader.phone, isNull);

        // Null context -> SkinSync Ai fallback
        final nullHeader = FormDocumentHeaderData.resolve(null);
        expect(nullHeader.isClinicBranded, isFalse);
        expect(nullHeader.organizationName, equals('SkinSync Ai'));
      },
    );

    testWidgets(
      'SkinSyncFormRenderer renders fixed clinic/SkinSync Ai header and hides listing description by default',
      (tester) async {
        const def = FormDefinitionModel(
          id: 99,
          name: 'Botox Consent Form',
          description: 'Internal listing description shown only in admin table',
          version: 'v2.4',
          globalSku: 'SS-099',
          sections: [
            FormSectionModel(
              id: 's1',
              title: 'Consent Section',
              fields: [
                FormDynamicFieldModel(
                  id: 'f1',
                  type: FormDynamicFieldType.shortText,
                  label: 'Patient Initials',
                ),
              ],
            ),
          ],
        );

        // 1. Clinic details present -> clinic name, address, phone shown; listing description hidden
        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(430, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: const Scaffold(
                body: SkinSyncFormRenderer(
                  formDefinition: def,
                  formContext: FormContextHolder(
                    clinicData: {
                      'name': 'Glow Aesthetics Studio',
                      'address': '123 Main St, Miami, FL',
                      'phone': '+1 (305) 555-0101',
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Glow Aesthetics Studio'), findsOneWidget);
        expect(find.text('123 Main St, Miami, FL'), findsOneWidget);
        expect(find.text('+1 (305) 555-0101'), findsOneWidget);
        expect(find.text('Botox Consent Form'), findsOneWidget);
        expect(find.text('v2.4'), findsOneWidget);
        expect(
          find.text('Internal listing description shown only in admin table'),
          findsNothing,
        );

        // 2. Clinic details absent -> SkinSync Ai fallback shown
        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(430, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: const Scaffold(
                body: SkinSyncFormRenderer(
                  formDefinition: def,
                  formContext: FormContextHolder(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SkinSync Ai'), findsOneWidget);
        expect(find.text('Botox Consent Form'), findsOneWidget);
        expect(find.text('v2.4'), findsOneWidget);
        expect(
          find.text('Internal listing description shown only in admin table'),
          findsNothing,
        );
      },
    );

    test(
      'MedSpaPdfGenerator generates valid PDF in SkinSync Ai fallback mode and rejects empty version in validator',
      () async {
        const emptyVerForm = FormDefinitionModel(
          id: 100,
          name: 'Platform Policy',
          description: 'Listing only summary',
          version: '',
          sections: [
            FormSectionModel(
              id: 's1',
              title: 'Terms',
              fields: [
                FormDynamicFieldModel(
                  id: 'f1',
                  type: FormDynamicFieldType.shortText,
                  label: 'Full Name',
                ),
              ],
            ),
          ],
        );
        final issues = FormContractValidator.validate(emptyVerForm);
        expect(
          issues.any((i) => i.toLowerCase().contains('version')),
          isTrue,
        );

        final validForm = emptyVerForm.copyWith(version: 'v3.0');
        final bytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: validForm,
          submission: const FormSubmissionModel(
            submissionId: 'sub_100',
            templateId: 100,
            templateVersion: 'v3.0',
            status: FormSubmissionStatus.signed,
          ),
          formContext: const FormContextHolder(),
        );
        expect(String.fromCharCodes(bytes.take(5)), equals('%PDF-'));
      },
    );
  });

  group('Syncfusion Signature Pad & PDF Embedding', () {
    // Valid 1x1 transparent PNG bytes.
    final samplePngBytes = Uint8List.fromList(<int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);

    test('SkinSyncSignatureCodec encodes, decodes, and preserves legacy stamps', () {
      final encoded = SkinSyncSignatureCodec.encodePngBytes(samplePngBytes);
      expect(encoded.startsWith(SkinSyncSignatureCodec.pngDataUriPrefix), isTrue);
      expect(SkinSyncSignatureCodec.isImageDataUri(encoded), isTrue);
      expect(SkinSyncSignatureCodec.hasSignatureValue(encoded), isTrue);
      expect(SkinSyncSignatureCodec.extractLegacyTextStamp(encoded), isNull);

      final decoded = SkinSyncSignatureCodec.decodeBytes(encoded);
      expect(decoded, equals(samplePngBytes));

      const legacyStamp = '/s/ Patient • 2026-06-01T10:30:00';
      expect(SkinSyncSignatureCodec.isImageDataUri(legacyStamp), isFalse);
      expect(SkinSyncSignatureCodec.decodeBytes(legacyStamp), isNull);
      expect(SkinSyncSignatureCodec.hasSignatureValue(legacyStamp), isTrue);
      expect(
        SkinSyncSignatureCodec.extractLegacyTextStamp(legacyStamp),
        equals(legacyStamp),
      );

      expect(SkinSyncSignatureCodec.decodeBytes('data:image/png;base64,!!!'), isNull);
      expect(SkinSyncSignatureCodec.hasSignatureValue(''), isFalse);
    });

    test('FormsValidationEngine accepts base64 PNG signatures regardless of maxLength', () {
      final field = const FormDynamicFieldModel(
        id: 'sig_patient',
        fieldKey: 'patient_signature',
        type: FormDynamicFieldType.signature,
        label: 'Patient Signature',
        isRequired: true,
        validationRules: FieldValidationRules(maxLength: 50),
      );

      expect(FormsValidationEngine.validateField(field, ''), isNotNull);
      final encoded = SkinSyncSignatureCodec.encodePngBytes(samplePngBytes);
      expect(encoded.length, greaterThan(50));
      expect(FormsValidationEngine.validateField(field, encoded), isNull);
    });

    testWidgets(
      'SkinSyncSignaturePadField opens SfSignaturePad modal, previews PNG, clears, and respects readOnly',
      (tester) async {
        tester.view.physicalSize = const Size(900, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final field = const FormDynamicFieldModel(
          id: 'sig_provider',
          fieldKey: 'provider_signature',
          type: FormDynamicFieldType.signature,
          label: 'Provider Signature',
          signerRole: FormSignerRole.provider,
          isRequired: true,
        );

        dynamic latestValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SkinSyncSignaturePadField(
                  field: field,
                  value: '',
                  onChanged: (v) => latestValue = v,
                  isReadOnly: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Capture Signature'), findsOneWidget);
        expect(
          find.text('Tap here to sign (Provider / Practitioner)'),
          findsOneWidget,
        );

        // Tap Capture Signature -> opens Syncfusion SfSignaturePad dialog
        await tester.tap(find.text('Capture Signature'));
        await tester.pumpAndSettle();

        expect(find.byType(SfSignaturePad), findsOneWidget);
        expect(find.text('Apply Signature'), findsOneWidget);

        // Dismiss dialog
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(SfSignaturePad), findsNothing);

        // Render with signed PNG data URI -> shows Image preview + Re-Sign + Clear
        final encoded = SkinSyncSignatureCodec.encodePngBytes(samplePngBytes);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SkinSyncSignaturePadField(
                  field: field,
                  value: encoded,
                  onChanged: (v) => latestValue = v,
                  isReadOnly: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.text('Handwritten'), findsOneWidget);
        expect(find.text('Re-Sign'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);

        await tester.tap(find.text('Clear'));
        await tester.pump();
        expect(latestValue, equals(''));

        // Read-only mode hides action buttons
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SkinSyncSignaturePadField(
                  field: field,
                  value: encoded,
                  onChanged: (v) => latestValue = v,
                  isReadOnly: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.text('Re-Sign'), findsNothing);
        expect(find.text('Clear'), findsNothing);
      },
    );

    testWidgets(
      'SkinSyncSignatureCaptureSheet opens as compact bottom sheet on mobile screens without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final field = const FormDynamicFieldModel(
          id: 'sig_patient_mobile',
          fieldKey: 'patient_signature',
          type: FormDynamicFieldType.signature,
          label: 'Patient Electronic Signature',
          signerRole: FormSignerRole.patient,
          isRequired: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SkinSyncSignaturePadField(
                  field: field,
                  value: '',
                  onChanged: (_) {},
                  isReadOnly: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Capture Signature'));
        await tester.pumpAndSettle();

        expect(find.byType(SfSignaturePad), findsOneWidget);
        expect(find.text('Clear Signature'), findsOneWidget);
        expect(find.text('Apply Signature'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(SfSignaturePad), findsNothing);
      },
    );

    test(
      'MedSpaPdfGenerator embeds real PNG signature images for patient, provider, and clinic witness roles',
      () async {
        final encodedSig = SkinSyncSignatureCodec.encodePngBytes(
          samplePngBytes,
        );
        final form = const FormDefinitionModel(
          id: 501,
          name: 'Multi-Signer Clinical Consent',
          globalSku: 'SS-022',
          version: 'v2.0',
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_sigs',
              title: 'Signatures',
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'f_patient_sig',
                  fieldKey: 'patient_signature',
                  type: FormDynamicFieldType.signature,
                  label: 'Patient Electronic Signature',
                  signerRole: FormSignerRole.patient,
                  isRequired: true,
                ),
                FormDynamicFieldModel(
                  id: 'f_provider_sig',
                  fieldKey: 'provider_signature',
                  type: FormDynamicFieldType.signature,
                  label: 'Provider Signature',
                  signerRole: FormSignerRole.provider,
                  isRequired: true,
                ),
                FormDynamicFieldModel(
                  id: 'f_witness_sig',
                  fieldKey: 'witness_signature',
                  type: FormDynamicFieldType.signature,
                  label: 'Clinic Witness Signature',
                  signerRole: FormSignerRole.clinicWitness,
                ),
              ],
            ),
          ],
        );

        final submission = FormSubmissionModel(
          submissionId: 'sub_501',
          templateId: 501,
          templateVersion: 'v2.0',
          status: FormSubmissionStatus.signed,
          responses: <String, dynamic>{
            'patient_signature': encodedSig,
            'provider_signature': encodedSig,
            'witness_signature': '/s/ Clinic Witness • 2026-06-01T12:00:00',
          },
          signatures: <String, String>{
            'patient': encodedSig,
            'patient_signature': encodedSig,
            'provider': encodedSig,
            'provider_signature': encodedSig,
            'clinic_witness': '/s/ Clinic Witness • 2026-06-01T12:00:00',
          },
        );

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: form,
          submission: submission,
          formContext: FormsBindingRegistry.samplePreviewContext(),
        );

        expect(pdfBytes.length, greaterThan(1000));
        expect(String.fromCharCodes(pdfBytes.take(5)), equals('%PDF-'));
      },
    );

    testWidgets(
      'DataTableConfig renders dynamic rows, summary rows, role-filtered patient vs clinic views, and signature-free PDF',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final form = const FormDefinitionModel(
          id: 530,
          name: 'Post-Treatment Packet',
          globalSku: 'SS-030',
          version: 'v1.1',
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_invoice',
              title: 'Completed Treatment & Invoice',
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'fld_invoice_table',
                  fieldKey: 'appointment.completed_treatments_invoice',
                  type: FormDynamicFieldType.dynamicDataTable,
                  label: 'Completed Treatments',
                  isReadOnly: true,
                  tableConfig: DataTableConfig(
                    dynamicRowsSourceKey: 'appointment.completed_treatments',
                    columns: <DataTableColumnSpec>[
                      DataTableColumnSpec(
                        key: 'completed_treatment',
                        header: 'Completed treatment',
                        flex: 4,
                      ),
                      DataTableColumnSpec(
                        key: 'actual_product_quantity',
                        header: 'Actual product / quantity',
                        flex: 4,
                      ),
                      DataTableColumnSpec(
                        key: 'charge',
                        header: 'Charge',
                        flex: 2,
                        align: 'right',
                      ),
                    ],
                    rows: <DataTableRowSpec>[
                      DataTableRowSpec(
                        id: 'row_fallback',
                        cells: <String>[
                          'Fallback treatment',
                          'Fallback product',
                          '\$0.00',
                        ],
                      ),
                      DataTableRowSpec(
                        id: 'row_total',
                        cells: <String>[
                          'Total charges',
                          '',
                          '{{payment.total_charges}}',
                        ],
                        isSummary: true,
                      ),
                      DataTableRowSpec(
                        id: 'row_balance',
                        cells: <String>[
                          'Remaining balance',
                          '',
                          '{{payment.remaining_balance}}',
                        ],
                        isSummary: true,
                        isHighlighted: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            FormSectionModel(
              id: 'sec_clinic_manifest',
              title: 'Clinic Packet Manifest',
              rolePermissions: FieldRolePermissions(
                visibleTo: <FormAudienceRole>[
                  FormAudienceRole.provider,
                  FormAudienceRole.clinicStaff,
                  FormAudienceRole.clinicAdmin,
                  FormAudienceRole.superAdmin,
                ],
                editableBy: <FormAudienceRole>[
                  FormAudienceRole.clinicAdmin,
                  FormAudienceRole.superAdmin,
                ],
              ),
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'fld_manifest',
                  fieldKey: 'appointment.clinic_manifest',
                  type: FormDynamicFieldType.dynamicDataTable,
                  label: 'Manifest',
                  isReadOnly: true,
                  tableConfig: DataTableConfig(
                    columns: <DataTableColumnSpec>[
                      DataTableColumnSpec(
                        key: 'section',
                        header: 'Attachment / section',
                        flex: 3,
                      ),
                      DataTableColumnSpec(
                        key: 'contents',
                        header: 'Contents',
                        flex: 6,
                      ),
                    ],
                    rows: <DataTableRowSpec>[
                      DataTableRowSpec(
                        id: 'm1',
                        cells: <String>[
                          '1. Identity and provenance',
                          'Clinic/patient identifiers and packet version.',
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );

        // Contract validation passes with 0 issues
        expect(FormContractValidator.validate(form), isEmpty);

        // Roundtrip serialization preserves table_config cleanly
        final roundtrip = FormDefinitionModel.fromJson(form.toJson());
        expect(
          roundtrip.sections.first.fields.first.tableConfig?.columns.length,
          equals(3),
        );

        final ctx = FormsBindingRegistry.samplePreviewContext();

        // Patient sees invoice table (dynamic row from context!) and NOT Clinic Manifest
        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(900, 1200),
            minTextAdapt: true,
            builder: (context, child) => MaterialApp(
              theme: AppTheme.lightTheme(context),
              home: Scaffold(
                body: SkinSyncFormRenderer(
                  formDefinition: roundtrip,
                  formContext: ctx,
                  audienceRole: FormAudienceRole.patient,
                  isReadOnly: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Frown-line treatment'), findsOneWidget);
        expect(find.text('Botox Cosmetic; 20 units'), findsOneWidget);
        expect(find.text('Total charges'), findsOneWidget);
        expect(find.text('Remaining balance'), findsOneWidget);
        expect(find.text('Clinic Packet Manifest'), findsNothing);

        // Patient-scoped PDF & Clinic-scoped PDF both succeed
        const submission = FormSubmissionModel(
          submissionId: 'sub_530',
          templateId: 530,
          templateVersion: 'v1.1',
          status: FormSubmissionStatus.submitted,
        );
        final patientPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtrip,
          submission: submission,
          formContext: ctx,
          audienceRole: FormAudienceRole.patient,
        );
        final clinicPdf = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: roundtrip,
          submission: submission,
          formContext: ctx,
          audienceRole: FormAudienceRole.clinicAdmin,
        );

        expect(String.fromCharCodes(patientPdf.take(5)), equals('%PDF-'));
        expect(String.fromCharCodes(clinicPdf.take(5)), equals('%PDF-'));
        expect(clinicPdf.length, greaterThan(patientPdf.length));
      },
    );
  });
}
