import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';

void main() {
  group('Master BAA (SS-BAA-001) SDK & Multi-Party Verification', () {
    const templatePath = '../form_templates/Master BAA.md';

    test(
      'Master BAA.md parses cleanly, resolves new clinic/signer tokens, and passes contract validation with 0 issues',
      () {
        final file = File(templatePath);
        expect(file.existsSync(), isTrue);

        final raw = file.readAsStringSync().trim();
        expect(raw.startsWith('```json'), isTrue);
        expect(raw.endsWith('```'), isTrue);

        // PDF-safe ASCII punctuation check (no curly quotes, em-dashes, or section symbol)
        expect(raw, isNot(contains('\u2018')));
        expect(raw, isNot(contains('\u2019')));
        expect(raw, isNot(contains('\u201C')));
        expect(raw, isNot(contains('\u201D')));
        expect(raw, isNot(contains('\u2014')));
        expect(raw, isNot(contains('\u00A7')));

        final parsed = FormSchemaJsonImporter.parse(raw);
        expect(parsed.name, 'Business Associate Agreement (Master BAA)');
        expect(parsed.globalSku, 'SS-BAA-001');
        expect(parsed.version, 'v1.0');
        expect(parsed.category, FormCategory.privacyHipaa);
        expect(parsed.categoryKey, 'skinsync_to_clinic');
        expect(parsed.sections.length, 21);
        expect(parsed.duplicateFieldKeys, isEmpty);

        final issues = FormContractValidator.validate(parsed);
        expect(issues, isEmpty, reason: 'Contract issues: $issues');

        // Verify multi-party signing policy: Clinic first, then SkinSync Admin
        expect(parsed.effectiveRequiredSigners, <FormSignerRole>[
          FormSignerRole.clinicWitness,
          FormSignerRole.skinsyncAdmin,
        ]);
        expect(
          parsed.effectiveSigningPolicy.signingOrder,
          FormSigningOrder.sequential,
        );

        // Verify sample context resolves all tokens cleanly
        final ctx = FormWidgetLibraryCatalog.sampleFormContext();
        expect(ctx.resolveValue('clinic.legal_name'), 'SkinSync Aesthetic Clinic LLC');
        expect(ctx.resolveValue('clinic.owner_name'), 'Dr. Elena Rostova');
        expect(
          ctx.resolveValue('clinic.owner_title'),
          'Clinic Owner / Medical Director',
        );
        expect(
          ctx.resolveValue('form.skinsync_signer_name'),
          'SkinSync Authorized Representative',
        );

        // Verify legal_name alias falls back to clinic.name when omitted
        const fallbackCtx = FormContextHolder(
          clinicData: <String, dynamic>{'name': 'Radiance MedSpa'},
        );
        expect(fallbackCtx.resolveValue('clinic.legal_name'), 'Radiance MedSpa');

        // Verify roundtrip
        final roundtripped = FormDefinitionModel.fromJson(parsed.toJson());
        expect(roundtripped.fieldCount, parsed.fieldCount);
        expect(roundtripped.effectiveRequiredSigners, parsed.effectiveRequiredSigners);
      },
    );

    test(
      'MedSpaPdfGenerator generates multi-page A4 PDF for fully executed Master BAA without TooManyPagesException',
      () async {
        final parsed = FormSchemaJsonImporter.parse(
          File(templatePath).readAsStringSync(),
        );
        final ctx = FormWidgetLibraryCatalog.sampleFormContext();

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: parsed,
          submission: FormSubmissionModel(
            templateId: parsed.id ?? 1,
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
              'form.clinic_signer_name': 'Dr. Elena Rostova',
              'form.clinic_signer_title': 'Clinic Owner / Medical Director',
              'form.clinic_signed_date': '2026-12-14',
              'form.skinsync_signer_name': 'Waleed Ahmed',
              'form.skinsync_signer_title': 'Authorized Representative, SkinSync AI, Inc.',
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
