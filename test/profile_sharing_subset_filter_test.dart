import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

FormDefinitionModel _loadNewPatientIntakeV12() {
  final file = File(
    '${Directory.current.parent.path}/form_templates/SkinSync_New_Patient_Intake.md',
  );
  expect(
    file.existsSync(),
    isTrue,
    reason: 'SkinSync_New_Patient_Intake.md must exist at ${file.path}',
  );
  final raw = file.readAsStringSync();
  final match = RegExp(
    r'```json\s*([\s\S]*?)\s*```',
    multiLine: true,
  ).firstMatch(raw);
  expect(match, isNotNull);
  final decoded = jsonDecode(match!.group(1)!) as Map<String, dynamic>;
  return FormDefinitionModel.fromJson(decoded);
}

FormContextHolder _sampleFullPatientContext() {
  return const FormContextHolder(
    patientData: <String, dynamic>{
      'first_name': 'Sarah',
      'middle_name': 'Marie',
      'last_name': 'Jenkins',
      'full_name': 'Sarah Marie Jenkins',
      'preferred_name': 'SJ',
      'date_of_birth': '1992-04-14',
      'phone_number': '555-0199',
      'email': 'sarah.private@example.com',
      'street_address': '742 Evergreen Terrace',
      'city': 'New York',
      'state': 'NY',
      'zip': '10022',
      'preferred_language': 'English',
      'appointment_reminders': 'Text / SMS',
      'emergency_contact_name': 'David Jenkins',
      'emergency_contact_relationship': 'Spouse',
      'emergency_contact_phone': '555-0188',
      'photo_id_status': 'Uploaded in My Profile',
      'insurance_card_status': 'Uploaded in My Profile',
      'payment_preference': 'Self-pay',
      'insurance_insurer': 'BlueCross Shield',
      'insurance_member_id': 'BCBS-999888',
      'insurance_group_number': 'GRP-777',
      'insurance_policyholder_name': 'Sarah Jenkins',
      'insurance_policyholder_dob': '1992-04-14',
      'insurance_policyholder_relationship': 'Self',
    },
    clinicalData: <String, dynamic>{
      'conditions_entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'condition': 'Mild Rosacea',
          'status': 'Active',
          'details': 'Cheeks',
        },
      ],
      'surgeries_treatments_entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'procedure_and_area': 'Lip Filler',
          'when': '2025',
          'notes': '1ml Juvederm',
        },
      ],
      'medications_entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Lisinopril',
          'type': 'Rx',
          'dose_unit': '10mg',
          'frequency': 'Daily',
          'status': 'Current',
        },
      ],
      'allergies_entries': <Map<String, dynamic>>[
        <String, dynamic>{
          'substance': 'Penicillin',
          'reaction_details': 'Hives',
          'severity': 'Moderate',
        },
      ],
    },
    clinicData: <String, dynamic>{},
  );
}

Map<String, dynamic> _sampleFullIntakeResponses() {
  return <String, dynamic>{
    'patient.first_name': 'Sarah',
    'patient.last_name': 'Jenkins',
    'patient.date_of_birth': '1992-04-14',
    'patient.phone_number': '555-0199',
    'patient.email': 'sarah.private@example.com',
    'patient.emergency_contact_name': 'David Jenkins',
    'patient.photo_id_status': 'Uploaded in My Profile',
    'patient.insurance_insurer': 'BlueCross Shield',
    'patient.insurance_member_id': 'BCBS-999888',
    'medical_conditions_status': 'Listed below',
    'clinical.conditions_entries': <Map<String, dynamic>>[
      <String, dynamic>{
        'condition': 'Mild Rosacea',
        'status': 'Active',
        'details': 'Cheeks',
      },
    ],
    'surgeries_treatments_status': 'Listed below',
    'clinical.surgeries_treatments_entries': <Map<String, dynamic>>[
      <String, dynamic>{
        'procedure_and_area': 'Lip Filler',
        'when': '2025',
        'notes': '1ml Juvederm',
      },
    ],
    'prior_treatment_reaction': 'Yes',
    'prior_treatment_reaction_details': 'Mild swelling for 2 days',
    'family_and_other_health_history': 'Family history of eczema',
    'medications_status': 'Listed below',
    'clinical.medications_entries': <Map<String, dynamic>>[
      <String, dynamic>{
        'name': 'Lisinopril',
        'type': 'Rx',
        'dose_unit': '10mg',
        'frequency': 'Daily',
        'status': 'Current',
      },
    ],
    'allergies_status': 'Listed below',
    'clinical.allergies_entries': <Map<String, dynamic>>[
      <String, dynamic>{
        'substance': 'Penicillin',
        'reaction_details': 'Hives',
        'severity': 'Moderate',
      },
    ],
    'additional_intake_entries': 'Confidential extra note',
    'patient_accuracy_attestation': <String, bool>{'accuracy_confirmed': true},
    'patient_signature': 'Sarah Jenkins',
    'document.signed_date': '2026-12-23',
  };
}

void main() {
  group('ProfileSharingSubsetFilter (SS-NPI-V12 + v1.1 Scopes)', () {
    test('Full scopes preserve all 9 sections with no withheld banner', () {
      final def = _loadNewPatientIntakeV12();
      final bundle = ProfileSharingSubsetFilter.apply(
        formDefinition: def,
        scopes: ProfileSharingScopeSet.all,
        responses: _sampleFullIntakeResponses(),
        formContext: _sampleFullPatientContext(),
        stampedClinicName: 'Glow Aesthetics MedSpa',
      );

      expect(bundle.isApplied, isTrue);
      expect(bundle.isWithheldCompletely, isFalse);
      expect(bundle.shouldShowSubsetBanner, isFalse);
      expect(bundle.filteredDefinition.sections.length, 9);
      expect(bundle.withheldSectionLabels, isEmpty);
      expect(
        bundle.redactedContext.resolveValue('clinic.name'),
        'Glow Aesthetics MedSpa',
      );
      expect(
        bundle.redactedContext.resolveValue('patient.phone_number'),
        '555-0199',
      );
      expect(
        bundle.redactedResponses['additional_intake_entries'],
        'Confidential extra note',
      );
    });

    test(
      'Partial subset (ONLY intakeMedicalConditions) strips all unchecked sections, responses, and context PHI',
      () {
        final def = _loadNewPatientIntakeV12();
        final sourceCtx = _sampleFullPatientContext();
        final scopes = const ProfileSharingScopeSet(
          shareWithClinic: true,
          intakeMedicalConditions: true,
          permissionReference: 'PSP-20261223-A9F2C1',
        );

        final bundle = ProfileSharingSubsetFilter.apply(
          formDefinition: def,
          scopes: scopes,
          responses: _sampleFullIntakeResponses(),
          formContext: sourceCtx,
          stampedClinicName: 'Glow Aesthetics MedSpa',
        );

        expect(bundle.isApplied, isTrue);
        expect(bundle.isWithheldCompletely, isFalse);
        expect(bundle.shouldShowSubsetBanner, isTrue);

        // Exact sections retained
        final sectionIds = bundle.filteredDefinition.sections
            .map((s) => s.id)
            .toList();
        expect(sectionIds, <String>[
          'sec_contact_info',
          'sec_medical_conditions',
          'sec_reactions_other_history',
          'sec_additional_and_signoff',
        ]);

        // Baseline contact keeps legal name + DOB + stamped clinic ONLY
        final contactFieldIds = bundle.filteredDefinition.sections
            .firstWhere((s) => s.id == 'sec_contact_info')
            .fields
            .map((f) => f.id)
            .toSet();
        expect(contactFieldIds, contains('field_legal_first_name'));
        expect(contactFieldIds, contains('field_legal_last_name'));
        expect(contactFieldIds, contains('field_dob'));
        expect(contactFieldIds, contains('field_clinic_name_shared'));
        expect(contactFieldIds, isNot(contains('field_phone')));
        expect(contactFieldIds, isNot(contains('field_email')));
        expect(contactFieldIds, isNot(contains('field_street_address')));

        // Reactions section keeps ONLY family/other history (not prior treatment reactions)
        final reactionsFieldIds = bundle.filteredDefinition.sections
            .firstWhere((s) => s.id == 'sec_reactions_other_history')
            .fields
            .map((f) => f.id)
            .toSet();
        expect(reactionsFieldIds, <String>['field_family_other_history']);

        // Sign-off section drops free-text additional_intake_entries during partial clinical share
        final signoffFieldIds = bundle.filteredDefinition.sections
            .firstWhere((s) => s.id == 'sec_additional_and_signoff')
            .fields
            .map((f) => f.id)
            .toSet();
        expect(signoffFieldIds, isNot(contains('field_additional_entries')));
        expect(signoffFieldIds, contains('field_patient_signature'));

        // Redacted responses must contain ZERO withheld PHI
        expect(
          bundle.redactedResponses.containsKey('patient.phone_number'),
          isFalse,
        );
        expect(bundle.redactedResponses.containsKey('patient.email'), isFalse);
        expect(
          bundle.redactedResponses.containsKey(
            'patient.emergency_contact_name',
          ),
          isFalse,
        );
        expect(
          bundle.redactedResponses.containsKey('patient.insurance_member_id'),
          isFalse,
        );
        expect(
          bundle.redactedResponses.containsKey('clinical.medications_entries'),
          isFalse,
        );
        expect(
          bundle.redactedResponses.containsKey('clinical.allergies_entries'),
          isFalse,
        );
        expect(
          bundle.redactedResponses.containsKey(
            'clinical.surgeries_treatments_entries',
          ),
          isFalse,
        );
        expect(
          bundle.redactedResponses.containsKey('additional_intake_entries'),
          isFalse,
        );
        expect(
          bundle.redactedResponses['medical_conditions_status'],
          'Listed below',
        );
        expect(
          bundle.redactedResponses['family_and_other_health_history'],
          'Family history of eczema',
        );

        // Redacted context strips withheld keys and stamps clinic without mutating source
        expect(sourceCtx.clinicData, isEmpty);
        expect(
          bundle.redactedContext.resolveValue('clinic.name'),
          'Glow Aesthetics MedSpa',
        );
        expect(
          bundle.redactedContext.resolveValue('patient.first_name'),
          'Sarah',
        );
        expect(
          bundle.redactedContext.resolveValue('patient.date_of_birth'),
          '1992-04-14',
        );
        expect(
          bundle.redactedContext.resolveValue('patient.phone_number'),
          isNull,
        );
        expect(bundle.redactedContext.resolveValue('patient.email'), isNull);
        expect(
          bundle.redactedContext.resolveValue('patient.insurance_member_id'),
          isNull,
        );
        expect(
          bundle.redactedContext.resolveValue('clinical.medications_entries'),
          isNull,
        );
        expect(
          bundle.redactedContext.resolveValue('clinical.conditions_entries'),
          isNotNull,
        );
      },
    );

    test(
      'Identification documents ONLY retains photo ID status and omits all insurance fields',
      () {
        final def = _loadNewPatientIntakeV12();
        final bundle = ProfileSharingSubsetFilter.apply(
          formDefinition: def,
          scopes: const ProfileSharingScopeSet(
            shareWithClinic: true,
            identificationDocuments: true,
            healthInsuranceInformation: false,
          ),
          responses: _sampleFullIntakeResponses(),
          formContext: _sampleFullPatientContext(),
        );

        final identitySection = bundle.filteredDefinition.sections.firstWhere(
          (s) => s.id == 'sec_identity_payment',
        );
        final fieldIds = identitySection.fields.map((f) => f.id).toSet();
        expect(fieldIds, contains('field_photo_id_status'));
        expect(fieldIds, isNot(contains('field_insurance_card_status')));
        expect(fieldIds, isNot(contains('field_payment_preference')));
        expect(fieldIds, isNot(contains('field_insurance_insurer')));
        expect(fieldIds, isNot(contains('field_insurance_member_id')));
        expect(
          bundle.redactedContext.resolveValue('patient.photo_id_status'),
          'Uploaded in My Profile',
        );
        expect(
          bundle.redactedContext.resolveValue('patient.insurance_insurer'),
          isNull,
        );
      },
    );

    test('Cancelled permission withholds entire intake form with zero PHI', () {
      final def = _loadNewPatientIntakeV12();
      final scopes = ProfileSharingScopeSet.fromScopesJson(<String, dynamic>{
        'status': 'cancelled',
        'share_with_clinic': true,
        'permission_reference': 'PSP-20261223-CANCEL',
        'scopes': <String, dynamic>{
          'intake_contact_details': true,
          'intake_medical_conditions': true,
        },
      });

      final bundle = ProfileSharingSubsetFilter.apply(
        formDefinition: def,
        scopes: scopes,
        responses: _sampleFullIntakeResponses(),
        formContext: _sampleFullPatientContext(),
      );

      expect(bundle.isApplied, isTrue);
      expect(bundle.isWithheldCompletely, isTrue);
      expect(bundle.filteredDefinition.sections, isEmpty);
      expect(bundle.redactedResponses, isEmpty);
      expect(bundle.redactedContext.patientData, isEmpty);
      expect(bundle.redactedContext.clinicalData, isEmpty);
    });

    testWidgets(
      'SkinSyncFormRenderer enforces partial sharingScopes and hides withheld PHI',
      (tester) async {
        final def = _loadNewPatientIntakeV12();
        final scopes = const ProfileSharingScopeSet(
          shareWithClinic: true,
          intakeMedicalConditions: true,
          permissionReference: 'PSP-20261223-A9F2C1',
        );

        await tester.pumpWidget(
          ScreenUtilPlusInit(
            designSize: const Size(390, 844),
            builder: (context, _) => MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SkinSyncFormRenderer(
                    formDefinition: def,
                    formContext: _sampleFullPatientContext(),
                    initialValues: _sampleFullIntakeResponses(),
                    isReadOnly: true,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    audienceRole: FormAudienceRole.provider,
                    sharingScopes: scopes,
                    stampedClinicName: 'Glow Aesthetics MedSpa',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Patient Profile Sharing Subset (v1.1)'),
          findsOneWidget,
        );
        expect(
          find.text('Permission Reference: PSP-20261223-A9F2C1'),
          findsOneWidget,
        );
        expect(find.text('Patient Identification (Baseline)'), findsOneWidget);
        expect(find.text('Medical Conditions'), findsOneWidget);
        expect(find.text('Emergency Contact'), findsNothing);
        expect(find.text('Medicines, Vitamins and Supplements'), findsNothing);
        expect(find.text('Allergies and Sensitivities'), findsNothing);
        expect(find.text('555-0199'), findsNothing);
        expect(find.text('sarah.private@example.com'), findsNothing);
        expect(find.text('BCBS-999888'), findsNothing);
        expect(find.text('Lisinopril'), findsNothing);
        expect(find.text('Penicillin'), findsNothing);
      },
    );

    test('MedSpaPdfGenerator exports clean subset PDF and withheld PDF', () async {
      final def = _loadNewPatientIntakeV12();
      final sub = FormSubmissionModel(
        submissionId: 'sub_intake_1',
        templateId: 12,
        templateVersion: 'v1.2',
        status: FormSubmissionStatus.signed,
        responses: _sampleFullIntakeResponses(),
        signatures: const <String, String>{'patient': 'Sarah Jenkins'},
        submittedAt: DateTime(2026, 12, 23),
      );

      final partialPdf = await MedSpaPdfGenerator.generateFormPdf(
        formDefinition: def,
        submission: sub,
        formContext: _sampleFullPatientContext(),
        sharingScopes: const ProfileSharingScopeSet(
          shareWithClinic: true,
          intakeMedicalConditions: true,
          permissionReference: 'PSP-20261223-A9F2C1',
        ),
        stampedClinicName: 'Glow Aesthetics MedSpa',
      );
      expect(partialPdf.length, greaterThan(1000));
      expect(String.fromCharCodes(partialPdf.take(5)), '%PDF-');

      final withheldPdf = await MedSpaPdfGenerator.generateFormPdf(
        formDefinition: def,
        submission: sub,
        formContext: _sampleFullPatientContext(),
        sharingScopes: ProfileSharingScopeSet.none,
        stampedClinicName: 'Glow Aesthetics MedSpa',
      );
      expect(withheldPdf.length, greaterThan(500));
      expect(String.fromCharCodes(withheldPdf.take(5)), '%PDF-');
    });
  });
}
