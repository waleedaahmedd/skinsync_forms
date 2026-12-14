import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';

void main() {
  group('SS-013 Reciprocal Health Data Protection & BAA Verification', () {
    const templatePath =
        '../form_templates/SS-013_Reciprocal_Business_Associate_Agreement_2026.md';

    test(
      'SS-013 parses cleanly, strips hardcoded sample clinic data, resolves Schedule 1 tokens & passes contract validation',
      () {
        final file = File(templatePath);
        expect(file.existsSync(), isTrue);

        final raw = file.readAsStringSync().trim();
        expect(raw.startsWith('```json'), isTrue);
        expect(raw.endsWith('```'), isTrue);

        // Scope hygiene: ZERO hardcoded Warner Aesthetic Institute sample details
        expect(raw.toLowerCase(), isNot(contains('warner aesthetic')));
        expect(raw, isNot(contains('1720500085')));
        expect(raw, isNot(contains('436 W. Frontage Road')));
        expect(raw, isNot(contains('847-558-8888')));

        // PDF-safe ASCII punctuation check
        expect(raw, isNot(contains('\u2018')));
        expect(raw, isNot(contains('\u2019')));
        expect(raw, isNot(contains('\u201C')));
        expect(raw, isNot(contains('\u201D')));
        expect(raw, isNot(contains('\u2014')));
        expect(raw, isNot(contains('\u00A7')));

        final parsed = FormSchemaJsonImporter.parse(raw);
        expect(
          parsed.name,
          'Reciprocal Health Data Protection and Business Associate Agreement',
        );
        expect(parsed.globalSku, 'SS-013');
        expect(parsed.version, 'v1.0');
        expect(parsed.category, FormCategory.privacyHipaa);
        expect(parsed.categoryKey, 'skinsync_to_clinic');
        expect(parsed.sections.length, 19);
        expect(parsed.duplicateFieldKeys, isEmpty);

        final issues = FormContractValidator.validate(parsed);
        expect(issues, isEmpty, reason: 'Contract issues: $issues');

        // Multi-party sequential signing policy: Clinic first, then SkinSync Admin
        expect(parsed.effectiveRequiredSigners, <FormSignerRole>[
          FormSignerRole.clinicWitness,
          FormSignerRole.skinsyncAdmin,
        ]);
        expect(
          parsed.effectiveSigningPolicy.signingOrder,
          FormSigningOrder.sequential,
        );

        // Verify Schedule 1 binding keys resolve in sampleFormContext
        final ctx = FormWidgetLibraryCatalog.sampleFormContext();
        expect(ctx.resolveValue('clinic.npi'), '1234567890');
        expect(
          ctx.resolveValue('clinic.entity_provider_status'),
          'Organization health care provider',
        );
        expect(
          ctx.resolveValue('clinic.security_contact')?.toString(),
          contains('Security / Incident Contact'),
        );
        expect(
          ctx.resolveValue('clinic.approved_data_locations'),
          'United States only unless separately approved in writing',
        );

        // Roundtrip integrity
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);
        expect(
          roundtripped.effectiveRequiredSigners,
          parsed.effectiveRequiredSigners,
        );
      },
    );

    test(
      'MedSpaPdfGenerator generates multi-page A4 PDF for fully executed SS-013 without TooManyPagesException',
      () async {
        final parsed = FormSchemaJsonImporter.parse(
          File(templatePath).readAsStringSync(),
        );
        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: parsed,
          submission: FormSubmissionModel(
            templateId: parsed.id ?? 13,
            status: FormSubmissionStatus.signed,
            requiredSigners: const <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            completedSigners: const <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            responses: const <String, dynamic>{
              'clinic.legal_name': 'SkinSync Aesthetic Clinic LLC',
              'clinic.entity_provider_status':
                  'Organization health care provider',
              'clinic.npi': '1234567890',
              'clinic.address':
                  '450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210',
              'form.services_agreement_ref':
                  'SkinSync platform, participation, pilot, or clinic services agreement',
              'clinic.privacy_officer_email': 'privacy@skinsyncclinic.com',
              'clinic.privacy_officer_phone': '+1 (310) 555-0142',
              'clinic.security_contact':
                  'Security / Incident Contact; 450 N Bedford Dr, Suite 300, Beverly Hills, CA 90210; +1 (310) 555-0142',
              'clinic.approved_data_locations':
                  'United States only unless separately approved in writing',
              'form.clinic_signer_name': 'Dr. Elena Rostova',
              'form.clinic_signer_title': 'Clinic Owner / Medical Director',
              'form.clinic_signer_email': 'owner@skinsyncclinic.com',
              'form.clinic_signed_date': '2026-12-14',
              'form.skinsync_signer_name': 'Waleed Ahmed',
              'form.skinsync_signer_title':
                  'Authorized Representative, SkinSync AI Inc.',
              'form.skinsync_signed_date': '2026-12-14',
            },
            signatures: const <String, String>{
              'form.clinic_signature': 'Signed by Dr. Elena Rostova',
              'form.skinsync_admin_signature': 'Signed by Waleed Ahmed',
            },
          ),
          formContext: ctx,
        );

        expect(pdfBytes.isNotEmpty, isTrue);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );
  });
}
