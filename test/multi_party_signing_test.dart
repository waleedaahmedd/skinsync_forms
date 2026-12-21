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
      'SkinSyncFormRenderer universally auto-fills Yasser Almanaseer & HIPAA Compliance Officer across all roles and finalizes immediately on clinic sign',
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
                const FormDynamicFieldModel(
                  id: 'admin_name',
                  fieldKey: 'form.skinsync_signer_name',
                  label: 'SkinSync Representative Name',
                  type: FormDynamicFieldType.shortText,
                  isRequired: true,
                  profileMapping: 'form.skinsync_signer_name',
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
                const FormDynamicFieldModel(
                  id: 'admin_title',
                  fieldKey: 'form.skinsync_signer_title',
                  label: 'SkinSync Representative Title',
                  type: FormDynamicFieldType.shortText,
                  isRequired: true,
                  defaultValue: 'Authorized Representative, SkinSync AI Inc.',
                  profileMapping: 'form.skinsync_signer_title',
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
              ],
            ),
          ],
        );

        // 1. Clinic Admin opens pending form with empty context -> SkinSync Admin
        //    signature, name, and designation are universally pre-filled & locked,
        //    and clinic fields remain editable.
        final clinicKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: clinicKey,
                formDefinition: adminForm,
                formContext: const FormContextHolder(
                  clinicData: <String, dynamic>{'name': 'Glow MedSpa'},
                ),
                audienceRole: FormAudienceRole.clinicAdmin,
                initialValues: const <String, dynamic>{
                  'form.clinic_signature': 'Dr. Elena Rostova',
                },
                onSubmissionResult: (res) => submitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          clinicKey.currentState!.currentValues['form.skinsync_admin_signature'],
          SkinSyncSignatureCodec.defaultAdminSignatureName,
        );
        expect(
          clinicKey.currentState!.currentValues['form.skinsync_signer_name'],
          'Yasser Almanaseer',
        );
        expect(
          clinicKey.currentState!.currentValues['form.skinsync_signer_title'],
          'HIPAA Compliance Officer',
        );
        expect(find.text('Yasser Almanaseer'), findsWidgets);
        expect(find.text('HIPAA Compliance Officer'), findsWidgets);

        // Clinic submits -> NO pending admin counter-sign; immediate final PDF!
        final ok = clinicKey.currentState!.validateAndSubmit();
        expect(ok, isTrue);
        expect(submitted, isNotNull);
        expect(submitted!.pendingSigners, isEmpty);
        expect(submitted!.shouldGenerateFinalPdf, isTrue);
        expect(submitted!.submission.status, FormSubmissionStatus.signed);
        expect(
          submitted!.signatures['clinic_witness'],
          'Dr. Elena Rostova',
        );
        expect(
          submitted!.signatures['skinsync_admin'],
          'Yasser Almanaseer',
        );
        expect(
          submitted!.submission.signerRecords['skinsync_admin']?.signerName,
          'Yasser Almanaseer',
        );
        expect(
          submitted!
              .submission
              .signerRecords['skinsync_admin']
              ?.signerCredentials,
          'HIPAA Compliance Officer',
        );

        // Final PDF generates cleanly with default admin signature & designation
        final pdfBytes = await submitted!.generatePdfBytes();
        expect(pdfBytes, isNotEmpty);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );

    testWidgets(
      'SkinSyncFormRenderer auto-fills Yasser Almanaseer & HIPAA Compliance Officer in readOnly, patient, and superAdmin modes',
      (WidgetTester tester) async {
        final adminForm = FormDefinitionModel(
          id: 203,
          name: 'Platform Compliance Agreement',
          signingPolicy: const FormSigningPolicy(
            requiredSigners: <FormSignerRole>[
              FormSignerRole.patient,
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
                  id: 'patient_sig',
                  fieldKey: 'form.patient_signature',
                  label: 'Patient Signature',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  signerRole: FormSignerRole.patient,
                  rolePermissions: FieldRolePermissions.patientSignature,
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

        // Read-only viewer mode
        final readOnlyKey = GlobalKey<SkinSyncFormRendererState>();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: readOnlyKey,
                formDefinition: adminForm,
                formContext: const FormContextHolder(),
                audienceRole: FormAudienceRole.superAdmin,
                isReadOnly: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          readOnlyKey
              .currentState!
              .currentValues['form.skinsync_admin_signature'],
          'Yasser Almanaseer',
        );
        expect(find.text('Yasser Almanaseer'), findsOneWidget);
        expect(find.text('HIPAA Compliance Officer'), findsOneWidget);

        // Patient interactive mode: patient signs and immediately converts to final PDF
        final patientKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? patientSubmitted;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: patientKey,
                formDefinition: adminForm,
                formContext: const FormContextHolder(
                  patientData: <String, dynamic>{'full_name': 'Jane Doe'},
                ),
                audienceRole: FormAudienceRole.patient,
                initialValues: const <String, dynamic>{
                  'form.patient_signature': 'Jane Doe',
                },
                onSubmissionResult: (res) => patientSubmitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          patientKey
              .currentState!
              .currentValues['form.skinsync_admin_signature'],
          'Yasser Almanaseer',
        );
        expect(patientKey.currentState!.validateAndSubmit(), isTrue);
        expect(patientSubmitted, isNotNull);
        expect(patientSubmitted!.shouldGenerateFinalPdf, isTrue);
        expect(patientSubmitted!.pendingSigners, isEmpty);
        expect(
          patientSubmitted!.signatures['skinsync_admin'],
          'Yasser Almanaseer',
        );
      },
    );

    test(
      'FormWidgetLibraryCatalog exposes pre-filled SkinSync Legal Email widget & FormContextHolder resolves legal@skinsyncai.com',
      () {
        final blueprint = FormWidgetLibraryCatalog.allWidgets.firstWhere(
          (w) => w.id == 'consent_skinsync_legal_email',
        );
        final field = blueprint.createField(
          uniqueId: 'f_legal_email',
          order: 0,
          existingFieldKeys: const <String>{},
        );

        expect(field.type, FormDynamicFieldType.email);
        expect(field.fieldKey, 'form.skinsync_signer_email');
        expect(field.profileMapping, 'form.skinsync_signer_email');
        expect(field.defaultValue, SkinSyncDefaultAdminSigner.legalEmail);
        expect(field.defaultValue, 'legal@skinsyncai.com');
        expect(field.isReadOnly, isTrue);

        const emptyContext = FormContextHolder();
        expect(
          emptyContext.resolveValue('form.skinsync_signer_email'),
          'legal@skinsyncai.com',
        );
        expect(
          emptyContext.resolveValue('form.skinsync_legal_email'),
          'legal@skinsyncai.com',
        );
        expect(
          SkinSyncDefaultAdminSigner.isFixedDetailKey(
            'form.skinsync_signer_email',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'SkinSyncFormRenderer auto-fills SkinSync Legal Email with legal@skinsyncai.com even without profileMapping and PDF renders cleanly',
      (WidgetTester tester) async {
        final formWithLegalEmail = FormDefinitionModel(
          id: 204,
          name: 'Reciprocal BAA Legal Email Check',
          signingPolicy: const FormSigningPolicy(
            requiredSigners: <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            signingOrder: FormSigningOrder.sequential,
          ),
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_legal',
              title: 'SkinSync Details',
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
                  id: 'skinsync_email',
                  fieldKey: 'form.skinsync_signer_email',
                  label: 'SkinSync Legal Email',
                  type: FormDynamicFieldType.email,
                  isRequired: false,
                  isReadOnly: true,
                  defaultValue: 'legal@skinsyncai.com',
                  // Explicitly null to verify backward compatibility for
                  // already-published templates like SS-013.
                  profileMapping: null,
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

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: rendererKey,
                formDefinition: formWithLegalEmail,
                formContext: const FormContextHolder(),
                audienceRole: FormAudienceRole.clinicAdmin,
                initialValues: const <String, dynamic>{
                  'form.clinic_signature': 'Dr. Shaista Lodhi',
                },
                onSubmissionResult: (res) => submitted = res,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          rendererKey.currentState!.currentValues['form.skinsync_signer_email'],
          'legal@skinsyncai.com',
        );
        expect(find.text('legal@skinsyncai.com'), findsOneWidget);

        expect(rendererKey.currentState!.validateAndSubmit(), isTrue);
        expect(submitted, isNotNull);
        expect(
          submitted!.submission.responses['form.skinsync_signer_email'],
          'legal@skinsyncai.com',
        );

        // Even if an older submission omitted form.skinsync_signer_email from
        // responses, MedSpaPdfGenerator falls back to defaultValue/context.
        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: formWithLegalEmail,
          submission: const FormSubmissionModel(
            submissionId: 'sub_legacy_legal_email',
            templateId: 204,
            templateVersion: 'v1.0',
            status: FormSubmissionStatus.signed,
            requiredSigners: <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            completedSigners: <FormSignerRole>[
              FormSignerRole.clinicWitness,
              FormSignerRole.skinsyncAdmin,
            ],
            responses: <String, dynamic>{},
            signatures: <String, String>{
              'clinic_witness': 'Dr. Shaista Lodhi',
            },
          ),
          formContext: const FormContextHolder(),
        );

        expect(pdfBytes, isNotEmpty);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );

    testWidgets(
      'Dual pre-stamped executive signatures preserve Victoria Almanaseer (CEO) alongside canonical Yasser Almanaseer',
      (tester) async {
        final dualExecForm = FormDefinitionModel(
          id: 205,
          name: 'Minimum Necessary PHI Access Matrix',
          version: 'v1.0',
          sections: <FormSectionModel>[
            FormSectionModel(
              id: 'sec_exec_approval',
              title: 'Executive & Privacy Officer Approval',
              fields: <FormDynamicFieldModel>[
                const FormDynamicFieldModel(
                  id: 'f_ceo_sig',
                  fieldKey: 'form.skinsync_ceo_signature',
                  label: 'Victoria Almanaseer, Chief Executive Officer',
                  placeholder: 'Chief Executive Officer',
                  defaultValue: 'Victoria Almanaseer',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  isReadOnly: true,
                  signerRole: FormSignerRole.skinsyncAdmin,
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
                const FormDynamicFieldModel(
                  id: 'f_admin_sig',
                  fieldKey: 'form.skinsync_admin_signature',
                  label: 'Yasser Almanaseer, CFO and Privacy Officer',
                  defaultValue: 'Yasser Almanaseer',
                  type: FormDynamicFieldType.signature,
                  isRequired: true,
                  isReadOnly: true,
                  signerRole: FormSignerRole.skinsyncAdmin,
                  rolePermissions: FieldRolePermissions.skinsyncAdminSignature,
                ),
              ],
            ),
          ],
        );

        final rendererKey = GlobalKey<SkinSyncFormRendererState>();
        FormSubmissionResult? submitted;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SkinSyncFormRenderer(
                key: rendererKey,
                formDefinition: dualExecForm,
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
        expect(find.text('Victoria Almanaseer'), findsOneWidget);
        expect(find.text('Chief Executive Officer'), findsOneWidget);
        expect(find.text('Yasser Almanaseer'), findsOneWidget);
        expect(find.text('HIPAA Compliance Officer'), findsOneWidget);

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
          submitted!.signatures['skinsync_admin'],
          'Yasser Almanaseer',
        );
        expect(
          submitted!
              .submission
              .signerRecords['form.skinsync_ceo_signature']
              ?.signerCredentials,
          'Chief Executive Officer',
        );
        expect(
          submitted!
              .submission
              .signerRecords['skinsync_admin']
              ?.signerCredentials,
          'HIPAA Compliance Officer',
        );

        final pdfBytes = await MedSpaPdfGenerator.generateFormPdf(
          formDefinition: dualExecForm,
          submission: submitted!.submission,
          formContext: const FormContextHolder(),
        );
        expect(pdfBytes, isNotEmpty);
        expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      },
    );
  });
}
