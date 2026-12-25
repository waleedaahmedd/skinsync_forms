import '../models/form_schema.dart';

/// Platform-owned canonical SkinSync New Patient Intake template (`SS-NPI-V12`).
///
/// Embedded directly inside `skinsync_forms` so `skinsync_ai`,
/// `skinsync_clinic`, and `skinsync_clinic_portal` share the exact same
/// schema, section IDs, table columns, and PDF layout without requiring manual
/// template setup in the Admin Form Builder.
abstract final class SkinSyncNewPatientIntakeTemplate {
  static const String globalSku = 'SS-NPI-V12';
  static const String version = 'v1.2';

  static FormDefinitionModel? _cachedV12;

  /// Returns the canonical `SS-NPI-V12` [FormDefinitionModel].
  static FormDefinitionModel v12() {
    return _cachedV12 ??= FormDefinitionModel.fromJson(_rawV12Schema);
  }

  /// Returns a fresh copy of the canonical `SS-NPI-V12` JSON map.
  static Map<String, dynamic> rawSchemaJson() =>
      Map<String, dynamic>.from(_rawV12Schema);

  static final Map<String, dynamic> _rawV12Schema = <String, dynamic>{
    'name': 'New Patient Intake',
    'description':
        'Profile-level SkinSync New Patient Intake (v1.2) capturing contact details, emergency contact, My Profile identity and insurance status, medical conditions, surgeries and previous treatments, prior reactions, medications and supplements, allergies and sensitivities, and patient accuracy attestation.',
    'main_type': 'intake',
    'category': 'patient_intake',
    'category_key': 'skinsync_to_patient',
    'custom_category': 'Patient Intake',
    'status': 'published',
    'global_sku': globalSku,
    'version': version,
    'submit_label': 'Confirm & Save Intake',
    'supported_contexts': <String>['patient', 'patient_onboarding'],
    'tags': <String>[
      globalSku,
      'new_patient_intake',
      'skinsync_to_patient',
      'patient_profile',
      'patient_onboarding',
      'medical_history',
    ],
    'delivery_policy': <String, dynamic>{
      'trigger_point': 'patient_signup_onboarding',
      'target_app': 'patient_app',
      'triggers': <Map<String, dynamic>>[
        <String, dynamic>{
          'target_app': 'patient_app',
          'trigger_key': 'patient_signup_onboarding',
        },
      ],
      'scope': 'patient_global',
      'frequency': 'once_per_version',
      'resign_on_version_bump': true,
      'is_blocking': false,
    },
    'signing_policy': <String, dynamic>{
      'required_signers': <String>['patient'],
      'signing_order': 'any_order',
      'lock_on_all_required_signed': true,
      'lock_signer_fields_after_sign': true,
    },
    'sections': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'sec_contact_info',
        'title': 'Contact Information',
        'description':
            'Patient legal name, date of birth, contact details, address, preferred language, and appointment reminders.',
        'order': 1,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_intake_intro',
            'field_key': 'intake_intro_instruction',
            'type': 'instructional_text',
            'label': 'Profile Instructions',
            'help_text':
                'Complete this profile once and update it when your information changes. Confirm the clinic before sharing.',
            'is_required': false,
            'is_read_only': true,
            'order': 1,
            'column_span': 1,
            'role_permissions': _readOnlyPermissions,
          },
          <String, dynamic>{
            'id': 'field_clinic_name_shared',
            'field_key': 'clinic.name',
            'type': 'patient_profile',
            'label': 'Clinic',
            'help_text':
                'Filled automatically when you share this profile with a clinic.',
            'placeholder': 'Unshared patient profile',
            'is_required': false,
            'is_read_only': true,
            'order': 2,
            'column_span': 1,
            'profile_mapping': 'clinic.name',
            'data_binding': <String, dynamic>{
              'namespace': 'clinic',
              'entity_key': 'clinic.name',
              'binding_mode': 'read_only',
            },
            'role_permissions': _readOnlyPermissions,
          },
          _patientBoundField(
            id: 'field_legal_first_name',
            entityKey: 'patient.first_name',
            type: 'short_text',
            label: 'Legal first name',
            placeholder: 'First name',
            required: true,
            order: 3,
          ),
          _patientBoundField(
            id: 'field_middle_name',
            entityKey: 'patient.middle_name',
            type: 'short_text',
            label: 'Middle name',
            placeholder: 'Optional',
            required: false,
            order: 4,
          ),
          _patientBoundField(
            id: 'field_legal_last_name',
            entityKey: 'patient.last_name',
            type: 'short_text',
            label: 'Legal last name',
            placeholder: 'Last name',
            required: true,
            order: 5,
          ),
          _patientBoundField(
            id: 'field_preferred_name',
            entityKey: 'patient.preferred_name',
            type: 'short_text',
            label: 'Preferred name',
            placeholder: 'Optional',
            required: false,
            order: 6,
          ),
          _patientBoundField(
            id: 'field_dob',
            entityKey: 'patient.date_of_birth',
            type: 'date',
            label: 'Date of birth (MM/DD/YYYY)',
            placeholder: 'MM/DD/YYYY',
            required: true,
            order: 7,
          ),
          _patientBoundField(
            id: 'field_phone',
            entityKey: 'patient.phone_number',
            type: 'phone',
            label: 'Phone number',
            placeholder: '(555) 234-5678',
            required: true,
            order: 8,
          ),
          _patientBoundField(
            id: 'field_email',
            entityKey: 'patient.email',
            type: 'email',
            label: 'Email address',
            placeholder: 'name@example.com',
            required: true,
            order: 9,
          ),
          _patientBoundField(
            id: 'field_street_address',
            entityKey: 'patient.street_address',
            type: 'short_text',
            label: 'Street address and unit',
            placeholder: 'Street address, Apt / Unit',
            required: true,
            order: 10,
          ),
          _patientBoundField(
            id: 'field_city',
            entityKey: 'patient.city',
            type: 'short_text',
            label: 'City',
            placeholder: 'City',
            required: true,
            order: 11,
          ),
          _patientBoundField(
            id: 'field_state',
            entityKey: 'patient.state',
            type: 'short_text',
            label: 'State',
            placeholder: 'State',
            required: true,
            order: 12,
          ),
          _patientBoundField(
            id: 'field_zip',
            entityKey: 'patient.zip',
            type: 'short_text',
            label: 'ZIP code',
            placeholder: 'ZIP / Postal code',
            required: true,
            order: 13,
          ),
          _patientBoundField(
            id: 'field_preferred_language',
            entityKey: 'patient.preferred_language',
            type: 'short_text',
            label: 'Preferred language',
            placeholder: 'e.g. English',
            required: false,
            order: 14,
          ),
          <String, dynamic>{
            'id': 'field_appointment_reminders',
            'field_key': 'patient.appointment_reminders',
            'type': 'multi_checkbox',
            'label': 'Appointment reminders',
            'help_text':
                'Select all that apply. Marketing preferences are handled separately.',
            'is_required': false,
            'is_read_only': false,
            'options': <String>['Text', 'Email', 'Call', 'None'],
            'order': 15,
            'column_span': 1,
            'profile_mapping': 'patient.appointment_reminders',
            'data_binding': <String, dynamic>{
              'namespace': 'patient',
              'entity_key': 'patient.appointment_reminders',
              'binding_mode': 'prefill_editable',
            },
            'role_permissions': _patientEditAllViewOptional,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_emergency_contact',
        'title': 'Emergency Contact',
        'description': 'Person to contact in case of an emergency.',
        'order': 2,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          _patientBoundField(
            id: 'field_emergency_name',
            entityKey: 'patient.emergency_contact_name',
            type: 'short_text',
            label: 'Full name',
            placeholder: 'Emergency contact full name',
            required: true,
            order: 1,
          ),
          _patientBoundField(
            id: 'field_emergency_relationship',
            entityKey: 'patient.emergency_contact_relationship',
            type: 'short_text',
            label: 'Relationship to you',
            placeholder: 'e.g. Spouse, Parent, Sibling',
            required: true,
            order: 2,
          ),
          _patientBoundField(
            id: 'field_emergency_phone',
            entityKey: 'patient.emergency_contact_phone',
            type: 'phone',
            label: 'Phone number',
            placeholder: '(555) 987-6543',
            required: true,
            order: 3,
            columnSpan: 1,
          ),
        ],
      },
      <String, dynamic>{
        'id': 'sec_identity_payment',
        'title': 'Identity and Payment (From My Profile)',
        'description':
            'Read-only photo ID and insurance details synchronized from My Profile.',
        'order': 3,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          _readOnlyProfileField(
            id: 'field_photo_id_status',
            entityKey: 'patient.photo_id_status',
            label: 'Photo ID status',
            defaultValue: 'Missing',
            order: 1,
          ),
          _readOnlyProfileField(
            id: 'field_insurance_card_status',
            entityKey: 'patient.insurance_card_status',
            label: 'Insurance card status',
            defaultValue: 'Not applicable',
            order: 2,
          ),
          <String, dynamic>{
            'id': 'field_identity_guidance',
            'field_key': 'identity_profile_guidance',
            'type': 'instructional_text',
            'label': 'Document Upload Guidance',
            'help_text':
                'In My Profile, add a driver license or other photo ID. If using insurance, add both sides of your card. You can also bring documents to the clinic. Self-pay patients can skip the insurance fields.',
            'is_required': false,
            'is_read_only': true,
            'order': 3,
            'column_span': 1,
            'role_permissions': _readOnlyPermissions,
          },
          <String, dynamic>{
            'id': 'field_payment_preference',
            'field_key': 'patient.payment_preference',
            'type': 'radio_button',
            'label': 'Payment',
            'is_required': true,
            'is_read_only': false,
            'options': <String>['Insurance', 'Self-pay', 'No insurance'],
            'order': 4,
            'column_span': 1,
            'profile_mapping': 'patient.payment_preference',
            'data_binding': <String, dynamic>{
              'namespace': 'patient',
              'entity_key': 'patient.payment_preference',
              'binding_mode': 'prefill_editable',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
          _insuranceConditionalField(
            id: 'field_insurance_insurer',
            entityKey: 'patient.insurance_insurer',
            label: 'Insurer',
            order: 5,
          ),
          _insuranceConditionalField(
            id: 'field_insurance_member_id',
            entityKey: 'patient.insurance_member_id',
            label: 'Member ID',
            order: 6,
          ),
          _insuranceConditionalField(
            id: 'field_insurance_group_number',
            entityKey: 'patient.insurance_group_number',
            label: 'Group number (if applicable)',
            order: 7,
          ),
          _insuranceConditionalField(
            id: 'field_insurance_policyholder_name',
            entityKey: 'patient.insurance_policyholder_name',
            label: 'Policyholder name',
            order: 8,
          ),
          _insuranceConditionalField(
            id: 'field_insurance_policyholder_dob',
            entityKey: 'patient.insurance_policyholder_dob',
            label: 'Policyholder date of birth',
            order: 9,
          ),
          _insuranceConditionalField(
            id: 'field_insurance_policyholder_relationship',
            entityKey: 'patient.insurance_policyholder_relationship',
            label: 'Relationship to patient',
            order: 10,
          ),
          <String, dynamic>{
            'id': 'field_identity_privacy_notice',
            'field_key': 'identity_privacy_notice',
            'type': 'alert_block',
            'label': 'Identity & Privacy Notice',
            'help_text':
                'Review the details above. Correct any errors in My Profile before signing or ask the clinic for help. Your ID and insurance card images stay in your profile. They are not attached to this form.',
            'is_required': false,
            'is_read_only': true,
            'order': 11,
            'column_span': 1,
            'role_permissions': _readOnlyPermissions,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_medical_conditions',
        'title': 'Medical Conditions',
        'description': 'Current and past medical conditions.',
        'order': 4,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_medical_conditions_status',
            'field_key': 'medical_conditions_status',
            'type': 'radio_button',
            'label': 'Medical conditions',
            'help_text':
                'Include current and past conditions, including skin, bleeding, immune and healing problems.',
            'is_required': true,
            'is_read_only': false,
            'options': <String>['Listed below', 'None known', 'Not sure'],
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_medical_conditions_table',
            'field_key': 'clinical.conditions_entries',
            'type': 'dynamic_data_table',
            'label': 'Medical conditions list',
            'help_text':
                'Add one row per condition with status and approximate start date.',
            'is_required': true,
            'is_read_only': false,
            'order': 2,
            'column_span': 1,
            'table_config': <String, dynamic>{
              'allow_user_editing': true,
              'add_row_label': 'Add Medical Condition',
              'min_rows': 1,
              'show_header_row': true,
              'empty_message': 'No medical conditions listed.',
              'columns': <Map<String, dynamic>>[
                <String, dynamic>{
                  'key': 'condition',
                  'header': 'Condition',
                  'flex': 2,
                  'placeholder': 'e.g. Rosacea, Eczema, Diabetes',
                },
                <String, dynamic>{
                  'key': 'status',
                  'header': 'Current or past',
                  'flex': 1,
                  'placeholder': 'Current or Past',
                },
                <String, dynamic>{
                  'key': 'details',
                  'header': 'Details and approximate start date',
                  'flex': 3,
                  'placeholder': 'Details and approximate start date',
                },
              ],
              'rows': <Map<String, dynamic>>[],
            },
            'visibility': <String, dynamic>{
              'field_id': 'medical_conditions_status',
              'operator': 'equals',
              'value': 'Listed below',
              'combinator': 'and',
              'action': 'require',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_surgeries_treatments',
        'title': 'Surgeries and Previous Treatments',
        'description':
            'Prior cosmetic procedures, injections, lasers, and surgeries.',
        'order': 5,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_surgeries_treatments_status',
            'field_key': 'surgeries_treatments_status',
            'type': 'radio_button',
            'label': 'Surgeries and previous treatments',
            'help_text':
                'Include cosmetic procedures, injections, lasers and surgery. Approximate dates are fine.',
            'is_required': true,
            'is_read_only': false,
            'options': <String>['Listed below', 'None', 'Not sure'],
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_surgeries_treatments_table',
            'field_key': 'clinical.surgeries_treatments_entries',
            'type': 'dynamic_data_table',
            'label': 'Procedures and surgeries list',
            'help_text':
                'List each prior procedure, approximate timing, and any notes or complications.',
            'is_required': true,
            'is_read_only': false,
            'order': 2,
            'column_span': 1,
            'table_config': <String, dynamic>{
              'allow_user_editing': true,
              'add_row_label': 'Add Procedure',
              'min_rows': 1,
              'show_header_row': true,
              'empty_message': 'No prior procedures or surgeries listed.',
              'columns': <Map<String, dynamic>>[
                <String, dynamic>{
                  'key': 'procedure_and_area',
                  'header': 'Procedure and area',
                  'flex': 2,
                  'placeholder': 'e.g. Botox - Frown lines, Laser resurfacing',
                },
                <String, dynamic>{
                  'key': 'when',
                  'header': 'When',
                  'flex': 1,
                  'placeholder': 'e.g. 2025 or Oct 2025',
                },
                <String, dynamic>{
                  'key': 'notes',
                  'header': 'Product, complications or notes',
                  'flex': 3,
                  'placeholder': 'Product used, outcome, or complications',
                },
              ],
              'rows': <Map<String, dynamic>>[],
            },
            'visibility': <String, dynamic>{
              'field_id': 'surgeries_treatments_status',
              'operator': 'equals',
              'value': 'Listed below',
              'combinator': 'and',
              'action': 'require',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_reactions_other_history',
        'title': 'Previous Reactions and Other History',
        'description':
            'Prior adverse reactions to treatments or anesthesia and relevant family or other health history.',
        'order': 6,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_prior_treatment_reaction',
            'field_key': 'prior_treatment_reaction',
            'type': 'radio_button',
            'label':
                'Any reaction or complication after treatment or anesthesia?',
            'is_required': true,
            'is_read_only': false,
            'options': <String>['Yes', 'No', 'Not sure'],
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_prior_treatment_reaction_details',
            'field_key': 'prior_treatment_reaction_details',
            'type': 'long_text',
            'label':
                'Treatment or product, reaction, date and whether it resolved',
            'placeholder':
                'Describe the treatment or product, what happened, when it occurred, and whether it resolved.',
            'is_required': true,
            'is_read_only': false,
            'order': 2,
            'column_span': 1,
            'visibility': <String, dynamic>{
              'field_id': 'prior_treatment_reaction',
              'operator': 'equals',
              'value': 'Yes',
              'combinator': 'or',
              'action': 'require',
              'additional_clauses': <Map<String, dynamic>>[
                <String, dynamic>{
                  'source_key': 'prior_treatment_reaction',
                  'operator': 'equals',
                  'value': 'Not sure',
                },
              ],
            },
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_family_other_history',
            'field_key': 'family_and_other_health_history',
            'type': 'long_text',
            'label':
                'Relevant family history or other health information (optional)',
            'placeholder': 'Optional notes for your provider',
            'is_required': false,
            'is_read_only': false,
            'order': 3,
            'column_span': 1,
            'role_permissions': _patientEditAllViewOptional,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_medications',
        'title': 'Medicines, Vitamins and Supplements',
        'description':
            'Prescriptions, over-the-counter medicines, vitamins, and supplements.',
        'order': 7,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_medications_status',
            'field_key': 'medications_status',
            'type': 'radio_button',
            'label': 'Medicines, vitamins and supplements',
            'help_text':
                'Include prescriptions, over-the-counter products and supplements. Give doses and timing if known.',
            'is_required': true,
            'is_read_only': false,
            'options': <String>['Listed below', 'I take none', 'Not sure'],
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_medications_table',
            'field_key': 'clinical.medications_entries',
            'type': 'dynamic_data_table',
            'label': 'Medications and supplements list',
            'help_text':
                'Add each prescription, over-the-counter product, vitamin, or supplement.',
            'is_required': true,
            'is_read_only': false,
            'order': 2,
            'column_span': 1,
            'table_config': <String, dynamic>{
              'allow_user_editing': true,
              'add_row_label': 'Add Medication or Supplement',
              'min_rows': 1,
              'show_header_row': true,
              'empty_message': 'No medications or supplements listed.',
              'columns': <Map<String, dynamic>>[
                <String, dynamic>{
                  'key': 'name',
                  'header': 'Name',
                  'flex': 2,
                  'placeholder': 'Medication or supplement name',
                },
                <String, dynamic>{
                  'key': 'type',
                  'header': 'Type',
                  'flex': 1,
                  'placeholder': 'Rx / OTC / Supplement',
                },
                <String, dynamic>{
                  'key': 'dose_unit',
                  'header': 'Dose and unit',
                  'flex': 1,
                  'placeholder': 'e.g. 200 mg',
                },
                <String, dynamic>{
                  'key': 'frequency',
                  'header': 'How often',
                  'flex': 1,
                  'placeholder': 'e.g. Once daily',
                },
                <String, dynamic>{
                  'key': 'status',
                  'header': 'Status',
                  'flex': 1,
                  'placeholder': 'Active / Recent',
                },
              ],
              'rows': <Map<String, dynamic>>[],
            },
            'visibility': <String, dynamic>{
              'field_id': 'medications_status',
              'operator': 'equals',
              'value': 'Listed below',
              'combinator': 'and',
              'action': 'require',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_allergies',
        'title': 'Allergies and Sensitivities',
        'description':
            'Medicines, numbing agents, latex, adhesives, foods, and skin products.',
        'order': 8,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_allergies_status',
            'field_key': 'allergies_status',
            'type': 'radio_button',
            'label': 'Allergies and sensitivities',
            'help_text':
                'Include medicines, numbing agents, latex, adhesives, foods and skin products. Describe what happened.',
            'is_required': true,
            'is_read_only': false,
            'options': <String>[
              'Listed below',
              'No known allergies',
              'Not sure',
            ],
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_allergies_table',
            'field_key': 'clinical.allergies_entries',
            'type': 'dynamic_data_table',
            'label': 'Allergies and sensitivities list',
            'help_text':
                'Add each substance or product, reaction details, and severity if known.',
            'is_required': true,
            'is_read_only': false,
            'order': 2,
            'column_span': 1,
            'table_config': <String, dynamic>{
              'allow_user_editing': true,
              'add_row_label': 'Add Allergy or Sensitivity',
              'min_rows': 1,
              'show_header_row': true,
              'empty_message': 'No allergies or sensitivities listed.',
              'columns': <Map<String, dynamic>>[
                <String, dynamic>{
                  'key': 'substance',
                  'header': 'Substance or product',
                  'flex': 2,
                  'placeholder': 'e.g. Lidocaine, Latex, Penicillin',
                },
                <String, dynamic>{
                  'key': 'reaction_details',
                  'header': 'Reaction and other details',
                  'flex': 3,
                  'placeholder': 'Describe what happened',
                },
                <String, dynamic>{
                  'key': 'severity',
                  'header': 'Severity if known',
                  'flex': 1,
                  'placeholder': 'Mild / Moderate / Severe',
                },
              ],
              'rows': <Map<String, dynamic>>[],
            },
            'visibility': <String, dynamic>{
              'field_id': 'allergies_status',
              'operator': 'equals',
              'value': 'Listed below',
              'combinator': 'and',
              'action': 'require',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
        ],
      },
      <String, dynamic>{
        'id': 'sec_additional_and_signoff',
        'title': 'Additional Entries & Patient Sign-Off',
        'description':
            'Extra intake entries, patient accuracy confirmation, signature, and date completed.',
        'order': 9,
        'role_permissions': _patientEditAllViewRequired,
        'fields': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'field_additional_entries',
            'field_key': 'additional_intake_entries',
            'type': 'long_text',
            'label': 'Additional entries',
            'help_text':
                'Use this space for any extra conditions, surgeries, medications, or allergies.',
            'placeholder': 'Optional extra notes or overflow entries',
            'is_required': false,
            'is_read_only': false,
            'order': 1,
            'column_span': 1,
            'role_permissions': _patientEditAllViewOptional,
          },
          <String, dynamic>{
            'id': 'field_patient_accuracy_attestation',
            'field_key': 'patient_accuracy_attestation',
            'type': 'attestation_checkboxes',
            'label': 'Patient confirmation',
            'is_required': true,
            'is_read_only': false,
            'options': <String>[
              'I confirm that this information is accurate to the best of my knowledge. I will report any changes.',
            ],
            'order': 2,
            'column_span': 1,
            'attestation_config': <String, dynamic>{
              'never_precheck': true,
              'require_all': true,
              'capture_timestamp_evidence': true,
              'evidence_tag': 'patient_intake_accuracy',
            },
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_patient_signature',
            'field_key': 'patient_signature',
            'type': 'signature',
            'label': 'Patient signature or typed full name',
            'is_required': true,
            'is_read_only': false,
            'order': 3,
            'column_span': 2,
            'signer_role': 'patient',
            'role_permissions': _patientEditAllViewRequired,
          },
          <String, dynamic>{
            'id': 'field_date_completed',
            'field_key': 'document.signed_date',
            'type': 'patient_profile',
            'label': 'Date completed',
            'is_required': false,
            'is_read_only': true,
            'order': 4,
            'column_span': 2,
            'profile_mapping': 'document.signed_date',
            'data_binding': <String, dynamic>{
              'namespace': 'form',
              'entity_key': 'document.signed_date',
              'binding_mode': 'read_only',
            },
            'role_permissions': _readOnlyPermissions,
          },
        ],
      },
    ],
  };

  static const List<String> _allRoles = <String>[
    'patient',
    'provider',
    'clinic_staff',
    'clinic_admin',
    'super_admin',
  ];

  static const Map<String, dynamic> _patientEditAllViewRequired =
      <String, dynamic>{
        'visible_to': _allRoles,
        'editable_by': <String>['patient'],
        'required_for': <String>['patient'],
      };

  static const Map<String, dynamic> _patientEditAllViewOptional =
      <String, dynamic>{
        'visible_to': _allRoles,
        'editable_by': <String>['patient'],
        'required_for': <String>[],
      };

  static const Map<String, dynamic> _readOnlyPermissions = <String, dynamic>{
    'visible_to': _allRoles,
    'editable_by': <String>['super_admin'],
    'required_for': <String>[],
  };

  static Map<String, dynamic> _patientBoundField({
    required String id,
    required String entityKey,
    required String type,
    required String label,
    required String placeholder,
    required bool required,
    required int order,
    int columnSpan = 2,
  }) {
    return <String, dynamic>{
      'id': id,
      'field_key': entityKey,
      'type': type,
      'label': label,
      'placeholder': placeholder,
      'is_required': required,
      'is_read_only': false,
      'order': order,
      'column_span': columnSpan,
      'profile_mapping': entityKey,
      'data_binding': <String, dynamic>{
        'namespace': 'patient',
        'entity_key': entityKey,
        'binding_mode': 'prefill_editable',
      },
      'role_permissions': required
          ? _patientEditAllViewRequired
          : _patientEditAllViewOptional,
    };
  }

  static Map<String, dynamic> _readOnlyProfileField({
    required String id,
    required String entityKey,
    required String label,
    String? defaultValue,
    required int order,
  }) {
    return <String, dynamic>{
      'id': id,
      'field_key': entityKey,
      'type': 'patient_profile',
      'label': label,
      'is_required': false,
      'is_read_only': true,
      if (defaultValue != null) 'default_value': defaultValue,
      'order': order,
      'column_span': 2,
      'profile_mapping': entityKey,
      'data_binding': <String, dynamic>{
        'namespace': 'patient',
        'entity_key': entityKey,
        'binding_mode': 'read_only',
      },
      'role_permissions': _readOnlyPermissions,
    };
  }

  static Map<String, dynamic> _insuranceConditionalField({
    required String id,
    required String entityKey,
    required String label,
    required int order,
  }) {
    return <String, dynamic>{
      'id': id,
      'field_key': entityKey,
      'type': 'patient_profile',
      'label': label,
      'is_required': false,
      'is_read_only': true,
      'order': order,
      'column_span': 2,
      'profile_mapping': entityKey,
      'data_binding': <String, dynamic>{
        'namespace': 'patient',
        'entity_key': entityKey,
        'binding_mode': 'read_only',
      },
      'visibility': <String, dynamic>{
        'field_id': 'patient.payment_preference',
        'operator': 'equals',
        'value': 'Insurance',
        'combinator': 'and',
        'action': 'show',
      },
      'role_permissions': _readOnlyPermissions,
    };
  }
}
