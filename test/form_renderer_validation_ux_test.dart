import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  testWidgets(
    'shows floating validation SnackBar, Jump action, and error summary banner on invalid submit',
    (tester) async {
      final definition = FormDefinitionModel(
        id: 1,
        title: 'Patient Consent',
        category: FormCategory.treatmentConsent,
        sections: <FormSectionModel>[
          FormSectionModel(
            id: 'sec_1',
            title: 'Patient Information',
            fields: <FormDynamicFieldModel>[
              const FormDynamicFieldModel(
                id: 'full_name',
                label: 'Full Legal Name',
                type: FormDynamicFieldType.shortText,
                isRequired: true,
              ),
              const FormDynamicFieldModel(
                id: 'dob',
                label: 'Date of Birth',
                type: FormDynamicFieldType.shortText,
                isRequired: true,
              ),
            ],
          ),
        ],
      );

      var submitted = false;

      await tester.pumpWidget(
        ScreenUtilPlusInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                formDefinition: definition,
                formContext: const FormContextHolder(),
                submitLabel: 'Sign & Submit',
                onSubmit: (_) => submitted = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign & Submit'));
      await tester.pumpAndSettle();

      expect(submitted, isFalse);
      expect(
        find.text('2 required fields need attention'),
        findsOneWidget,
      );
      expect(
        find.text('Tap to jump to: Full Legal Name'),
        findsOneWidget,
      );
      expect(
        find.text(
          '2 fields need attention — starting with "Full Legal Name".',
        ),
        findsOneWidget,
      );
      expect(find.text('Jump'), findsOneWidget);

      // Filling the first missing field decrements remaining count live.
      await tester.enterText(find.byType(TextFormField).first, 'Jane Doe');
      await tester.pumpAndSettle();

      expect(
        find.text('1 required field needs attention'),
        findsOneWidget,
      );
      expect(
        find.text('Tap to jump to: Date of Birth'),
        findsOneWidget,
      );

      // Filling the second field clears the banner and allows submit.
      await tester.enterText(find.byType(TextFormField).last, '1992-04-12');
      await tester.pumpAndSettle();

      expect(find.text('1 required field needs attention'), findsNothing);

      await tester.tap(find.text('Sign & Submit'));
      await tester.pumpAndSettle();
      expect(submitted, isTrue);
    },
  );
}
