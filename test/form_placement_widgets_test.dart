import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  group('FormContextType & defaultContextsForCategory', () {
    test('provides clear placement & short labels and profile grouping', () {
      expect(FormContextType.patient.placementLabel, 'Patient Profile');
      expect(FormContextType.patient.isProfileLevel, isTrue);
      expect(FormContextType.clinic.placementLabel, 'Clinic Profile');
      expect(FormContextType.clinic.isProfileLevel, isTrue);
      expect(FormContextType.appointment.placementLabel, 'Appointment');
      expect(FormContextType.appointment.isProfileLevel, isFalse);
      expect(FormContextType.treatmentSession.shortLabel, 'Session');
    });

    test('returns category-aligned defaults', () {
      expect(
        FormDefinitionModel.defaultContextsForCategory('skinsync_to_clinic'),
        <FormContextType>[FormContextType.clinic],
      );
      expect(
        FormDefinitionModel.defaultContextsForCategory('skinsync_to_patient'),
        <FormContextType>[
          FormContextType.patient,
          FormContextType.patientOnboarding,
        ],
      );
      expect(
        FormDefinitionModel.defaultContextsForCategory('employee_hr'),
        <FormContextType>[FormContextType.provider, FormContextType.clinic],
      );
    });
  });

  group('SkinSyncFormPlacementSelector', () {
    testWidgets('toggles contexts in canonical order and prevents empty list', (
      WidgetTester tester,
    ) async {
      var selected = <FormContextType>[FormContextType.appointment];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SkinSyncFormPlacementSelector(
                  selectedContexts: selected,
                  onChanged: (next) => setState(() => selected = next),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('Profile & Account Level'), findsOneWidget);
      expect(find.text('Appointment & Clinical Level'), findsOneWidget);

      // Tapping the only selected chip does not remove it.
      await tester.tap(find.byKey(const ValueKey<String>('placement_chip_appointment')));
      await tester.pumpAndSettle();
      expect(selected, <FormContextType>[FormContextType.appointment]);

      // Adding Patient Profile puts it ahead of Appointment (canonical order).
      await tester.tap(find.byKey(const ValueKey<String>('placement_chip_patient')));
      await tester.pumpAndSettle();
      expect(selected, <FormContextType>[
        FormContextType.patient,
        FormContextType.appointment,
      ]);

      // Now Appointment can be deselected since Patient Profile remains.
      await tester.tap(find.byKey(const ValueKey<String>('placement_chip_appointment')));
      await tester.pumpAndSettle();
      expect(selected, <FormContextType>[FormContextType.patient]);
    });
  });

  group('SkinSyncFormPlacementBadges', () {
    testWidgets('renders compact pills with +N overflow indicator', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SkinSyncFormPlacementBadges(
              contexts: <FormContextType>[
                FormContextType.patient,
                FormContextType.appointment,
                FormContextType.treatmentSession,
                FormContextType.followUp,
              ],
              maxVisible: 2,
            ),
          ),
        ),
      );

      expect(find.text('Patient Profile'), findsOneWidget);
      expect(find.text('Appointment'), findsOneWidget);
      expect(find.text('+2'), findsOneWidget);
      expect(find.text('Session'), findsNothing);
    });
  });
}
