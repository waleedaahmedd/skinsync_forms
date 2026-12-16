import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  group('FormDeliveryPolicy model & serialization', () {
    test('recommendedForTrigger returns sensible defaults for key triggers', () {
      final faceScan = FormDeliveryPolicy.recommendedForTrigger(
        FormTriggerPoint.patientPreFaceScan,
      );
      expect(faceScan.triggerPoint, FormTriggerPoint.patientPreFaceScan);
      expect(faceScan.scope, FormSigningScope.patientGlobal);
      expect(faceScan.frequency, FormSigningFrequency.oncePerVersion);
      expect(faceScan.resignOnVersionBump, isTrue);
      expect(faceScan.isBlocking, isTrue);
      expect(faceScan.shortBadgeLabel, 'Pre-Face Scan • Per Version');

      final clinicOnboarding = FormDeliveryPolicy.recommendedForTrigger(
        FormTriggerPoint.clinicOnboardingCompliance,
      );
      expect(clinicOnboarding.scope, FormSigningScope.perClinic);
      expect(clinicOnboarding.frequency, FormSigningFrequency.oncePerVersion);

      final preVisit = FormDeliveryPolicy.recommendedForTrigger(
        FormTriggerPoint.appointmentPreVisit,
      );
      expect(preVisit.scope, FormSigningScope.perAppointment);
      expect(preVisit.frequency, FormSigningFrequency.everyOccurrence);
      expect(preVisit.isBlocking, isTrue);
    });

    test('JSON round-trip preserves every_n_days and plainEnglishSummary', () {
      const policy = FormDeliveryPolicy(
        triggerPoint: FormTriggerPoint.appointmentPreVisit,
        scope: FormSigningScope.patientPerClinic,
        frequency: FormSigningFrequency.everyNDays,
        validForDays: 365,
        resignOnVersionBump: true,
        isBlocking: true,
      );

      final json = policy.toJson();
      expect(json['trigger_point'], 'appointment_pre_visit');
      expect(json['scope'], 'patient_per_clinic');
      expect(json['frequency'], 'every_n_days');
      expect(json['valid_for_days'], 365);
      expect(json['resign_on_version_bump'], isTrue);
      expect(json['is_blocking'], isTrue);

      final parsed = FormDeliveryPolicy.fromJson(json);
      expect(parsed, policy);
      expect(parsed.plainEnglishSummary, contains('365 days'));
      expect(parsed.plainEnglishSummary, contains('blocks until signed'));
    });

    test('FormDefinitionModel round-trips delivery_policy and change_notes', () {
      final form = FormDefinitionModel(
        id: 42,
        name: 'Facial Biometric Scan Consent',
        globalSku: 'FACE-SCAN-CONS',
        version: 'v2.0',
        changeNotes: 'Updated retention window to 3 years.',
        deliveryPolicy: FormDeliveryPolicy.recommendedForTrigger(
          FormTriggerPoint.patientPreFaceScan,
        ),
      );

      final raw = form.toJson();
      expect(raw['change_notes'], 'Updated retention window to 3 years.');
      expect(raw['delivery_policy'], isA<Map<String, dynamic>>());

      final restored = FormDefinitionModel.fromJson(raw);
      expect(restored.changeNotes, 'Updated retention window to 3 years.');
      expect(
        restored.effectiveDeliveryPolicy.triggerPoint,
        FormTriggerPoint.patientPreFaceScan,
      );
      expect(
        restored.effectiveDeliveryPolicy.scope,
        FormSigningScope.patientGlobal,
      );
    });

    test('supports custom trigger keys, FormTargetApp, and slug generation', () {
      expect(
        FormTriggerDefinition.slugifyKey(
          FormTargetApp.patientApp,
          'Before Membership Checkout',
        ),
        'patient_before_membership_checkout',
      );
      expect(
        FormTriggerDefinition.isValidTriggerKey(
          'patient_before_membership_checkout',
        ),
        isTrue,
      );
      expect(FormTriggerDefinition.isValidTriggerKey('Bad Key!'), isFalse);

      const customTrigger = FormTriggerDefinition(
        triggerKey: 'clinic_before_payout_setup',
        label: 'Before Payout Setup',
        description: 'Prompted before Stripe Connect onboarding.',
        targetApp: FormTargetApp.clinicPortal,
        defaultScope: FormSigningScope.perClinic,
        defaultFrequency: FormSigningFrequency.oncePerVersion,
      );

      final policy = FormDeliveryPolicy.recommendedForTriggerDefinition(
        customTrigger,
      );
      expect(policy.effectiveTriggerKey, 'clinic_before_payout_setup');
      expect(policy.effectiveTargetApp, FormTargetApp.clinicPortal);
      expect(policy.isCustomTrigger, isTrue);
      expect(policy.isAutomaticTrigger, isTrue);

      final json = policy.toJson();
      expect(json['target_app'], 'clinic_portal');
      expect(json['trigger_point'], 'clinic_before_payout_setup');

      final restored = FormDeliveryPolicy.fromJson(json);
      expect(restored.effectiveTriggerKey, 'clinic_before_payout_setup');
      expect(restored.effectiveTargetApp, FormTargetApp.clinicPortal);
      expect(restored.isCustomTrigger, isTrue);
      expect(
        restored.displayTriggerLabel(const <FormTriggerDefinition>[
          customTrigger,
        ]),
        'Before Payout Setup',
      );
    });
  });

  group('FormVersionDiffSummary', () {
    test('detects added, modified, removed fields and policy changes', () {
      final v1 = FormVersionHistoryEntry(
        versionId: 'ver_1',
        versionNumber: 'v1.0',
        status: FormStatus.published,
        updatedAt: DateTime(2026, 1, 1),
        updatedBy: 'Admin A',
        fieldCount: 2,
        sectionCount: 1,
        deliveryPolicySnapshot: FormDeliveryPolicy.recommendedForTrigger(
          FormTriggerPoint.manualOnly,
        ),
        sectionsSnapshot: const <FormSectionModel>[
          FormSectionModel(
            id: 'sec_1',
            title: 'Consent',
            fields: <FormDynamicFieldModel>[
              FormDynamicFieldModel(
                id: 'f1',
                fieldKey: 'full_name',
                type: FormDynamicFieldType.shortText,
                label: 'Patient Name',
                isRequired: true,
              ),
              FormDynamicFieldModel(
                id: 'f2',
                fieldKey: 'legacy_note',
                type: FormDynamicFieldType.shortText,
                label: 'Legacy Note',
              ),
            ],
          ),
        ],
      );

      final v2 = FormVersionHistoryEntry(
        versionId: 'ver_2',
        versionNumber: 'v2.0',
        status: FormStatus.published,
        updatedAt: DateTime(2026, 6, 1),
        updatedBy: 'Admin B',
        notes: 'Migrated to automated pre-face-scan trigger.',
        fieldCount: 2,
        sectionCount: 1,
        deliveryPolicySnapshot: FormDeliveryPolicy.recommendedForTrigger(
          FormTriggerPoint.patientPreFaceScan,
        ),
        sectionsSnapshot: const <FormSectionModel>[
          FormSectionModel(
            id: 'sec_1',
            title: 'Consent',
            fields: <FormDynamicFieldModel>[
              FormDynamicFieldModel(
                id: 'f1',
                fieldKey: 'full_name',
                type: FormDynamicFieldType.shortText,
                label: 'Legal Full Name',
                isRequired: true,
              ),
              FormDynamicFieldModel(
                id: 'f3',
                fieldKey: 'biometric_ack',
                type: FormDynamicFieldType.singleCheckbox,
                label: 'I consent to biometric processing',
                isRequired: true,
              ),
            ],
          ),
        ],
      );

      final diff = FormVersionDiffSummary.compare(older: v1, newer: v2);
      expect(diff.hasChanges, isTrue);
      expect(diff.addedFields, hasLength(1));
      expect(diff.addedFields.first, contains('biometric_ack'));
      expect(diff.removedFields, hasLength(1));
      expect(diff.removedFields.first, contains('legacy_note'));
      expect(diff.modifiedFields, hasLength(1));
      expect(diff.modifiedFields.first, contains('full_name'));
      expect(diff.policyChanges, isNotEmpty);
    });
  });

  group('Delivery Policy & Version History Widgets', () {
    testWidgets(
      'SkinSyncFormDeliveryPolicyEditor renders summary and updates policy',
      (tester) async {
        FormDeliveryPolicy current = FormDeliveryPolicy.recommendedForTrigger(
          FormTriggerPoint.patientPreFaceScan,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return SkinSyncFormDeliveryPolicyEditor(
                      policy: current,
                      onChanged: (next) => setState(() => current = next),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.text('Runtime Rule Summary'), findsOneWidget);
        expect(
          find.textContaining('Before AI Face Scan (Image Capture)'),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'SkinSyncFormVersionHistoryDialog loads async versions, expands diff, and restores older snapshot',
      (tester) async {
        FormVersionHistoryEntry? restoredEntry;
        final v1 = FormVersionHistoryEntry(
          versionId: 'ver_1',
          versionNumber: 'v1.0',
          status: FormStatus.published,
          updatedAt: DateTime(2026, 2, 10, 9, 30),
          updatedBy: 'Yasser Almanaseer',
          notes: 'Initial release',
          fieldCount: 1,
          sectionCount: 1,
          sectionsSnapshot: const <FormSectionModel>[
            FormSectionModel(
              id: 'sec_1',
              title: 'Terms',
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'f1',
                  fieldKey: 'agree_v1',
                  type: FormDynamicFieldType.singleCheckbox,
                  label: 'I agree',
                ),
              ],
            ),
          ],
        );
        final v2 = FormVersionHistoryEntry(
          versionId: 'ver_2',
          versionNumber: 'v2.0',
          status: FormStatus.published,
          updatedAt: DateTime(2026, 4, 12, 14, 15),
          updatedBy: 'Yasser Almanaseer',
          notes: 'Added AI disclosure checkbox',
          fieldCount: 2,
          sectionCount: 1,
          sectionsSnapshot: const <FormSectionModel>[
            FormSectionModel(
              id: 'sec_1',
              title: 'Terms',
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'f1',
                  fieldKey: 'agree_v1',
                  type: FormDynamicFieldType.singleCheckbox,
                  label: 'I agree',
                ),
                FormDynamicFieldModel(
                  id: 'f2',
                  fieldKey: 'ai_disclosure',
                  type: FormDynamicFieldType.singleCheckbox,
                  label: 'AI Disclosure',
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormVersionHistoryDialog(
                form: const FormDefinitionModel(
                  id: 10,
                  name: 'Privacy Policy',
                  version: 'v2.0',
                ),
                onLoadVersions: () async => <FormVersionHistoryEntry>[v2, v1],
                onRestoreVersion: (entry) => restoredEntry = entry,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('v2.0'), findsOneWidget);
        expect(find.text('v1.0'), findsOneWidget);
        expect(find.text('Added AI disclosure checkbox'), findsOneWidget);
        expect(find.text('Changes vs v1.0'), findsOneWidget);

        await tester.tap(find.text('Changes vs v1.0'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Added field: AI Disclosure'), findsOneWidget);

        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(restoredEntry?.versionNumber, 'v1.0');
      },
    );

    testWidgets(
      'SkinSyncFormDeliveryPolicyEditor supports multi-app multi-trigger selection without switch and shows Signing Scope descriptions',
      (tester) async {
        FormDeliveryPolicy current = const FormDeliveryPolicy();
        const backendTriggers = <FormTriggerDefinition>[
          FormTriggerDefinition(
            triggerKey: 'patient_pre_booking',
            label: 'Before Booking Confirmation',
            description: 'Shown in Patient App before confirming booking.',
            targetApp: FormTargetApp.patientApp,
            defaultScope: FormSigningScope.patientPerClinic,
            defaultFrequency: FormSigningFrequency.oncePerVersion,
          ),
          FormTriggerDefinition(
            triggerKey: 'clinic_appointment_checkin',
            label: 'Appointment Check-In',
            description: 'Shown in Clinic Portal when checking in patient.',
            targetApp: FormTargetApp.clinicPortal,
            defaultScope: FormSigningScope.perAppointment,
            defaultFrequency: FormSigningFrequency.everyOccurrence,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return SkinSyncFormDeliveryPolicyEditor(
                      policy: current,
                      customTriggers: backendTriggers,
                      onCreateCustomTrigger: (draft) async => draft,
                      onChanged: (next) => setState(() => current = next),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        // Starts in Manual Attachment Only with no master toggle switch.
        expect(
          find.byKey(const ValueKey<String>('manual_only_status_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('toggle_auto_runtime_trigger')),
          findsNothing,
        );
        // Signing Scope description is visible inline.
        expect(
          find.text(FormSigningScope.perAppointment.description),
          findsOneWidget,
        );

        // Select a trigger in Patient App.
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'trigger_option_patient_app_patient_pre_booking',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(current.effectiveTriggers, hasLength(1));
        expect(current.matchesTriggerKey('patient_pre_booking'), isTrue);

        // Switch to Clinic Portal tab and ALSO select a clinic trigger.
        await tester.tap(
          find.byKey(const ValueKey<String>('target_app_clinic_portal')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'trigger_option_clinic_portal_clinic_appointment_checkin',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(current.effectiveTriggers, hasLength(2));
        expect(current.matchesTriggerKey('patient_pre_booking'), isTrue);
        expect(current.matchesTriggerKey('clinic_appointment_checkin'), isTrue);
        expect(find.text('Active Runtime Triggers (2)'), findsOneWidget);

        // JSON round-trip preserves both multi-app triggers.
        final restored = FormDeliveryPolicy.fromJson(current.toJson());
        expect(restored.effectiveTriggers, hasLength(2));
        expect(restored, current);
      },
    );

    testWidgets(
      'SkinSyncFormDeliveryPolicyEditor shows empty-state card with zero hardcoded triggers when backend list is empty',
      (tester) async {
        FormDeliveryPolicy current = const FormDeliveryPolicy();

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SkinSyncFormDeliveryPolicyEditor(
                  policy: current,
                  customTriggers: const <FormTriggerDefinition>[],
                  onCreateCustomTrigger: (draft) async => draft,
                  onChanged: (next) => current = next,
                ),
              ),
            ),
          ),
        );

        expect(
          find.textContaining('No trigger points registered for'),
          findsOneWidget,
        );
        expect(find.textContaining('Before AI Face Scan'), findsNothing);
      },
    );

    testWidgets(
      'SkinSyncFormBuilder renders Form Configuration button and hides listing details card when onOpenConfiguration is provided',
      (tester) async {
        tester.view.physicalSize = const Size(1680, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        FormDefinitionModel? latestChanged;
        bool configOpened = false;

        const initial = FormDefinitionModel(
          id: 99,
          name: 'Original Form',
          version: 'v1.0',
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_1',
              title: 'Consent Section',
              fields: <FormDynamicFieldModel>[
                FormDynamicFieldModel(
                  id: 'f1',
                  fieldKey: 'agree_checkbox',
                  type: FormDynamicFieldType.singleCheckbox,
                  label: 'I agree',
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: SkinSyncFormBuilder(
              initialDefinition: initial,
              config: FormBuilderConfig.admin(
                onOpenConfiguration: (current) async {
                  configOpened = true;
                  return current.copyWith(
                    name: 'Updated Form Name',
                    version: 'v2.0',
                  );
                },
              ),
              onChanged: (updated) => latestChanged = updated,
              onSaveDraft: (_) {},
              onPublish: (_) {},
            ),
          ),
        );

        await tester.pumpAndSettle();

        final configBtn = find.byKey(
          const ValueKey<String>('builder_form_configuration_btn'),
        );
        expect(configBtn, findsOneWidget);
        // Inline listing details card is hidden when external configuration dialog is enabled.
        expect(find.text('Form Listing & Audit Details'), findsNothing);

        await tester.ensureVisible(configBtn);
        await tester.tap(configBtn);
        await tester.pumpAndSettle();

        expect(configOpened, isTrue);
        expect(latestChanged?.name, 'Updated Form Name');
        expect(latestChanged?.version, 'v2.0');
        // Canvas sections must be preserved after updating configuration.
        expect(latestChanged?.sections, hasLength(1));
        expect(latestChanged?.sections.first.fields, hasLength(1));
      },
    );
  });
}
