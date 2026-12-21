import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  group('SS-051 & SS-052 Internal Compliance Access Monitoring SDK Tests', () {
    const ss051Path =
        '../form_templates/SS-051_Minimum_necessary_role-to-PHI_access_matrix_2026-11-01.md';
    const ss052Path =
        '../form_templates/SS-052_Completed_access_review_2026-11-03.md';

    testWidgets(
      'SS-051 renders 5-col PHI access matrix, unprechecked attestation, pre-stamped Victoria Almanaseer (CEO) & Yasser Almanaseer (HIPAA Compliance Officer), and generates PDF',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final parsed = FormSchemaJsonImporter.parse(
          File(ss051Path).readAsStringSync(),
        );
        expect(FormContractValidator.validate(parsed), isEmpty);

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: rendererKey,
                formDefinition: parsed,
                formContext: const FormContextHolder(),
                audienceRole: FormAudienceRole.superAdmin,
                onSubmissionResult: (res) => submitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          rendererKey.currentState!.currentValues['form.skinsync_ceo_signature'],
          'Victoria Almanaseer',
        );
        expect(
          rendererKey
              .currentState!
              .currentValues['form.skinsync_admin_signature'],
          'Yasser Almanaseer',
        );
        expect(
          rendererKey.currentState!.currentValues['form.skinsync_signer_email'],
          'legal@skinsyncai.com',
        );

        // Scroll to bottom to verify approval section widgets render without overflow
        final listView = find.byType(ListView);
        expect(listView, findsOneWidget);
        await tester.drag(listView, const Offset(0, -3000));
        await tester.pumpAndSettle();
        await tester.drag(listView, const Offset(0, -3000));
        await tester.pumpAndSettle();

        expect(find.text('Victoria Almanaseer'), findsWidgets);
        expect(find.text('Chief Executive Officer'), findsWidgets);
        expect(find.text('Yasser Almanaseer'), findsWidgets);
        expect(find.text('HIPAA Compliance Officer'), findsWidgets);

        // Unchecked attestation blocks submission until actively checked
        expect(rendererKey.currentState!.validateAndSubmit(), isFalse);
        expect(submitted, isNull);

        // Check attestation and submit
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(submitted, isNotNull);
        expect(
          submitted!.signatures['form.skinsync_ceo_signature'],
          'Victoria Almanaseer',
        );
        expect(
          submitted!.signatures['form.skinsync_admin_signature'],
          'Yasser Almanaseer',
        );
        expect(
          submitted!
              .submission
              .signerRecords['form.skinsync_ceo_signature']
              ?.signerCredentials,
          'Chief Executive Officer',
        );

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: parsed,
          submission: submitted!.submission,
          formContext: const FormContextHolder(),
        );
        expect(pdfBytes, isNotEmpty);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );

    testWidgets(
      'SS-052 renders 6-system access review table, unprechecked attestation & canonical Yasser Almanaseer signature, and generates PDF',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final parsed = FormSchemaJsonImporter.parse(
          File(ss052Path).readAsStringSync(),
        );
        expect(FormContractValidator.validate(parsed), isEmpty);

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: rendererKey,
                formDefinition: parsed,
                formContext: const FormContextHolder(),
                audienceRole: FormAudienceRole.superAdmin,
                onSubmissionResult: (res) => submitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Google Workspace'), findsOneWidget);
        expect(find.text('AWS'), findsOneWidget);
        expect(find.text('SkinSync admin portal'), findsOneWidget);
        expect(find.text('Vanta'), findsOneWidget);
        expect(find.text('Stripe'), findsOneWidget);
        expect(find.text('Development tools'), findsOneWidget);

        expect(
          rendererKey
              .currentState!
              .currentValues['form.skinsync_admin_signature'],
          'Yasser Almanaseer',
        );
        expect(
          rendererKey.currentState!.currentValues['form.skinsync_signer_email'],
          'legal@skinsyncai.com',
        );

        // Unchecked reviewer attestation blocks submit
        expect(rendererKey.currentState!.validateAndSubmit(), isFalse);
        expect(submitted, isNull);

        await tester.drag(find.byType(ListView), const Offset(0, -1500));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(submitted, isNotNull);
        expect(submitted!.signatures['skinsync_admin'], 'Yasser Almanaseer');

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: parsed,
          submission: submitted!.submission,
          formContext: const FormContextHolder(),
        );
        expect(pdfBytes, isNotEmpty);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );
  });
}
