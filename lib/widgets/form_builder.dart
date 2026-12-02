import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_schema.dart';

class SkinSyncFormBuilder extends StatefulWidget {
  const SkinSyncFormBuilder({
    required this.initialDefinition,
    required this.onSaveDraft,
    required this.onPublish,
    super.key,
  });

  final FormDefinitionModel initialDefinition;
  final ValueChanged<FormDefinitionModel> onSaveDraft;
  final ValueChanged<FormDefinitionModel> onPublish;

  @override
  State<SkinSyncFormBuilder> createState() => _SkinSyncFormBuilderState();
}

class _SkinSyncFormBuilderState extends State<SkinSyncFormBuilder> {
  late FormDefinitionModel _currentDefinition;
  int _selectedSectionIndex = 0;
  int? _selectedFieldIndex;
  String _paletteQuery = '';

  @override
  void initState() {
    super.initState();
    _currentDefinition = widget.initialDefinition;
  }

  void _addSection() {
    final newSec = FormSectionModel(
      id: 'sec_${DateTime.now().millisecondsSinceEpoch}',
      title: 'New Section ${_currentDefinition.sections.length + 1}',
      order: _currentDefinition.sections.length + 1,
    );
    setState(() {
      _currentDefinition = _currentDefinition.copyWith(
        sections: [..._currentDefinition.sections, newSec],
      );
      _selectedSectionIndex = _currentDefinition.sections.length - 1;
      _selectedFieldIndex = null;
    });
  }

  void _addField(FormDynamicFieldType type) {
    if (_currentDefinition.sections.isEmpty) {
      _addSection();
    }
    final sec = _currentDefinition.sections[_selectedSectionIndex];
    final newField = FormDynamicFieldModel(
      id: 'field_${DateTime.now().millisecondsSinceEpoch}',
      label: type.label,
      type: type,
      fieldKey: FormDynamicFieldModel.generateStableKey(
        type.label,
        fallbackSuffix: 'field_${sec.fields.length + 1}',
      ),
      isRequired: type == FormDynamicFieldType.attestationCheckboxes,
      isReadOnly: type == FormDynamicFieldType.paymentAuthorizationSummary,
      options: type == FormDynamicFieldType.attestationCheckboxes
          ? const <String>[
              'I have reviewed the summary details and applicable terms.',
              'I confirm my authorization as described above.',
            ]
          : const <String>[],
      paymentAuthConfig: type == FormDynamicFieldType.paymentAuthorizationSummary
          ? const PaymentAuthorizationConfig()
          : null,
      policyConfig: type == FormDynamicFieldType.policyDisclosureBlock
          ? const PolicyDisclosureConfig()
          : null,
      attestationConfig: type == FormDynamicFieldType.attestationCheckboxes
          ? const AttestationCheckboxesConfig()
          : null,
      order: sec.fields.length + 1,
    );

    final updatedFields = [...sec.fields, newField];
    final updatedSections = List<FormSectionModel>.from(
      _currentDefinition.sections,
    );
    updatedSections[_selectedSectionIndex] = sec.copyWith(fields: updatedFields);

    setState(() {
      _currentDefinition = _currentDefinition.copyWith(sections: updatedSections);
      _selectedFieldIndex = updatedFields.length - 1;
    });
  }

  void _removeField(int secIndex, int fieldIndex) {
    final sec = _currentDefinition.sections[secIndex];
    final updatedFields = List<FormDynamicFieldModel>.from(sec.fields)
      ..removeAt(fieldIndex);
    final updatedSections = List<FormSectionModel>.from(
      _currentDefinition.sections,
    );
    updatedSections[secIndex] = sec.copyWith(fields: updatedFields);

    setState(() {
      _currentDefinition = _currentDefinition.copyWith(sections: updatedSections);
      if (_selectedSectionIndex == secIndex && _selectedFieldIndex == fieldIndex) {
        _selectedFieldIndex = null;
      } else if (_selectedSectionIndex == secIndex &&
          _selectedFieldIndex != null &&
          _selectedFieldIndex! > fieldIndex) {
        _selectedFieldIndex = _selectedFieldIndex! - 1;
      }
    });
  }

  void _updateSelectedField(FormDynamicFieldModel updatedField) {
    if (_selectedFieldIndex == null ||
        _selectedSectionIndex >= _currentDefinition.sections.length) {
      return;
    }
    final sec = _currentDefinition.sections[_selectedSectionIndex];
    if (_selectedFieldIndex! >= sec.fields.length) return;

    final updatedFields = List<FormDynamicFieldModel>.from(sec.fields);
    updatedFields[_selectedFieldIndex!] = updatedField;
    final updatedSections = List<FormSectionModel>.from(
      _currentDefinition.sections,
    );
    updatedSections[_selectedSectionIndex] = sec.copyWith(fields: updatedFields);

    setState(() {
      _currentDefinition = _currentDefinition.copyWith(sections: updatedSections);
    });
  }

  FormDynamicFieldModel? get _selectedField {
    if (_selectedFieldIndex == null ||
        _selectedSectionIndex >= _currentDefinition.sections.length) {
      return null;
    }
    final fields = _currentDefinition.sections[_selectedSectionIndex].fields;
    if (_selectedFieldIndex! >= fields.length) return null;
    return fields[_selectedFieldIndex!];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CustomColors.ivory,
      appBar: CustomAppBar(
        title: _currentDefinition.name,
        actions: [
          CustomButton(
            text: 'Save Draft',
            width: context.w(120).clamp(108.0, 150.0).toDouble(),
            height: context.h(40).clamp(36.0, 48.0).toDouble(),
            borderRadius: context.r(10),
            isBorder: true,
            borderColor: CustomColors.navy.withValues(alpha: 0.25),
            textColor: CustomColors.navy,
            showShadow: false,
            onPressed: () => widget.onSaveDraft(_currentDefinition),
          ),
          SizedBox(width: context.w(8)),
          CustomButton(
            text: 'Publish',
            width: context.w(110).clamp(96.0, 140.0).toDouble(),
            height: context.h(40).clamp(36.0, 48.0).toDouble(),
            borderRadius: context.r(10),
            backgroundColor: CustomColors.purple,
            showShadow: false,
            onPressed: () => widget.onPublish(_currentDefinition),
          ),
        ],
      ),
      body: context.isMobile
          ? _buildMobileLayout(context)
          : _buildDesktopLayout(context),
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: context.w(260), child: _buildPalette(context)),
        const VerticalDivider(width: 1, color: CustomColors.divider),
        Expanded(child: _buildCanvas(context)),
        const VerticalDivider(width: 1, color: CustomColors.divider),
        SizedBox(width: context.w(300), child: _buildInspector(context)),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: CustomColors.white,
            child: const TabBar(
              indicatorColor: CustomColors.purple,
              labelColor: CustomColors.purple,
              unselectedLabelColor: CustomColors.grey,
              tabs: [
                Tab(text: 'Palette'),
                Tab(text: 'Canvas'),
                Tab(text: 'Inspector'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPalette(context),
                _buildCanvas(context),
                _buildInspector(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPalette(BuildContext context) {
    final paletteGroups = <String, List<FormDynamicFieldType>>{
      'Basic Fields': const [
        FormDynamicFieldType.shortText,
        FormDynamicFieldType.longText,
        FormDynamicFieldType.number,
        FormDynamicFieldType.email,
        FormDynamicFieldType.phone,
        FormDynamicFieldType.date,
        FormDynamicFieldType.singleSelect,
        FormDynamicFieldType.multiSelect,
        FormDynamicFieldType.singleCheckbox,
        FormDynamicFieldType.yesNo,
      ],
      'Consent & Signatures': const [
        FormDynamicFieldType.legalClause,
        FormDynamicFieldType.policyDisclosureBlock,
        FormDynamicFieldType.attestationCheckboxes,
        FormDynamicFieldType.initials,
        FormDynamicFieldType.signature,
      ],
      'Clinical & Catalog': const [
        FormDynamicFieldType.fitzpatrickScale,
        FormDynamicFieldType.painComfortScale,
        FormDynamicFieldType.treatmentCatalogSelector,
        FormDynamicFieldType.treatmentAreaSelector,
        FormDynamicFieldType.productInventorySelector,
        FormDynamicFieldType.pricingFinancialField,
        FormDynamicFieldType.paymentAuthorizationSummary,
      ],
      'Layout & Media': const [
        FormDynamicFieldType.sectionHeading,
        FormDynamicFieldType.instructionalText,
        FormDynamicFieldType.alertBlock,
        FormDynamicFieldType.fileUpload,
        FormDynamicFieldType.divider,
      ],
    };

    return Container(
      color: CustomColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(context.w(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Widget Palette', style: CustomFonts.interDarkGrey16w600),
                SizedBox(height: context.h(10)),
                CustomSearchField(
                  hintText: 'Search widgets...',
                  onChanged: (val) =>
                      setState(() => _paletteQuery = val.trim().toLowerCase()),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: CustomColors.divider),
          Expanded(
            child: ListView(
              padding: EdgeInsets.all(context.w(12)),
              children: paletteGroups.entries.expand((group) {
                final filtered = group.value
                    .where(
                      (t) =>
                          _paletteQuery.isEmpty ||
                          t.label.toLowerCase().contains(_paletteQuery),
                    )
                    .toList();
                if (filtered.isEmpty) return const <Widget>[];
                return <Widget>[
                  Padding(
                    padding: EdgeInsets.only(
                      top: context.h(8),
                      bottom: context.h(6),
                    ),
                    child: Text(
                      group.key.toUpperCase(),
                      style: CustomFonts.interGrey12w600,
                    ),
                  ),
                  ...filtered.map(_paletteItem),
                ];
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCanvas(BuildContext context) {
    return Container(
      color: CustomColors.ivory,
      child: Column(
        children: [
          Container(
            color: CustomColors.white,
            padding: EdgeInsets.symmetric(
              horizontal: context.w(16),
              vertical: context.h(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Form Sections & Canvas',
                    style: CustomFonts.interDarkGrey16w600,
                  ),
                ),
                CustomButton(
                  text: 'Add Section',
                  width: context.w(140).clamp(132.0, 180.0).toDouble(),
                  height: context.h(38).clamp(36.0, 46.0).toDouble(),
                  borderRadius: context.r(10),
                  backgroundColor: CustomColors.navy,
                  icon: Icons.add_rounded,
                  showShadow: false,
                  onPressed: _addSection,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: CustomColors.divider),
          Expanded(
            child: _currentDefinition.sections.isEmpty
                ? Center(
                    child: Text(
                      'No sections yet. Tap "Add Section" to begin.',
                      style: CustomFonts.interGrey14w400,
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.all(context.w(16)),
                    itemCount: _currentDefinition.sections.length,
                    itemBuilder: (context, sIndex) {
                      final sec = _currentDefinition.sections[sIndex];
                      final isSelectedSec = sIndex == _selectedSectionIndex;
                      return Container(
                        margin: EdgeInsets.only(bottom: context.h(16)),
                        padding: EdgeInsets.all(context.w(16)),
                        decoration: BoxDecoration(
                          color: CustomColors.white,
                          borderRadius: BorderRadius.circular(context.r(14)),
                          border: Border.all(
                            color: isSelectedSec
                                ? CustomColors.purple
                                : CustomColors.divider,
                            width: isSelectedSec ? 1.5 : 1,
                          ),
                          boxShadow: AppShadows.xs(context),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    sec.title,
                                    style: CustomFonts.interDarkGrey16w600,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedSectionIndex = sIndex;
                                      _selectedFieldIndex = null;
                                    });
                                  },
                                  child: Text(
                                    isSelectedSec ? 'Active Section' : 'Select',
                                    style: isSelectedSec
                                        ? CustomFonts.interPurple14w600
                                        : CustomFonts.interGrey13w500,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(color: CustomColors.divider),
                            if (sec.fields.isEmpty)
                              Padding(
                                padding: EdgeInsets.all(context.w(12)),
                                child: Text(
                                  'Empty section. Tap widgets from the palette to add fields.',
                                  style: CustomFonts.interGrey13w400,
                                ),
                              ),
                            ...sec.fields.asMap().entries.map((entry) {
                              final fIndex = entry.key;
                              final field = entry.value;
                              final isSelectedField =
                                  isSelectedSec && _selectedFieldIndex == fIndex;
                              return Padding(
                                padding: EdgeInsets.only(bottom: context.h(6)),
                                child: Material(
                                  color: isSelectedField
                                      ? CustomColors.lightPurple
                                      : CustomColors.offWhite,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      context.r(10),
                                    ),
                                    side: BorderSide(
                                      color: isSelectedField
                                          ? CustomColors.purple
                                          : CustomColors.divider,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: ListTile(
                                    dense: true,
                                    title: Text(
                                      field.label +
                                          (field.isRequired ? ' *' : ''),
                                      style: CustomFonts.interDarkGrey14w600,
                                    ),
                                    subtitle: Text(
                                      '${field.type.label} • ${field.effectiveFieldKey}',
                                      style: CustomFonts.interGrey12w400,
                                    ),
                                    trailing: IconButton(
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        color: CustomColors.red,
                                        size: context.sp(18),
                                      ),
                                      onPressed: () =>
                                          _removeField(sIndex, fIndex),
                                    ),
                                    onTap: () {
                                      setState(() {
                                        _selectedSectionIndex = sIndex;
                                        _selectedFieldIndex = fIndex;
                                      });
                                    },
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspector(BuildContext context) {
    final field = _selectedField;
    return Container(
      color: CustomColors.white,
      padding: EdgeInsets.all(context.w(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Property Inspector', style: CustomFonts.interDarkGrey16w600),
          Divider(height: context.h(20), color: CustomColors.divider),
          if (field == null)
            Expanded(
              child: Center(
                child: Text(
                  'Select a field on the canvas to configure its properties.',
                  style: CustomFonts.interGrey13w400,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                key: ValueKey('inspector_${field.id}'),
                children: [
                  TextFormField(
                    initialValue: field.label,
                    style: CustomFonts.interDarkGrey14w400,
                    decoration: const InputDecoration(labelText: 'Field Label'),
                    onChanged: (val) =>
                        _updateSelectedField(field.copyWith(label: val)),
                  ),
                  SizedBox(height: context.h(12)),
                  TextFormField(
                    initialValue: field.helpText ?? '',
                    maxLines: 2,
                    style: CustomFonts.interDarkGrey14w400,
                    decoration: const InputDecoration(
                      labelText: 'Help / Clause Text',
                    ),
                    onChanged: (val) =>
                        _updateSelectedField(field.copyWith(helpText: val)),
                  ),
                  SizedBox(height: context.h(12)),
                  TextFormField(
                    initialValue: field.fieldKey ?? '',
                    style: CustomFonts.interDarkGrey14w400,
                    decoration: const InputDecoration(labelText: 'Field Key'),
                    onChanged: (val) =>
                        _updateSelectedField(field.copyWith(fieldKey: val)),
                  ),
                  SizedBox(height: context.h(12)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: CustomColors.purple,
                    title: Text(
                      'Required Field',
                      style: CustomFonts.interDarkGrey14w500,
                    ),
                    value: field.isRequired,
                    onChanged: (val) =>
                        _updateSelectedField(field.copyWith(isRequired: val)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: CustomColors.purple,
                    title: Text(
                      'Read-Only',
                      style: CustomFonts.interDarkGrey14w500,
                    ),
                    value: field.isReadOnly,
                    onChanged: (val) =>
                        _updateSelectedField(field.copyWith(isReadOnly: val)),
                  ),
                  if (field.type ==
                      FormDynamicFieldType.paymentAuthorizationSummary) ...[
                    SizedBox(height: context.h(12)),
                    DropdownButtonFormField<PaymentAuthorizationMode>(
                      initialValue:
                          (field.paymentAuthConfig ??
                                  const PaymentAuthorizationConfig())
                              .mode,
                      decoration: const InputDecoration(
                        labelText: 'Authorization Mode',
                      ),
                      items: PaymentAuthorizationMode.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(m.label),
                            ),
                          )
                          .toList(),
                      onChanged: (mode) {
                        if (mode == null) return;
                        final cfg =
                            field.paymentAuthConfig ??
                            const PaymentAuthorizationConfig();
                        _updateSelectedField(
                          field.copyWith(
                            paymentAuthConfig: cfg.copyWith(mode: mode),
                          ),
                        );
                      },
                    ),
                  ],
                  if (field.type ==
                      FormDynamicFieldType.policyDisclosureBlock) ...[
                    SizedBox(height: context.h(12)),
                    TextFormField(
                      initialValue:
                          (field.policyConfig ?? const PolicyDisclosureConfig())
                              .policySourceKey,
                      style: CustomFonts.interDarkGrey14w400,
                      decoration: const InputDecoration(
                        labelText: 'Policy Source Key',
                      ),
                      onChanged: (val) {
                        final cfg =
                            field.policyConfig ?? const PolicyDisclosureConfig();
                        _updateSelectedField(
                          field.copyWith(
                            policyConfig: cfg.copyWith(policySourceKey: val),
                          ),
                        );
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: CustomColors.purple,
                      title: Text(
                        'Require Acknowledgment',
                        style: CustomFonts.interDarkGrey14w500,
                      ),
                      value:
                          (field.policyConfig ?? const PolicyDisclosureConfig())
                              .requireAcknowledgment,
                      onChanged: (val) {
                        final cfg =
                            field.policyConfig ?? const PolicyDisclosureConfig();
                        _updateSelectedField(
                          field.copyWith(
                            policyConfig: cfg.copyWith(
                              requireAcknowledgment: val,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  if (field.type ==
                      FormDynamicFieldType.attestationCheckboxes) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: CustomColors.purple,
                      title: Text(
                        'Never Precheck',
                        style: CustomFonts.interDarkGrey14w500,
                      ),
                      value:
                          (field.attestationConfig ??
                                  const AttestationCheckboxesConfig())
                              .neverPrecheck,
                      onChanged: (val) {
                        final cfg =
                            field.attestationConfig ??
                            const AttestationCheckboxesConfig();
                        _updateSelectedField(
                          field.copyWith(
                            attestationConfig: cfg.copyWith(neverPrecheck: val),
                          ),
                        );
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: CustomColors.purple,
                      title: Text(
                        'Require All Checked',
                        style: CustomFonts.interDarkGrey14w500,
                      ),
                      value:
                          (field.attestationConfig ??
                                  const AttestationCheckboxesConfig())
                              .requireAll,
                      onChanged: (val) {
                        final cfg =
                            field.attestationConfig ??
                            const AttestationCheckboxesConfig();
                        _updateSelectedField(
                          field.copyWith(
                            attestationConfig: cfg.copyWith(requireAll: val),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _paletteItem(FormDynamicFieldType type) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(6)),
      child: Material(
        color: CustomColors.offWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.r(10)),
          side: const BorderSide(color: CustomColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          title: Text(type.label, style: CustomFonts.interDarkGrey13w500),
          trailing: Icon(
            Icons.add_circle_outline_rounded,
            size: context.sp(18),
            color: CustomColors.purple,
          ),
          onTap: () => _addField(type),
        ),
      ),
    );
  }
}
