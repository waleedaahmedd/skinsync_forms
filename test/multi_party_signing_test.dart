import 'package:flutter_test/flutter_test.dart';
import 'package:skinsync_forms/skinsync_forms.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

void main() {
  FormDefinitionModel buildMultiPartyForm({
    List<FormSignerRole> signerRoles = const <FormSignerRole>[
      FormSignerRole.patient,
      FormSignerRole.provider,
    ],
    FormSigningOrder signingOrder = FormSigningOrder.sequential,
    bool lockSignerFieldsAfterSign = true,
  }) {
    final fields = <FormDynamicFieldModel>[
      const FormDynamicFieldModel(
        id: 'f_notes',
        fieldKey: 'form.patient_notes',
        label: 'Patient Notes',
        type: FormDynamicFieldType.shortText,
        isRequired: true,
        rolePermissions: FieldRolePermissions(
          visibleTo: <FormAudienceRole>[
            FormAudienceRole.patient,
            FormAudienceRole.provider,
            FormAudienceRole.clinicStaff,
          ],
          editableBy: <FormAudienceRole>[FormAudienceRole.patient],
        ),
      ),
      const FormDynamicFieldModel(
        id: 'f_provider_note',
        fieldKey: 'form.provider_assessment',
        label: 'Provider Assessment',
        type: FormDynamicFieldType.shortText,
        isRequired: false,
        rolePermissions: FieldRolePermissions(
          visibleTo: <FormAudienceRole>[
            FormAudienceRole.patient,
            FormAudienceRole.provider,
            FormAudienceRole.clinicStaff,
          ],
          editableBy: <FormAudienceRole>[FormAudienceRole.provider],
        ),
      ),
      for (final role in signerRoles)
        FormDynamicFieldModel(
          id: 'sig_${role.value}',
          fieldKey: 'form.${role.value}_signature',
          label: '${role.shortLabel} Signature',
          type: FormDynamicFieldType.signature,
          signerRole: role,
          isRequired: true,
          rolePermissions: FieldRolePermissions.forSignerRole(role),
        ),
    ];

    return FormDefinitionModel(
      id: 101,
      name: 'Treatment Consent (Multi-Party)',
      version: 'v1.0',
      signingPolicy: FormSigningPolicy(
        requiredSigners: signerRoles,
        signingOrder: signingOrder,
        lockOnAllRequiredSigned: true,
        lockSignerFieldsAfterSign: lockSignerFieldsAfterSign,
      ),
      sections: <FormSectionModel>[
        FormSectionModel(
          id: 'sec_1',
          title: 'Consent & Signatures',
          fields: fields,
        ),
      ],
    );
  }

  group('Multi-Party Signing Policy & Permission Locking', () {
    test('effectiveRequiredSigners derives signers in section order', () {
      final form = buildMultiPartyForm(
        signerRoles: const <FormSignerRole>[
          FormSignerRole.patient,
          FormSignerRole.provider,
          FormSignerRole.clinicWitness,
        ],
      );

      expect(form.isMultiPartySignatureForm, isTrue);
      expect(
        form.effectiveRequiredSigners,
        const <FormSignerRole>[
          FormSignerRole.patient,
          FormSignerRole.provider,
          FormSignerRole.clinicWitness,
        ],
      );

      final json = form.toJson();
      expect(json['required_signers'], <String>[
        'patient',
        'provider',
        'clinic_witness',
      ]);
      expect(
        (json['signing_policy'] as Map<String, dynamic>)['signing_order'],
        'sequential',
      );

      final parsed = FormDefinitionModel.fromJson(json);
      expect(parsed.effectiveRequiredSigners.length, 3);
      expect(
        parsed.effectiveSigningPolicy.signingOrder,
        FormSigningOrder.sequential,
      );
      expect(parsed.effectiveSigningPolicy.lockSignerFieldsAfterSign, isTrue);
    });

    test('permission resolver locks prior signer fields after they sign', () {
      final form = buildMultiPartyForm();
      final patientNotes = form.sections.first.fields[0];
      final providerAssessment = form.sections.first.fields[1];
      final patientSig = form.sections.first.fields[2];
      final providerSig = form.sections.first.fields[3];

      // Before anyone signs:
      expect(
        FormsPermissionResolver.canEditField(
          patientNotes,
          FormAudienceRole.patient,
          false,
        ),
        isTrue,
      );
      expect(
        FormsPermissionResolver.canEditField(
          patientSig,
          FormAudienceRole.patient,
          false,
        ),
        isTrue,
      );
      expect(
        FormsPermissionResolver.canEditField(
          providerSig,
          FormAudienceRole.patient,
          false,
        ),
        isFalse,
      );

      // After patient signs:
      const completed = <FormSignerRole>{FormSignerRole.patient};
      expect(
        FormsPermissionResolver.canEditField(
          patientNotes,
          FormAudienceRole.patient,
          false,
          completedSigners: completed,
          lockSignerFieldsAfterSign: true,
        ),
        isFalse,
      );
      expect(
        FormsPermissionResolver.canEditField(
          patientSig,
          FormAudienceRole.patient,
          false,
          completedSigners: completed,
          lockSignerFieldsAfterSign: true,
        ),
        isFalse,
      );
      expect(
        FormsPermissionResolver.canEditField(
          patientNotes,
          FormAudienceRole.provider,
          false,
          completedSigners: completed,
          lockSignerFieldsAfterSign: true,
        ),
        isFalse,
      );
      expect(
        FormsPermissionResolver.canEditField(
          providerAssessment,
          FormAudienceRole.provider,
          false,
          completedSigners: completed,
          lockSignerFieldsAfterSign: true,
        ),
        isTrue,
      );
      expect(
        FormsPermissionResolver.canEditField(
          providerSig,
          FormAudienceRole.provider,
          false,
          completedSigners: completed,
          lockSignerFieldsAfterSign: true,
        ),
        isTrue,
      );
    });

    test('submission model enforces sequential turn order and final lock', () {
      const partial = FormSubmissionModel(
        submissionId: 'sub_1',
        templateId: 101,
        templateVersion: 'v1.0',
        status: FormSubmissionStatus.partiallySigned,
        requiredSigners: <FormSignerRole>[
          FormSignerRole.patient,
          FormSignerRole.provider,
          FormSignerRole.clinicWitness,
        ],
        completedSigners: <FormSignerRole>[FormSignerRole.patient],
        signingOrder: FormSigningOrder.sequential,
      );

      expect(partial.isPartiallySigned, isTrue);
      expect(partial.isLocked, isFalse);
      expect(partial.isFinalExecution, isFalse);
      expect(partial.nextRequiredSigner, FormSignerRole.provider);
      expect(partial.canAudienceSignNow(FormAudienceRole.patient), isFalse);
      expect(partial.canAudienceSignNow(FormAudienceRole.provider), isTrue);
      expect(partial.canAudienceSignNow(FormAudienceRole.clinicStaff), isFalse);
      expect(partial.pendingSigners, const <FormSignerRole>[
        FormSignerRole.provider,
        FormSignerRole.clinicWitness,
      ]);

      const fullySigned = FormSubmissionModel(
        submissionId: 'sub_1',
        templateId: 101,
        templateVersion: 'v1.0',
        status: FormSubmissionStatus.signed,
        requiredSigners: <FormSignerRole>[
          FormSignerRole.patient,
          FormSignerRole.provider,
          FormSignerRole.clinicWitness,
        ],
        completedSigners: <FormSignerRole>[
          FormSignerRole.patient,
          FormSignerRole.provider,
          FormSignerRole.clinicWitness,
        ],
        signingOrder: FormSigningOrder.sequential,
        isLockedOverride: true,
      );

      expect(fullySigned.isLocked, isTrue);
      expect(fullySigned.isFinalExecution, isTrue);
      expect(fullySigned.pendingSigners, isEmpty);
      expect(
        fullySigned.canAudienceSignNow(FormAudienceRole.provider),
        isFalse,
      );
    });

    test(
      'MedSpaPdfGenerator renders valid draft preview PDF for partial submission',
      () async {
        final form = buildMultiPartyForm();
        const partial = FormSubmissionModel(
          submissionId: 'sub_draft',
          templateId: 101,
          templateVersion: 'v1.0',
          status: FormSubmissionStatus.partiallySigned,
          requiredSigners: <FormSignerRole>[
            FormSignerRole.patient,
            FormSignerRole.provider,
          ],
          completedSigners: <FormSignerRole>[FormSignerRole.patient],
          responses: <String, dynamic>{'form.patient_notes': 'No allergies'},
          signatures: <String, String>{
            'form.patient_signature': 'signed_by_patient',
          },
        );

        final bytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: form,
          submission: partial,
          formContext: FormsBindingRegistry.samplePreviewContext(),
        );

        expect(bytes, isNotEmpty);
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      },
    );

    testWidgets(
      'SkinSyncFormRenderer auto-fills Yasser Almanaseer on skinsync_admin signature for superAdmin',
      (WidgetTester tester) async {
        final adminForm = FormDefinitionModel(
          id: 202,
          name: 'Clinic Mutual BAA',
          signingPolicy: const FormSigningPolicy(
            requiredSigners: <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            signingOrder: FormSigningOrder.sequential,
          ),
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_sig',
              title: 'Signatures',
              fields: <FormDynamicFieldModel>[
                const FormDynamicFieldModel(
                  id: 'clinic_sig',
                  fieldKey: 'form.clinic_signature',
                  label: 'Clinic Signature',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  signerRole: FormSignerRole.clinicWitness,
                  rolePermissions: FieldRolePermissions.clinicWitnessSignature,
                ),
                const FormDynamicFieldModel(
                  id: 'admin_sig',
                  fieldKey: 'form.skinsync_admin_signature',
                  label: 'SkinSync Admin Signature',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  signerRole: FormSignerRole.skinsyncAdmin,
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
              ],
            ),
          ],
        );

        const partialByClinic = FormSubmissionModel(
          submissionId: 'sub_clinic_1',
          templateId: 202,
          templateVersion: 'v1.0',
          status: FormSubmissionStatus.partiallySigned,
          requiredSigners: <FormSignerRole>[
            FormSignerRole.clinicWitness,
            FormSignerRole.skinsyncAdmin,
          ],
          completedSigners: <FormSignerRole>[FormSignerRole.clinicWitness],
          responses: <String, dynamic>{
            'form.clinic_signature': 'Clinic Owner Signed',
            'form.skinsync_admin_signature': '',
          },
          signatures: <String, String>{
            'clinic_witness': 'Clinic Owner Signed',
            'form.clinic_signature': 'Clinic Owner Signed',
          },
        );

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: rendererKey,
                formDefinition: adminForm,
                formContext: FormsBindingRegistry.samplePreviewContext(),
                audienceRole: FormAudienceRole.superAdmin,
                existingSubmission: partialByClinic,
                onSubmissionResult: (res) => submitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          rendererKey.currentState!.currentValues['form.skinsync_admin_signature'],
          SkinSyncSignatureCodec.defaultAdminSignatureName,
        );
        expect(find.text('Yasser Almanaseer'), findsOneWidget);

        final ok = rendererKey.currentState!.validateAndSubmit();
        expect(ok, isTrue);
        expect(submitted, isNotNull);
        expect(
          submitted!.signatures['skinsync_admin'],
          'Yasser Almanaseer',
        );
        expect(
          submitted!.submission.signerRecords['skinsync_admin']?.signerName,
          'Yasser Almanaseer',
        );
        expect(submitted!.shouldGenerateFinalPdf, isTrue);
      },
    );

    testWidgets(
      'SkinSyncFormRenderer does not auto-fill admin signature when readOnly or clinicAdmin',
      (WidgetTester tester) async {
        final adminForm = FormDefinitionModel(
          id: 203,
          name: 'Clinic Mutual BAA',
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_sig',
              title: 'Signatures',
              fields: <FormDynamicFieldModel>[
                const FormDynamicFieldModel(
                  id: 'admin_sig',
                  fieldKey: 'form.skinsync_admin_signature',
                  label: 'SkinSync Admin Signature',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  signerRole: FormSignerRole.skinsyncAdmin,
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
              ],
            ),
          ],
        );

        final readOnlyKey = GlobalKey<SkinSyncFormRendererState>();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: readOnlyKey,
                formDefinition: adminForm,
                formContext: FormsBindingRegistry.samplePreviewContext(),
                audienceRole: FormAudienceRole.superAdmin,
                isReadOnly: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          readOnlyKey.currentState!.currentValues['form.skinsync_admin_signature'],
          isNull,
        );

        final clinicKey = GlobalKey<SkinSyncFormRendererState>();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: clinicKey,
                formDefinition: adminForm,
                formContext: FormsBindingRegistry.samplePreviewContext(),
                audienceRole: FormAudienceRole.clinicAdmin,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          clinicKey.currentState!.currentValues['form.skinsync_admin_signature'],
          isNull,
        );
      },
    );
  });
}
