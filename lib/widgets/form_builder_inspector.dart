import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../catalog/form_widget_catalog.dart';
import '../models/form_context.dart';
import '../models/form_delivery_policy.dart';
import '../models/form_schema.dart';
import 'form_delivery_policy_widgets.dart';
import 'form_ui_tokens.dart';

/// Right-hand Properties Inspector for [SkinSyncFormBuilder].
///
/// Renders Field properties (General, Options/Type Config, Curated Data Binding,
/// `{{key}}` Token Insertion, Conditional Logic, Role Permissions) when a field
/// is selected, or Form & Section properties otherwise.
class SkinSyncFormInspector extends StatelessWidget {
  const SkinSyncFormInspector({
    required this.form,
    required this.selectedSection,
    required this.selectedField,
    required this.allFields,
    required this.allowGlobalSku,
    required this.onUpdateForm,
    required this.onUpdateSection,
    required this.onUpdateField,
    this.onBackToFormSettings,
    this.onOpenConfiguration,
    this.customTriggers = const <FormTriggerDefinition>[],
    this.onCreateCustomTrigger,
    super.key,
  });

  final FormDefinitionModel form;
  final FormSectionModel? selectedSection;
  final FormDynamicFieldModel? selectedField;
  final List<FormDynamicFieldModel> allFields;
  final bool allowGlobalSku;
  final ValueChanged<FormDefinitionModel> onUpdateForm;
  final ValueChanged<FormSectionModel> onUpdateSection;
  final ValueChanged<FormDynamicFieldModel> onUpdateField;
  final VoidCallback? onBackToFormSettings;

  /// When provided, Form Configuration is managed via the host's unified
  /// Form Configuration dialog so the right inspector stays clean and focused
  /// on Section & Field properties.
  final VoidCallback? onOpenConfiguration;
  final List<FormTriggerDefinition> customTriggers;
  final Future<FormTriggerDefinition?> Function(FormTriggerDefinition draft)?
      onCreateCustomTrigger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CustomColors.white,
      child: Container(
        width: 340,
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: CustomColors.divider)),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: CustomColors.divider)),
            ),
            child: Row(
              children: <Widget>[
                if (selectedField != null && onBackToFormSettings != null) ...<Widget>[
                  Tooltip(
                    message: 'Back to Form Settings',
                    child: InkWell(
                      onTap: onBackToFormSettings,
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 17,
                          color: CustomColors.purple,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(
                  selectedField != null
                      ? Icons.tune_rounded
                      : Icons.settings_outlined,
                  size: 18,
                  color: CustomColors.purple,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedField != null
                        ? 'Field Properties'
                        : (onOpenConfiguration != null
                              ? 'Section & Form Summary'
                              : 'Form & Section Settings'),
                    style: SkinSyncFormUi.textStyle(
                      size: 15,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                if (selectedField != null)
                  SkinSyncFormUi.badge(label: selectedField!.type.label),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey<String>(
                selectedField?.id ?? selectedSection?.id ?? 'form_settings',
              ),
              padding: const EdgeInsets.all(14),
              children: selectedField != null
                  ? _buildFieldInspector(selectedField!)
                  : _buildFormAndSectionInspector(),
            ),
          ),
        ],
      ),
      ),
    );
  }

  // ===========================================================================
  // FORM & SECTION INSPECTOR
  // ===========================================================================

  List<Widget> _buildFormAndSectionInspector() {
    if (onOpenConfiguration != null) {
      return _buildCleanSummaryAndSectionInspector();
    }
    return <Widget>[
      _sectionHeading('Form Listing Metadata', Icons.description_outlined),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Form Name',
        child: TextFormField(
          key: ValueKey<String>('form_name_${form.id}'),
          initialValue: form.name,
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'e.g. Neurotoxin Informed Consent',
          ),
          onChanged: (v) => onUpdateForm(form.copyWith(name: v)),
        ),
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Listing Description (List View Only)',
        child: TextFormField(
          key: ValueKey<String>('form_desc_${form.id}'),
          initialValue: form.description ?? '',
          maxLines: 3,
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'Shown in listing tables & search only...',
          ),
          onChanged: (v) => onUpdateForm(form.copyWith(description: v)),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: <Widget>[
          Expanded(
            child: _labeledField(
              label: 'Version Number',
              child: TextFormField(
                key: ValueKey<String>('form_ver_${form.id}'),
                initialValue: form.version,
                style: SkinSyncFormUi.textStyle(size: 12.5),
                decoration: SkinSyncFormUi.inputDecoration(hintText: 'v1.0'),
                onChanged: (v) => onUpdateForm(form.copyWith(version: v)),
              ),
            ),
          ),
          if (allowGlobalSku) ...<Widget>[
            const SizedBox(width: 8),
            Expanded(
              child: _labeledField(
                label: 'Form Identifier',
                child: TextFormField(
                  initialValue: form.globalSku ?? '',
                  style: SkinSyncFormUi.textStyle(size: 12.5),
                  decoration: SkinSyncFormUi.inputDecoration(
                    hintText: 'SS-018',
                  ),
                  onChanged: (v) => onUpdateForm(form.copyWith(globalSku: v)),
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Primary Submit Button Label',
        child: TextFormField(
          key: ValueKey<String>('form_submit_label_${form.id}'),
          initialValue: form.submitLabel ?? '',
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'e.g. Sign and continue (optional)',
          ),
          onChanged: (v) => onUpdateForm(form.copyWith(submitLabel: v)),
        ),
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Version Change Notes (Audit Log)',
        child: TextFormField(
          key: ValueKey<String>('form_change_notes_${form.id}_${form.version}'),
          initialValue: form.changeNotes ?? '',
          maxLines: 2,
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'e.g. Updated BIPA retention clause for v2.0 (optional)',
          ),
          onChanged: (v) => onUpdateForm(form.copyWith(changeNotes: v)),
        ),
      ),
      const Divider(height: 28, color: CustomColors.divider),
      _buildDeliveryPolicySection(),
      const Divider(height: 28, color: CustomColors.divider),
      _buildSigningWorkflowSection(),
      if (selectedSection != null) ...<Widget>[
        const Divider(height: 28, color: CustomColors.divider),
        ..._buildActiveSectionSettings(),
      ],
    ];
  }

  List<Widget> _buildCleanSummaryAndSectionInspector() {
    final policy = form.effectiveDeliveryPolicy;
    final signing = form.effectiveSigningPolicy;
    final detectedSigners = signing.requiredSigners;

    return <Widget>[
      if (selectedSection != null) ...<Widget>[
        ..._buildActiveSectionSettings(),
        const Divider(height: 28, color: CustomColors.divider),
      ],
      _sectionHeading('Form Configuration', Icons.tune_rounded),
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CustomColors.offWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CustomColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              form.name.trim().isEmpty ? 'Untitled Form' : form.name.trim(),
              style: SkinSyncFormUi.textStyle(
                size: 13.5,
                weight: FontWeight.w700,
                color: CustomColors.navy,
              ),
            ),
            if (form.description?.trim().isNotEmpty ?? false) ...<Widget>[
              const SizedBox(height: 3),
              Text(
                form.description!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SkinSyncFormUi.textStyle(
                  size: 11.5,
                  color: CustomColors.grey,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                SkinSyncFormUi.badge(
                  label: form.version,
                  background: CustomColors.white,
                  foreground: CustomColors.navy,
                  borderColor: CustomColors.divider,
                ),
                if (allowGlobalSku &&
                    (form.globalSku?.trim().isNotEmpty ?? false))
                  SkinSyncFormUi.badge(
                    label: form.globalSku!.trim(),
                    background: CustomColors.lightPurple,
                    foreground: CustomColors.purple,
                  ),
                if (form.customCategory?.trim().isNotEmpty ?? false)
                  SkinSyncFormUi.badge(
                    label: form.customCategory!.trim(),
                    background: CustomColors.white,
                    foreground: CustomColors.darkGrey,
                    borderColor: CustomColors.divider,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Runtime Trigger & Policy',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                weight: FontWeight.w600,
                color: CustomColors.grey,
              ),
            ),
            const SizedBox(height: 5),
            SkinSyncFormDeliveryBadges(
              policy: policy,
              customTriggers: customTriggers,
              showTargetApp: true,
              showTriggerKey: true,
              showFrequency: true,
            ),
            const SizedBox(height: 12),
            Text(
              'Signing Rules',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                weight: FontWeight.w600,
                color: CustomColors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${signing.signingOrder.label} • ${detectedSigners.isEmpty ? 'No signature widgets yet' : detectedSigners.map((r) => r.label).join(', ')}',
              style: SkinSyncFormUi.textStyle(
                size: 11.5,
                color: CustomColors.navy,
              ),
            ),
            if (form.tags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: form.tags
                    .map(
                      (tag) => SkinSyncFormUi.badge(
                        label: '#$tag',
                        background: CustomColors.white,
                        foreground: CustomColors.grey,
                        borderColor: CustomColors.divider,
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenConfiguration,
                style: OutlinedButton.styleFrom(
                  foregroundColor: CustomColors.purple,
                  backgroundColor: CustomColors.white,
                  side: const BorderSide(color: CustomColors.purple),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 15),
                label: Text(
                  'Edit Form Configuration',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                    color: CustomColors.purple,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildActiveSectionSettings() {
    if (selectedSection == null) return const <Widget>[];
    return <Widget>[
      _sectionHeading('Active Section Settings', Icons.view_agenda_outlined),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Section Title',
        child: TextFormField(
          key: ValueKey<String>('sec_title_${selectedSection!.id}'),
          initialValue: selectedSection!.title,
          style: SkinSyncFormUi.textStyle(size: 13),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'Section title...',
          ),
          onChanged: (v) =>
              onUpdateSection(selectedSection!.copyWith(title: v)),
        ),
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Section Subtitle / Instructions',
        child: TextFormField(
          key: ValueKey<String>('sec_desc_${selectedSection!.id}'),
          initialValue: selectedSection!.description ?? '',
          maxLines: 3,
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'Optional instructions...',
          ),
          onChanged: (v) =>
              onUpdateSection(selectedSection!.copyWith(description: v)),
        ),
      ),
    ];
  }

  // ===========================================================================
  // FIELD INSPECTOR
  // ===========================================================================

  List<Widget> _buildFieldInspector(FormDynamicFieldModel field) {
    return <Widget>[
      _sectionHeading('General Settings', Icons.edit_note_rounded),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Field Label',
        trailing: _buildInsertTokenButton(
          onInsert: (token) => onUpdateField(
            field.copyWith(label: '${field.label} {{$token}}'.trim()),
          ),
        ),
        child: TextFormField(
          initialValue: field.label,
          style: SkinSyncFormUi.textStyle(size: 13),
          decoration: SkinSyncFormUi.inputDecoration(hintText: 'Field label'),
          onChanged: (v) => onUpdateField(field.copyWith(label: v)),
        ),
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: 'Stable Field Key',
        child: TextFormField(
          initialValue: field.effectiveFieldKey,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: SkinSyncFormUi.inputDecoration(hintText: 'field_key'),
          onChanged: (v) => onUpdateField(field.copyWith(fieldKey: v.trim())),
        ),
      ),
      const SizedBox(height: 10),
      _labeledField(
        label: field.type == FormDynamicFieldType.legalClause ||
                field.type == FormDynamicFieldType.instructionalText ||
                field.type == FormDynamicFieldType.alertBlock
            ? 'Body / Disclosure Content'
            : 'Help / Guidance Text',
        trailing: _buildInsertTokenButton(
          onInsert: (token) {
            final current = field.helpText ?? '';
            onUpdateField(
              field.copyWith(
                helpText: current.isEmpty ? '{{$token}}' : '$current {{$token}}',
              ),
            );
          },
        ),
        child: TextFormField(
          initialValue: field.helpText ?? '',
          maxLines: 3,
          style: SkinSyncFormUi.textStyle(size: 12.5),
          decoration: SkinSyncFormUi.inputDecoration(
            hintText: 'Supports {{clinic.name}}, {{patient.full_name}}...',
          ),
          onChanged: (v) => onUpdateField(field.copyWith(helpText: v)),
        ),
      ),
      if (!field.isReadOnly &&
          field.type != FormDynamicFieldType.radioButton &&
          field.type != FormDynamicFieldType.attestationCheckboxes &&
          field.type != FormDynamicFieldType.documentAccessCheck &&
          field.type != FormDynamicFieldType.signature) ...<Widget>[
        const SizedBox(height: 10),
        _labeledField(
          label: 'Placeholder',
          child: TextFormField(
            initialValue: field.placeholder ?? '',
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'Placeholder text...',
            ),
            onChanged: (v) => onUpdateField(field.copyWith(placeholder: v)),
          ),
        ),
      ],
      const SizedBox(height: 10),
      _labeledField(
        label: 'Layout Width',
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const <ButtonSegment<int>>[
            ButtonSegment<int>(value: 1, label: Text('Full (1/1)')),
            ButtonSegment<int>(value: 2, label: Text('Half (1/2)')),
          ],
          selected: <int>{field.columnSpan == 2 ? 2 : 1},
          onSelectionChanged: (sel) =>
              onUpdateField(field.copyWith(columnSpan: sel.first)),
        ),
      ),
      const SizedBox(height: 8),
      SwitchListTile.adaptive(
        dense: true,
        contentPadding: EdgeInsets.zero,
        activeThumbColor: CustomColors.purple,
        title: Text(
          'Required Field',
          style: SkinSyncFormUi.textStyle(size: 12.5, weight: FontWeight.w600),
        ),
        value: field.isRequired,
        onChanged: (v) => onUpdateField(field.copyWith(isRequired: v)),
      ),
      SwitchListTile.adaptive(
        dense: true,
        contentPadding: EdgeInsets.zero,
        activeThumbColor: CustomColors.purple,
        title: Text(
          'Read-Only / Auto-Filled',
          style: SkinSyncFormUi.textStyle(size: 12.5, weight: FontWeight.w600),
        ),
        value: field.isReadOnly,
        onChanged: (v) => onUpdateField(field.copyWith(isReadOnly: v)),
      ),

      // Type-specific configurations
      if (field.type == FormDynamicFieldType.radioButton ||
          field.type == FormDynamicFieldType.singleSelect ||
          field.type == FormDynamicFieldType.multiSelect ||
          field.type == FormDynamicFieldType.multiCheckbox ||
          field.type == FormDynamicFieldType.attestationCheckboxes) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _buildOptionsEditor(field),
      ],
      if (field.type == FormDynamicFieldType.attestationCheckboxes) ...<Widget>[
        const SizedBox(height: 10),
        _buildAttestationConfigEditor(field),
      ],
      if (field.type ==
          FormDynamicFieldType.paymentAuthorizationSummary) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _buildPaymentAuthEditor(field),
      ],
      if (field.type == FormDynamicFieldType.policyDisclosureBlock) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _buildPolicyDisclosureEditor(field),
      ],
      if (field.type == FormDynamicFieldType.dynamicDataTable) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _buildDataTableEditor(field),
      ],
      if (field.type == FormDynamicFieldType.documentAccessCheck) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _buildDocumentAccessCheckEditor(field),
      ],
      if (field.type == FormDynamicFieldType.signature) ...<Widget>[
        const Divider(height: 24, color: CustomColors.divider),
        _labeledField(
          label: 'Signer Role',
          child: DropdownButtonFormField<FormSignerRole>(
            initialValue: field.signerRole,
            isExpanded: true,
            decoration: SkinSyncFormUi.inputDecoration(),
            items: FormSignerRole.values
                .map(
                  (r) => DropdownMenuItem<FormSignerRole>(
                    value: r,
                    child: Text(
                      r.label,
                      style: SkinSyncFormUi.textStyle(size: 12.5),
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) {
                onUpdateField(
                  field.copyWith(
                    signerRole: val,
                    rolePermissions: FieldRolePermissions.forSignerRole(val),
                  ),
                );
              }
            },
          ),
        ),
        if (field.signerRole.isAutoSignedByDefault) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CustomColors.lightGreen.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: CustomColors.green.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.verified_rounded,
                  size: 16,
                  color: CustomColors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Auto-filled everywhere as '
                    '${SkinSyncDefaultAdminSigner.resolveSignatureName(fieldKey: field.effectiveFieldKey, defaultValue: field.defaultValue)} '
                    '(${SkinSyncDefaultAdminSigner.resolveSignatureTitle(fieldKey: field.effectiveFieldKey, defaultValue: field.defaultValue, placeholder: field.placeholder)}). '
                    'Locked in all form viewers & PDFs; does not wait for manual admin signing.',
                    style: SkinSyncFormUi.textStyle(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: CustomColors.navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],

      // Curated Data Binding Section
      const Divider(height: 24, color: CustomColors.divider),
      _buildDataBindingSection(field),

      // Conditional Logic Section
      const Divider(height: 24, color: CustomColors.divider),
      _buildConditionalLogicSection(field),

      // Role Permissions
      const Divider(height: 24, color: CustomColors.divider),
      _buildRolePermissionsSection(field),
    ];
  }

  Widget _buildOptionsEditor(FormDynamicFieldModel field) {
    final options = field.options;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _sectionHeading(
                field.type == FormDynamicFieldType.attestationCheckboxes
                    ? 'Attestation Statements'
                    : 'Choices / Options',
                Icons.list_alt_rounded,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                final updated = List<String>.from(options)
                  ..add('Option ${options.length + 1}');
                onUpdateField(field.copyWith(options: updated));
              },
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...options.asMap().entries.map((entry) {
          final idx = entry.key;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    key: ValueKey<String>('${field.id}_opt_${idx}_${options.length}'),
                    initialValue: entry.value,
                    style: SkinSyncFormUi.textStyle(size: 12),
                    decoration: SkinSyncFormUi.inputDecoration(
                      hintText: 'Option ${idx + 1}',
                    ),
                    onChanged: (val) {
                      final updated = List<String>.from(options);
                      updated[idx] = val;
                      onUpdateField(field.copyWith(options: updated));
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Remove option',
                  onPressed: options.length <= 1
                      ? null
                      : () {
                          final updated = List<String>.from(options)
                            ..removeAt(idx);
                          onUpdateField(field.copyWith(options: updated));
                        },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                    color: CustomColors.red,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAttestationConfigEditor(FormDynamicFieldModel field) {
    final cfg = field.attestationConfig ?? const AttestationCheckboxesConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeThumbColor: CustomColors.purple,
          title: Text(
            'Require ALL Checkboxes',
            style: SkinSyncFormUi.textStyle(size: 12, weight: FontWeight.w600),
          ),
          value: cfg.requireAll,
          onChanged: (v) => onUpdateField(
            field.copyWith(attestationConfig: cfg.copyWith(requireAll: v)),
          ),
        ),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeThumbColor: CustomColors.purple,
          title: Text(
            'Never Pre-Check (Compliance Guard)',
            style: SkinSyncFormUi.textStyle(size: 12, weight: FontWeight.w600),
          ),
          value: cfg.neverPrecheck,
          onChanged: (v) => onUpdateField(
            field.copyWith(attestationConfig: cfg.copyWith(neverPrecheck: v)),
          ),
        ),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeThumbColor: CustomColors.purple,
          title: Text(
            'Capture Timestamp Evidence',
            style: SkinSyncFormUi.textStyle(size: 12, weight: FontWeight.w600),
          ),
          value: cfg.captureTimestampEvidence,
          onChanged: (v) => onUpdateField(
            field.copyWith(
              attestationConfig: cfg.copyWith(captureTimestampEvidence: v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentAuthEditor(FormDynamicFieldModel field) {
    final cfg = field.paymentAuthConfig ?? const PaymentAuthorizationConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading('Payment Authorization Config', Icons.payments_outlined),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Authorization Mode',
          child: DropdownButtonFormField<PaymentAuthorizationMode>(
            initialValue: cfg.mode,
            isExpanded: true,
            decoration: SkinSyncFormUi.inputDecoration(),
            items: PaymentAuthorizationMode.values
                .map(
                  (m) => DropdownMenuItem<PaymentAuthorizationMode>(
                    value: m,
                    child: Text(
                      m.label,
                      style: SkinSyncFormUi.textStyle(size: 12.5),
                    ),
                  ),
                )
                .toList(),
            onChanged: (m) {
              if (m != null) {
                onUpdateField(
                  field.copyWith(paymentAuthConfig: cfg.copyWith(mode: m)),
                );
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Currency',
          child: TextFormField(
            initialValue: cfg.currency,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(hintText: 'USD'),
            onChanged: (v) => onUpdateField(
              field.copyWith(paymentAuthConfig: cfg.copyWith(currency: v)),
            ),
          ),
        ),
        if (cfg.mode == PaymentAuthorizationMode.hold) ...<Widget>[
          const SizedBox(height: 8),
          _labeledField(
            label: 'Maximum Hold Amount / Token',
            child: TextFormField(
              initialValue: cfg.maxHoldAmount,
              style: SkinSyncFormUi.textStyle(size: 12.5),
              decoration: SkinSyncFormUi.inputDecoration(
                hintText: '{{payment.max_hold_amount}}',
              ),
              onChanged: (v) => onUpdateField(
                field.copyWith(
                  paymentAuthConfig: cfg.copyWith(maxHoldAmount: v),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPolicyDisclosureEditor(FormDynamicFieldModel field) {
    final cfg = field.policyConfig ?? const PolicyDisclosureConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading('Policy Disclosure Binding', Icons.policy_outlined),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Policy Source Key',
          child: TextFormField(
            initialValue: cfg.policySourceKey,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'clinic.cancellation_refund_policy',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                policyConfig: cfg.copyWith(policySourceKey: v.trim()),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Policy Version Key',
          child: TextFormField(
            initialValue: cfg.policyVersionSourceKey,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'clinic.policy_version',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                policyConfig: cfg.copyWith(policyVersionSourceKey: v.trim()),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentAccessCheckEditor(FormDynamicFieldModel field) {
    final cfg = field.accessCheckConfig ?? const DocumentAccessCheckConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading(
          'E-SIGN Sample PDF Access',
          Icons.picture_as_pdf_outlined,
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Action Button Label',
          child: TextFormField(
            initialValue: cfg.actionButtonLabel,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'Open sample PDF',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                accessCheckConfig: cfg.copyWith(actionButtonLabel: v),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Sample PDF URL Binding Key',
          child: TextFormField(
            initialValue: cfg.samplePdfUrlKey,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'clinic.esign_sample_pdf_url',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                accessCheckConfig: cfg.copyWith(samplePdfUrlKey: v.trim()),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Readability Confirmation Checkbox Label',
          child: TextFormField(
            initialValue: cfg.confirmationLabel,
            maxLines: 2,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'I opened and could read the sample PDF.',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                accessCheckConfig: cfg.copyWith(confirmationLabel: v),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _labeledField(
          label: 'Failure / Contact Fallback Text',
          child: TextFormField(
            initialValue: cfg.failureHelpText,
            maxLines: 3,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'Call {{clinic.phone}} or email {{clinic.email}}...',
            ),
            onChanged: (v) => onUpdateField(
              field.copyWith(
                accessCheckConfig: cfg.copyWith(failureHelpText: v),
              ),
            ),
          ),
        ),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          activeThumbColor: CustomColors.purple,
          title: Text(
            'Require Open Before Confirming',
            style: SkinSyncFormUi.textStyle(size: 12, weight: FontWeight.w600),
          ),
          value: cfg.requireOpenBeforeConfirm,
          onChanged: (v) => onUpdateField(
            field.copyWith(
              accessCheckConfig: cfg.copyWith(requireOpenBeforeConfirm: v),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDataBindingSection(FormDynamicFieldModel field) {
    const templateKeys = FormWidgetLibraryCatalog.templateBindingKeys;
    final currentMapping = field.profileMapping ?? field.dataBinding?.entityKey;
    final currentBinding =
        field.dataBinding ??
        FieldDataBindingConfig(
          namespace: FormBindingNamespace.fromKey(
            currentMapping ?? field.effectiveFieldKey,
          ),
          entityKey: currentMapping,
          bindingMode: field.isReadOnly
              ? FormBindingMode.readOnly
              : FormBindingMode.autoPopulate,
        );

    final availableNamespaces = <FormBindingNamespace>[
      ...FormWidgetLibraryCatalog.templateBindingNamespaces,
      if (!FormWidgetLibraryCatalog.templateBindingNamespaces.contains(
        currentBinding.namespace,
      ))
        currentBinding.namespace,
    ];

    final hasCustomMapping =
        currentMapping != null &&
        currentMapping.isNotEmpty &&
        !templateKeys.any((k) => k.key == currentMapping);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading('Data Binding Configuration', Icons.cable_rounded),
        const SizedBox(height: 4),
        Text(
          'Controlled entity key mapping across Patient, Clinic, Appointment, Payment & Document records.',
          style: SkinSyncFormUi.textStyle(size: 11, color: CustomColors.grey),
        ),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Entity Namespace',
          child: DropdownButtonFormField<FormBindingNamespace>(
            initialValue: currentBinding.namespace,
            isExpanded: true,
            decoration: SkinSyncFormUi.inputDecoration(),
            items: availableNamespaces
                .map(
                  (ns) => DropdownMenuItem<FormBindingNamespace>(
                    value: ns,
                    child: Text(
                      ns.label,
                      style: SkinSyncFormUi.textStyle(size: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (ns) {
              if (ns != null) {
                onUpdateField(
                  field.copyWith(
                    dataBinding: currentBinding.copyWith(namespace: ns),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Mapped Entity Field (API DTO)',
          child: DropdownButtonFormField<String?>(
            initialValue:
                (currentMapping != null && currentMapping.isNotEmpty)
                ? currentMapping
                : null,
            isExpanded: true,
            decoration: SkinSyncFormUi.inputDecoration(),
            items: <DropdownMenuItem<String?>>[
              DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'None (Custom Form Input)',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    color: CustomColors.grey,
                  ),
                ),
              ),
              if (hasCustomMapping)
                DropdownMenuItem<String?>(
                  value: currentMapping,
                  child: Text(
                    currentMapping,
                    style: SkinSyncFormUi.textStyle(size: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ...templateKeys.map(
                (k) => DropdownMenuItem<String?>(
                  value: k.key,
                  child: Text(
                    '${k.label} (${k.key})',
                    style: SkinSyncFormUi.textStyle(size: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              if (val == null) {
                onUpdateField(
                  field.copyWith(
                    clearProfileMapping: true,
                    dataBinding: currentBinding.copyWith(clearEntityKey: true),
                  ),
                );
              } else {
                final meta = FormWidgetLibraryCatalog.findBindingKey(val);
                onUpdateField(
                  field.copyWith(
                    profileMapping: val,
                    fieldKey: val,
                    dataBinding: currentBinding.copyWith(
                      namespace:
                          meta?.namespace ?? FormBindingNamespace.fromKey(val),
                      entityKey: val,
                    ),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Binding Mode',
          child: DropdownButtonFormField<FormBindingMode>(
            initialValue: currentBinding.bindingMode,
            isExpanded: true,
            decoration: SkinSyncFormUi.inputDecoration(),
            items: FormBindingMode.values
                .map(
                  (mode) => DropdownMenuItem<FormBindingMode>(
                    value: mode,
                    child: Text(
                      mode.label,
                      style: SkinSyncFormUi.textStyle(size: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (mode) {
              if (mode != null) {
                onUpdateField(
                  field.copyWith(
                    isReadOnly: mode == FormBindingMode.readOnly,
                    dataBinding: currentBinding.copyWith(bindingMode: mode),
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConditionalLogicSection(FormDynamicFieldModel field) {
    final rule = field.visibility;
    final otherFields = allFields.where((f) => f.id != field.id).toList();
    const templateKeys = FormWidgetLibraryCatalog.templateBindingKeys;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _sectionHeading('Conditional Logic', Icons.rule_rounded),
            ),
            Switch.adaptive(
              activeThumbColor: CustomColors.purple,
              value: rule != null,
              onChanged: (enabled) {
                if (!enabled) {
                  onUpdateField(field.copyWith(clearVisibility: true));
                } else {
                  final defaultSource = otherFields.isNotEmpty
                      ? otherFields.first.id
                      : templateKeys.first.key;
                  onUpdateField(
                    field.copyWith(
                      visibility: ConditionalVisibilityRule(
                        fieldId: defaultSource,
                        operator: VisibilityOperator.equals,
                        value: '',
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
        if (rule != null) ...<Widget>[
          const SizedBox(height: 8),
          _labeledField(
            label: 'Action',
            child: DropdownButtonFormField<ConditionalActionType>(
              initialValue: rule.action,
              isExpanded: true,
              decoration: SkinSyncFormUi.inputDecoration(),
              items: ConditionalActionType.values
                  .map(
                    (a) => DropdownMenuItem<ConditionalActionType>(
                      value: a,
                      child: Text(
                        a.label,
                        style: SkinSyncFormUi.textStyle(size: 12),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (a) {
                if (a != null) {
                  onUpdateField(
                    field.copyWith(visibility: rule.copyWith(action: a)),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          _labeledField(
            label: 'IF Source Field or Context',
            child: DropdownButtonFormField<String>(
              initialValue:
                  otherFields.any((f) => f.id == rule.fieldId) ||
                      templateKeys.any((k) => k.key == rule.fieldId)
                  ? rule.fieldId
                  : (otherFields.isNotEmpty
                        ? otherFields.first.id
                        : templateKeys.first.key),
              isExpanded: true,
              decoration: SkinSyncFormUi.inputDecoration(),
              items: <DropdownMenuItem<String>>[
                ...otherFields.map(
                  (f) => DropdownMenuItem<String>(
                    value: f.id,
                    child: Text(
                      'Field: ${f.label} (${f.effectiveFieldKey})',
                      style: SkinSyncFormUi.textStyle(size: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                ...templateKeys.map(
                  (k) => DropdownMenuItem<String>(
                    value: k.key,
                    child: Text(
                      'Context: ${k.label} (${k.key})',
                      style: SkinSyncFormUi.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: CustomColors.purple,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (val) {
                if (val != null) {
                  onUpdateField(
                    field.copyWith(visibility: rule.copyWith(fieldId: val)),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          _labeledField(
            label: 'Operator',
            child: DropdownButtonFormField<VisibilityOperator>(
              initialValue: rule.operator,
              isExpanded: true,
              decoration: SkinSyncFormUi.inputDecoration(),
              items: VisibilityOperator.values
                  .map(
                    (op) => DropdownMenuItem<VisibilityOperator>(
                      value: op,
                      child: Text(
                        op.label,
                        style: SkinSyncFormUi.textStyle(size: 12),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (op) {
                if (op != null) {
                  onUpdateField(
                    field.copyWith(visibility: rule.copyWith(operator: op)),
                  );
                }
              },
            ),
          ),
          if (rule.operator != VisibilityOperator.isTrue &&
              rule.operator != VisibilityOperator.isFalse) ...<Widget>[
            const SizedBox(height: 8),
            _labeledField(
              label: 'Expected Value',
              child: TextFormField(
                initialValue: rule.value?.toString() ?? '',
                style: SkinSyncFormUi.textStyle(size: 12.5),
                decoration: SkinSyncFormUi.inputDecoration(
                  hintText: 'Exact answer value...',
                ),
                onChanged: (v) => onUpdateField(
                  field.copyWith(visibility: rule.copyWith(value: v)),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildDeliveryPolicySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading(
          'Trigger & Re-Sign Policy',
          Icons.bolt_rounded,
        ),
        const SizedBox(height: 6),
        Text(
          'Control which app workflow triggers this form and when users must re-sign.',
          style: SkinSyncFormUi.textStyle(
            size: 11.5,
            weight: FontWeight.w500,
            color: CustomColors.grey,
          ),
        ),
        const SizedBox(height: 10),
        SkinSyncFormDeliveryPolicyEditor(
          policy: form.effectiveDeliveryPolicy,
          allowPlatformTriggers: allowGlobalSku,
          customTriggers: customTriggers,
          onCreateCustomTrigger: onCreateCustomTrigger,
          onChanged: (next) {
            final derivedContexts = next.derivedContextValues
                .map(FormContextType.fromString)
                .toList();
            onUpdateForm(
              form.copyWith(
                deliveryPolicy: next,
                supportedContexts: derivedContexts,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSigningWorkflowSection() {
    final policy = form.effectiveSigningPolicy;
    final signers = policy.requiredSigners;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading('Signing & Lock Workflow', Icons.verified_user_outlined),
        const SizedBox(height: 8),
        Text(
          'Required Signers (auto-synced from required signature widgets):',
          style: SkinSyncFormUi.textStyle(
            size: 11.5,
            weight: FontWeight.w500,
            color: CustomColors.grey,
          ),
        ),
        const SizedBox(height: 8),
        if (signers.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CustomColors.offWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: CustomColors.divider),
            ),
            child: Text(
              'No required signature widgets yet. Add Patient, Provider, or Clinic Staff signature pads from the Widget Library.',
              style: SkinSyncFormUi.textStyle(
                size: 11.5,
                color: CustomColors.grey,
              ),
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List<Widget>.generate(signers.length, (index) {
              final role = signers[index];
              final label = policy.signingOrder == FormSigningOrder.sequential &&
                      signers.length > 1
                  ? '${index + 1}. ${role.shortLabel}'
                  : role.shortLabel;
              return SkinSyncFormUi.badge(
                label: label,
                background: CustomColors.lightPurple,
                foreground: CustomColors.purple,
              );
            }),
          ),
        if (signers.length > 1) ...<Widget>[
          const SizedBox(height: 12),
          _labeledField(
            label: 'Signing Order',
            child: DropdownButtonFormField<FormSigningOrder>(
              initialValue: policy.signingOrder,
              isExpanded: true,
              decoration: SkinSyncFormUi.inputDecoration(),
              items: FormSigningOrder.values
                  .map(
                    (order) => DropdownMenuItem<FormSigningOrder>(
                      value: order,
                      child: Text(
                        order.label,
                        style: SkinSyncFormUi.textStyle(size: 12.5),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (next) {
                if (next == null) return;
                onUpdateForm(
                  form.copyWith(
                    signingPolicy: policy.copyWith(signingOrder: next),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Lock & Generate Final PDF After All Sign',
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Keeps submission in JSON until all ${signers.length} required signers sign.',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                color: CustomColors.grey,
              ),
            ),
            value: policy.lockOnAllRequiredSigned,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) {
              onUpdateForm(
                form.copyWith(
                  signingPolicy: policy.copyWith(lockOnAllRequiredSigned: val),
                ),
              );
            },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Lock Prior Signer Answers',
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Prevents co-signers from editing answers after Patient signs.',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                color: CustomColors.grey,
              ),
            ),
            value: policy.lockSignerFieldsAfterSign,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) {
              onUpdateForm(
                form.copyWith(
                  signingPolicy:
                      policy.copyWith(lockSignerFieldsAfterSign: val),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildRolePermissionsSection(FormDynamicFieldModel field) {
    final perms = field.rolePermissions;
    const configurableRoles = <FormAudienceRole>[
      FormAudienceRole.patient,
      FormAudienceRole.provider,
      FormAudienceRole.clinicStaff,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading('Role Permissions', Icons.admin_panel_settings_outlined),
        const SizedBox(height: 8),
        Text(
          'Visible To',
          style: SkinSyncFormUi.textStyle(
            size: 11.5,
            weight: FontWeight.w600,
            color: CustomColors.grey,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: configurableRoles.map((role) {
            final visible = perms.isVisibleFor(role);
            return FilterChip(
              label: Text(
                role.label,
                style: SkinSyncFormUi.textStyle(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: visible ? CustomColors.purple : CustomColors.grey,
                ),
              ),
              selected: visible,
              selectedColor: CustomColors.lightPurple,
              onSelected: (checked) {
                final updatedRoles = Set<FormAudienceRole>.from(
                  perms.visibleTo,
                );
                if (checked) {
                  updatedRoles.add(role);
                } else {
                  updatedRoles.remove(role);
                }
                onUpdateField(
                  field.copyWith(
                    rolePermissions: perms.copyWith(
                      visibleTo: updatedRoles.toList(),
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ),
        if (field.type != FormDynamicFieldType.signature) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            'Editable By',
            style: SkinSyncFormUi.textStyle(
              size: 11.5,
              weight: FontWeight.w600,
              color: CustomColors.grey,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: configurableRoles.map((role) {
              final editable = perms.isEditableFor(role);
              return FilterChip(
                label: Text(
                  role.label,
                  style: SkinSyncFormUi.textStyle(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: editable ? CustomColors.navy : CustomColors.grey,
                  ),
                ),
                selected: editable,
                selectedColor: CustomColors.navy.withValues(alpha: 0.14),
                onSelected: (checked) {
                  final updatedRoles = Set<FormAudienceRole>.from(
                    perms.editableBy,
                  );
                  if (checked) {
                    updatedRoles.add(role);
                  } else {
                    updatedRoles.remove(role);
                  }
                  onUpdateField(
                    field.copyWith(
                      rolePermissions: perms.copyWith(
                        editableBy: updatedRoles.toList(),
                      ),
                    ),
                  );
                },
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildInsertTokenButton({required ValueChanged<String> onInsert}) {
    return PopupMenuButton<String>(
      tooltip: 'Insert {{key}} template token',
      onSelected: onInsert,
      itemBuilder: (_) => FormWidgetLibraryCatalog.templateBindingKeys
          .map(
            (k) => PopupMenuItem<String>(
              value: k.key,
              child: Text(
                '${k.group}: ${k.label} ({{${k.key}}})',
                style: SkinSyncFormUi.textStyle(size: 12),
              ),
            ),
          )
          .toList(),
      child: SkinSyncFormUi.badge(
        label: '+ {{key}}',
        background: CustomColors.lightPurple,
        foreground: CustomColors.purple,
      ),
    );
  }

  Widget _sectionHeading(String title, IconData icon) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: CustomColors.purple),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: SkinSyncFormUi.textStyle(size: 13, weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildDataTableEditor(FormDynamicFieldModel field) {
    final cfg = field.tableConfig ?? const DataTableConfig();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _sectionHeading(
          'Structured Table Config',
          Icons.table_chart_outlined,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            SkinSyncFormUi.badge(
              label: '${cfg.columns.length} Columns',
            ),
            SkinSyncFormUi.badge(
              label: '${cfg.rows.length} Rows',
              background: CustomColors.offWhite,
              foreground: CustomColors.darkGrey,
              borderColor: CustomColors.divider,
            ),
          ],
        ),
        const SizedBox(height: 10),
        _labeledField(
          label: 'Dynamic Rows Source Key (optional)',
          child: TextFormField(
            key: ValueKey<String>('${field.id}_table_src'),
            initialValue: cfg.dynamicRowsSourceKey ?? '',
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: 'e.g. appointment.completed_treatments',
            ),
            onChanged: (val) => onUpdateField(
              field.copyWith(
                tableConfig: cfg.copyWith(
                  dynamicRowsSourceKey: val.trim(),
                  clearDynamicRowsSourceKey: val.trim().isEmpty,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Show Table Header Row',
              style: SkinSyncFormUi.textStyle(size: 12),
            ),
            value: cfg.showHeaderRow,
            onChanged: (v) => onUpdateField(
              field.copyWith(
                tableConfig: cfg.copyWith(showHeaderRow: v),
              ),
            ),
          ),
        ),
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Editable by Signer',
              style: SkinSyncFormUi.textStyle(size: 12),
            ),
            subtitle: Text(
              'Lets the patient add and fill structured rows',
              style: SkinSyncFormUi.textStyle(
                size: 10.5,
                color: CustomColors.grey,
              ),
            ),
            value: cfg.allowUserEditing,
            onChanged: (v) => onUpdateField(
              field.copyWith(
                isReadOnly: !v,
                tableConfig: cfg.copyWith(allowUserEditing: v),
              ),
            ),
          ),
        ),
        if (cfg.allowUserEditing) ...<Widget>[
          const SizedBox(height: 8),
          _labeledField(
            label: 'Add Row Button Label',
            child: TextFormField(
              key: ValueKey<String>('${field.id}_table_add_label'),
              initialValue: cfg.addRowLabel,
              style: SkinSyncFormUi.textStyle(size: 12.5),
              decoration: SkinSyncFormUi.inputDecoration(
                hintText: 'e.g. Add Medical Condition',
              ),
              onChanged: (val) => onUpdateField(
                field.copyWith(
                  tableConfig: cfg.copyWith(
                    addRowLabel: val.trim().isEmpty ? 'Add Entry' : val,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _labeledField({
    required String label,
    required Widget child,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: SkinSyncFormUi.textStyle(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: CustomColors.darkGrey,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}
