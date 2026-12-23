import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../bindings/binding_resolver.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../pdf/medspa_pdf_generator.dart';
import 'signature_pad_field.dart';

class FormWidgetRendererDispatcher {
  const FormWidgetRendererDispatcher._();

  static Widget renderField({
    required BuildContext context,
    required FormDynamicFieldModel field,
    required dynamic value,
    required ValueChanged<dynamic> onChanged,
    required bool isReadOnly,
    String? errorText,
    FormContextHolder? formContext,
    Future<bool> Function(FormDynamicFieldModel field, String? samplePdfUrl)?
    onOpenSamplePdf,
  }) {
    final effectiveReadOnly = isReadOnly || field.isReadOnly;

    switch (field.type) {
      case FormDynamicFieldType.shortText:
      case FormDynamicFieldType.email:
      case FormDynamicFieldType.phone:
      case FormDynamicFieldType.number:
      case FormDynamicFieldType.url:
      case FormDynamicFieldType.address:
      case FormDynamicFieldType.patientProfile:
        return _buildTextField(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.longText:
        return _buildTextField(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          maxLines: 4,
        );
      case FormDynamicFieldType.date:
      case FormDynamicFieldType.time:
      case FormDynamicFieldType.dateTime:
        return _buildDateTimeField(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.singleSelect:
        return _buildDropdown(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.multiSelect:
      case FormDynamicFieldType.multiCheckbox:
      case FormDynamicFieldType.anatomicalMapping:
        return _buildMultiSelectChips(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.yesNo:
        return _buildYesNoToggle(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.radioButton:
        return _buildRadioGroup(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          formContext,
        );
      case FormDynamicFieldType.singleCheckbox:
        return _buildCheckbox(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.toggleSwitch:
        return _buildSwitchTile(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.fitzpatrickScale:
        return _buildFitzpatrickSelector(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.painComfortScale:
        return _buildPainScaleSelector(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.legalClause:
        return _buildLegalClause(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.initials:
        return _buildInitialsField(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.signature:
        return _buildSignaturePad(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          formContext: formContext,
        );
      case FormDynamicFieldType.fileUpload:
        return _buildPhotoUploadWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.treatmentCatalogSelector:
      case FormDynamicFieldType.treatmentDetailCard:
        return _buildCatalogSelectorWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          'Treatment',
          Icons.spa_outlined,
        );
      case FormDynamicFieldType.treatmentAreaSelector:
        return _buildCatalogSelectorWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          'Facial / Body Treatment Area',
          Icons.face_retouching_natural_outlined,
        );
      case FormDynamicFieldType.productInventorySelector:
      case FormDynamicFieldType.productUsageRecord:
        return _buildCatalogSelectorWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          'Product & Material SKU',
          Icons.inventory_2_outlined,
        );
      case FormDynamicFieldType.pricingFinancialField:
      case FormDynamicFieldType.treatmentPlanQuoteBuilder:
      case FormDynamicFieldType.appointmentTreatments:
      case FormDynamicFieldType.appointmentTreatmentsTable:
        return _buildPricingSummaryWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
        );
      case FormDynamicFieldType.paymentAuthorizationSummary:
        return _buildPaymentAuthorizationWidget(
          context,
          field,
          formContext,
        );
      case FormDynamicFieldType.policyDisclosureBlock:
        return _buildPolicyDisclosureWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          formContext,
        );
      case FormDynamicFieldType.attestationCheckboxes:
        return _buildAttestationCheckboxesWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          formContext,
        );
      case FormDynamicFieldType.documentAccessCheck:
        return _DocumentAccessCheckField(
          field: field,
          value: value,
          onChanged: onChanged,
          isReadOnly: effectiveReadOnly,
          errorText: errorText,
          formContext: formContext,
          onOpenSamplePdf: onOpenSamplePdf,
        );
      case FormDynamicFieldType.dynamicDataTable:
      case FormDynamicFieldType.repeatableList:
      case FormDynamicFieldType.vitalsGroup:
        return _buildDynamicTableWidget(
          context,
          field,
          value,
          onChanged,
          effectiveReadOnly,
          errorText,
          formContext,
        );
      case FormDynamicFieldType.sectionHeading:
        return Padding(
          padding: EdgeInsets.only(top: context.h(12), bottom: context.h(6)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(field.label, style: CustomFonts.serifNavy20w500),
              if (field.helpText != null && field.helpText!.isNotEmpty) ...[
                SizedBox(height: context.h(4)),
                Text(field.helpText!, style: CustomFonts.interGrey13w400),
              ],
            ],
          ),
        );
      case FormDynamicFieldType.instructionalText:
      case FormDynamicFieldType.mediaInstruction:
        return Container(
          margin: EdgeInsets.only(bottom: context.h(14)),
          padding: EdgeInsets.all(context.w(12)),
          decoration: BoxDecoration(
            color: CustomColors.ivory,
            borderRadius: BorderRadius.circular(context.r(12)),
            border: Border.all(color: CustomColors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(field.label, style: CustomFonts.interDarkGrey14w600),
              if (field.helpText != null && field.helpText!.isNotEmpty) ...[
                SizedBox(height: context.h(4)),
                Text(field.helpText!, style: CustomFonts.interGrey13w400),
              ],
            ],
          ),
        );
      case FormDynamicFieldType.alertBlock:
        return Container(
          margin: EdgeInsets.only(bottom: context.h(14)),
          padding: EdgeInsets.all(context.w(14)),
          decoration: BoxDecoration(
            color: CustomColors.lightPurple,
            borderRadius: BorderRadius.circular(context.r(12)),
            border: Border.all(
              color: CustomColors.purple.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: CustomColors.purple,
                size: context.sp(20),
              ),
              SizedBox(width: context.w(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(field.label, style: CustomFonts.interPurple14w600),
                    if (field.helpText != null &&
                        field.helpText!.isNotEmpty) ...[
                      SizedBox(height: context.h(4)),
                      Text(
                        field.helpText!,
                        style: CustomFonts.interDarkGrey13w400,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      case FormDynamicFieldType.divider:
        return Padding(
          padding: EdgeInsets.symmetric(vertical: context.h(12)),
          child: const Divider(
            height: 1,
            thickness: 1,
            color: CustomColors.divider,
          ),
        );
    }
  }

  static InputDecoration _inputDecoration(
    BuildContext context,
    FormDynamicFieldModel field,
    bool isReadOnly,
    String? errorText, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: field.label + (field.isRequired ? ' *' : ''),
      labelStyle: CustomFonts.interGrey14w400,
      hintText: field.type == FormDynamicFieldType.signature
          ? null
          : field.placeholder,
      hintStyle: CustomFonts.interGrey13w400,
      helperText: field.helpText,
      helperStyle: CustomFonts.interGrey12w400,
      helperMaxLines: 3,
      errorText: errorText,
      errorStyle: CustomFonts.interRed12w400,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isReadOnly ? CustomColors.offWhite : CustomColors.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: context.w(14),
        vertical: context.h(14),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(context.r(12)),
        borderSide: const BorderSide(color: CustomColors.textFeildBoaderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(context.r(12)),
        borderSide: const BorderSide(color: CustomColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(context.r(12)),
        borderSide: const BorderSide(color: CustomColors.purple, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(context.r(12)),
        borderSide: const BorderSide(color: CustomColors.red),
      ),
    );
  }

  static Widget _buildTextField(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: TextFormField(
        key: ValueKey('field_${field.id}'),
        initialValue: value?.toString() ?? '',
        readOnly: isReadOnly,
        maxLines: maxLines,
        style: CustomFonts.interDarkGrey14w400,
        keyboardType: field.type == FormDynamicFieldType.number
            ? const TextInputType.numberWithOptions(decimal: true)
            : field.type == FormDynamicFieldType.email
                ? TextInputType.emailAddress
                : field.type == FormDynamicFieldType.phone
                    ? TextInputType.phone
                    : field.type == FormDynamicFieldType.url
                        ? TextInputType.url
                        : TextInputType.text,
        onChanged: onChanged,
        decoration: _inputDecoration(
          context,
          field,
          isReadOnly,
          errorText,
          suffixIcon: field.profileMapping != null &&
                  field.profileMapping!.isNotEmpty
              ? Tooltip(
                  message: 'Auto-filled: ${field.profileMapping}',
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: context.sp(16),
                    color: CustomColors.purple,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  static Widget _buildDateTimeField(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final textValue = value?.toString() ?? '';
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(context.r(12)),
        onTap: isReadOnly
            ? null
            : () async {
                if (field.type == FormDynamicFieldType.time) {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (picked != null && context.mounted) {
                    onChanged(picked.format(context));
                  }
                } else {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    final dateStr = picked.toIso8601String().split('T').first;
                    if (field.type == FormDynamicFieldType.dateTime &&
                        context.mounted) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null && context.mounted) {
                        onChanged('$dateStr ${time.format(context)}');
                        return;
                      }
                    }
                    onChanged(dateStr);
                  }
                }
              },
        child: InputDecorator(
          decoration: _inputDecoration(
            context,
            field,
            isReadOnly,
            errorText,
            suffixIcon: Icon(
              field.type == FormDynamicFieldType.time
                  ? Icons.access_time_rounded
                  : Icons.calendar_today_rounded,
              size: context.sp(18),
              color: CustomColors.purple,
            ),
          ),
          child: Text(
            textValue.isNotEmpty
                ? textValue
                : (field.placeholder ?? 'Tap to select'),
            style: textValue.isNotEmpty
                ? CustomFonts.interDarkGrey14w400
                : CustomFonts.interGrey14w400,
          ),
        ),
      ),
    );
  }

  static Widget _buildDropdown(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final selectedVal = value?.toString();
    final items = field.options.isNotEmpty
        ? field.options
        : <String>['Option 1', 'Option 2', 'Option 3'];

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: DropdownButtonFormField<String>(
        initialValue: items.contains(selectedVal) ? selectedVal : null,
        style: CustomFonts.interDarkGrey14w400,
        items: items
            .map(
              (opt) => DropdownMenuItem<String>(
                value: opt,
                child: Text(opt, style: CustomFonts.interDarkGrey14w400),
              ),
            )
            .toList(),
        onChanged: isReadOnly ? null : onChanged,
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
      ),
    );
  }

  static Widget _buildMultiSelectChips(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final options = field.options.isNotEmpty
        ? field.options
        : <String>['Option A', 'Option B', 'Option C'];
    final selected = value is List
        ? value.map((e) => e.toString()).toSet()
        : (value != null && value.toString().isNotEmpty
            ? value.toString().split(',').map((e) => e.trim()).toSet()
            : <String>{});

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InputDecorator(
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
        child: Wrap(
          spacing: context.w(8),
          runSpacing: context.h(8),
          children: options.map((opt) {
            final isSelected = selected.contains(opt);
            return FilterChip(
              label: Text(
                opt,
                style: isSelected
                    ? CustomFonts.interPurple14w600
                    : CustomFonts.interDarkGrey13w500,
              ),
              selected: isSelected,
              selectedColor: CustomColors.lightPurple,
              backgroundColor: CustomColors.offWhite,
              checkmarkColor: CustomColors.purple,
              side: BorderSide(
                color: isSelected ? CustomColors.purple : CustomColors.divider,
              ),
              onSelected: isReadOnly
                  ? null
                  : (checked) {
                      final next = Set<String>.from(selected);
                      if (checked) {
                        next.add(opt);
                      } else {
                        next.remove(opt);
                      }
                      onChanged(next.toList());
                    },
            );
          }).toList(),
        ),
      ),
    );
  }

  static Widget _buildYesNoToggle(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final options = field.options.isNotEmpty ? field.options : <String>['Yes', 'No'];
    final current = value?.toString();

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        padding: EdgeInsets.all(context.w(14)),
        backgroundColor: CustomColors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.label + (field.isRequired ? ' *' : ''),
              style: CustomFonts.interDarkGrey14w600,
            ),
            if (field.helpText != null && field.helpText!.isNotEmpty) ...[
              SizedBox(height: context.h(4)),
              Text(field.helpText!, style: CustomFonts.interGrey12w400),
            ],
            SizedBox(height: context.h(10)),
            Row(
              children: options.map((opt) {
                final isSelected =
                    current?.toLowerCase() == opt.toLowerCase();
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: opt != options.last ? context.w(8) : 0,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(context.r(10)),
                      onTap: isReadOnly ? null : () => onChanged(opt),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: context.h(10)),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? CustomColors.lightPurple
                              : CustomColors.offWhite,
                          borderRadius: BorderRadius.circular(context.r(10)),
                          border: Border.all(
                            color: isSelected
                                ? CustomColors.purple
                                : CustomColors.divider,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            opt,
                            style: isSelected
                                ? CustomFonts.interPurple14w600
                                : CustomFonts.interDarkGrey14w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (errorText != null) ...[
              SizedBox(height: context.h(6)),
              Text(errorText, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }

  static String? _resolveRadioGroupValue(
    dynamic rawValue,
    List<String> options,
  ) {
    final text = rawValue?.toString().trim();
    if (text == null || text.isEmpty) return null;
    if (options.contains(text)) return text;
    final norm = text.toLowerCase().replaceAll('.', '');
    for (final opt in options) {
      final optNorm = opt.trim().toLowerCase().replaceAll('.', '');
      if (optNorm == norm) return opt;
    }
    if ((norm == 'male' || norm == 'm') && options.contains('M')) return 'M';
    if ((norm == 'female' || norm == 'f') && options.contains('F')) return 'F';
    if ((norm == 'male' || norm == 'm') && options.contains('Male')) {
      return 'Male';
    }
    if ((norm == 'female' || norm == 'f') && options.contains('Female')) {
      return 'Female';
    }
    return text;
  }

  static Widget _buildRadioGroup(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
    FormContextHolder? formContext,
  ) {
    final options = field.options.isNotEmpty
        ? field.options
        : <String>['Yes', 'No'];
    final effectiveGroupValue = _resolveRadioGroupValue(value, options);

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InputDecorator(
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
        child: Material(
          type: MaterialType.transparency,
          child: RadioGroup<String>(
            groupValue: effectiveGroupValue,
            onChanged: isReadOnly
                ? (_) {}
                : (val) {
                    if (val != null) onChanged(val);
                  },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: options.map((opt) {
                final resolvedOpt = _resolveTemplate(opt, formContext);
                return RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: CustomColors.purple,
                  title: Text(
                    resolvedOpt,
                    style: CustomFonts.interDarkGrey14w400,
                  ),
                  value: opt,
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildCheckbox(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final isChecked =
        value == true || value?.toString().toLowerCase() == 'true';

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        padding: EdgeInsets.symmetric(
          horizontal: context.w(8),
          vertical: context.h(4),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                activeColor: CustomColors.purple,
                title: Text(
                  field.label + (field.isRequired ? ' *' : ''),
                  style: CustomFonts.interDarkGrey14w500,
                ),
                subtitle: field.helpText != null
                    ? Text(field.helpText!, style: CustomFonts.interGrey12w400)
                    : null,
                value: isChecked,
                onChanged: isReadOnly ? null : (val) => onChanged(val ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (errorText != null)
                Padding(
                  padding: EdgeInsets.only(
                    left: context.w(12),
                    bottom: context.h(6),
                  ),
                  child: Text(errorText, style: CustomFonts.interRed12w400),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildSwitchTile(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final isOn = value == true || value?.toString().toLowerCase() == 'true';
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        padding: EdgeInsets.symmetric(
          horizontal: context.w(12),
          vertical: context.h(4),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: CustomColors.white,
                activeTrackColor: CustomColors.purple,
                title: Text(
                  field.label + (field.isRequired ? ' *' : ''),
                  style: CustomFonts.interDarkGrey14w600,
                ),
                subtitle: field.helpText != null
                    ? Text(field.helpText!, style: CustomFonts.interGrey12w400)
                    : null,
                value: isOn,
                onChanged: isReadOnly ? null : onChanged,
              ),
              if (errorText != null)
                Padding(
                  padding: EdgeInsets.only(bottom: context.h(6)),
                  child: Text(errorText, style: CustomFonts.interRed12w400),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildFitzpatrickSelector(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    const types = <String>[
      'Type I — Pale White',
      'Type II — Fair',
      'Type III — Medium',
      'Type IV — Olive',
      'Type V — Brown',
      'Type VI — Dark Brown',
    ];
    final current = value?.toString();
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.label + (field.isRequired ? ' *' : ''),
              style: CustomFonts.interDarkGrey14w600,
            ),
            SizedBox(height: context.h(10)),
            Wrap(
              spacing: context.w(8),
              runSpacing: context.h(8),
              children: types.map((t) {
                final selected = current == t;
                return ChoiceChip(
                  label: Text(
                    t,
                    style: selected
                        ? CustomFonts.interPurple14w600
                        : CustomFonts.interDarkGrey12w500,
                  ),
                  selected: selected,
                  selectedColor: CustomColors.lightPurple,
                  backgroundColor: CustomColors.offWhite,
                  onSelected: isReadOnly ? null : (_) => onChanged(t),
                );
              }).toList(),
            ),
            if (errorText != null) ...[
              SizedBox(height: context.h(6)),
              Text(errorText, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _buildPainScaleSelector(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final current = int.tryParse(value?.toString() ?? '') ?? 0;
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    field.label + (field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(10),
                    vertical: context.h(4),
                  ),
                  decoration: BoxDecoration(
                    color: CustomColors.lightPurple,
                    borderRadius: BorderRadius.circular(CustomColors.radiusPill),
                  ),
                  child: Text(
                    '$current / 10',
                    style: CustomFonts.interPurple14w600,
                  ),
                ),
              ],
            ),
            Slider(
              value: current.toDouble().clamp(0, 10),
              min: 0,
              max: 10,
              divisions: 10,
              activeColor: CustomColors.purple,
              label: '$current',
              onChanged: isReadOnly ? null : (v) => onChanged(v.round()),
            ),
            if (errorText != null)
              Text(errorText, style: CustomFonts.interRed12w400),
          ],
        ),
      ),
    );
  }

  static Widget _buildLegalClause(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final isAccepted =
        value == true || value?.toString().toLowerCase() == 'true';
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: Container(
        padding: EdgeInsets.all(context.w(14)),
        decoration: BoxDecoration(
          color: CustomColors.lightPurple.withValues(alpha: 0.55),
          border: Border.all(
            color: CustomColors.purple.withValues(alpha: 0.3),
          ),
          borderRadius: BorderRadius.circular(context.r(14)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.gavel_rounded,
                  color: CustomColors.purple,
                  size: context.sp(18),
                ),
                SizedBox(width: context.w(8)),
                Expanded(
                  child: Text(
                    field.label,
                    style: CustomFonts.interPurple14w600,
                  ),
                ),
              ],
            ),
            if (field.helpText != null && field.helpText!.isNotEmpty) ...[
              SizedBox(height: context.h(8)),
              Text(
                field.helpText!,
                style: CustomFonts.interDarkGrey13w400.copyWith(height: 1.45),
              ),
            ],
            if (!isReadOnly || field.isRequired) ...[
              SizedBox(height: context.h(10)),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: CustomColors.purple,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'I have read, understood, and agree to the above legal & risk disclosures.',
                    style: CustomFonts.interDarkGrey13w600,
                  ),
                  value: isAccepted,
                  onChanged: isReadOnly ? null : (val) => onChanged(val ?? false),
                ),
              ),
            ],
            if (errorText != null)
              Padding(
                padding: EdgeInsets.only(left: context.w(8)),
                child: Text(errorText, style: CustomFonts.interRed12w400),
              ),
          ],
        ),
      ),
    );
  }

  static Widget _buildInitialsField(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.label + (field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                  SizedBox(height: context.h(2)),
                  Text(
                    'Signer: ${field.signerRole.label}',
                    style: CustomFonts.interGrey12w400,
                  ),
                ],
              ),
            ),
            SizedBox(width: context.w(12)),
            SizedBox(
              width: context.w(110),
              child: TextFormField(
                key: ValueKey('initials_${field.id}'),
                initialValue: value?.toString() ?? '',
                readOnly: isReadOnly,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: CustomFonts.interPurple14w600,
                decoration: InputDecoration(
                  hintText: 'Initials',
                  hintStyle: CustomFonts.interGrey13w400,
                  counterText: '',
                  errorText: errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.r(10)),
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildSignaturePad(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText, {
    FormContextHolder? formContext,
  }) {
    final signerDesignation = field.signerRole.isAutoSignedByDefault
        ? SkinSyncDefaultAdminSigner.resolveSignatureTitle(
            fieldKey: field.effectiveFieldKey,
            defaultValue: field.defaultValue,
            placeholder: field.placeholder,
            formContext: formContext,
          )
        : null;
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: SkinSyncSignaturePadField(
        field: field,
        value: value,
        onChanged: onChanged,
        isReadOnly: isReadOnly,
        errorText: errorText,
        signerDesignation: signerDesignation,
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
      ),
    );
  }

  static Widget _buildPhotoUploadWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final hasFile = value != null && value.toString().trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InputDecorator(
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
        child: InkWell(
          borderRadius: BorderRadius.circular(context.r(10)),
          onTap: isReadOnly
              ? null
              : () => onChanged('clinical_attachment_${field.id}.jpg'),
          child: Container(
            height: context.h(96),
            width: double.infinity,
            decoration: BoxDecoration(
              color: CustomColors.lightBlue.withValues(alpha: 0.55),
              border: Border.all(
                color: CustomColors.blue.withValues(alpha: 0.4),
              ),
              borderRadius: BorderRadius.circular(context.r(10)),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasFile
                        ? Icons.check_circle_rounded
                        : Icons.add_a_photo_rounded,
                    color: hasFile ? CustomColors.green : CustomColors.blue,
                    size: context.sp(26),
                  ),
                  SizedBox(height: context.h(6)),
                  Text(
                    hasFile
                        ? value.toString()
                        : 'Tap to upload photo or Government ID',
                    style: CustomFonts.interDarkGrey12w500,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildCatalogSelectorWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
    String entityName,
    IconData icon,
  ) {
    final cfg = field.catalogConfig ?? const CatalogWidgetConfig();
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: CustomColors.purple, size: context.sp(18)),
                SizedBox(width: context.w(8)),
                Expanded(
                  child: Text(
                    field.label + (field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(8),
                    vertical: context.h(3),
                  ),
                  decoration: BoxDecoration(
                    color: CustomColors.lightPurple,
                    borderRadius: BorderRadius.circular(CustomColors.radiusPill),
                  ),
                  child: Text(
                    cfg.dataSource.label,
                    style: CustomFonts.interPurple10w700,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.h(8)),
            Text(
              'Selected $entityName: ${value ?? 'None'}',
              style: CustomFonts.interGrey13w400,
            ),
            if (!isReadOnly) ...[
              SizedBox(height: context.h(10)),
              CustomButton(
                text: 'Select $entityName',
                height: context.h(40),
                borderRadius: context.r(10),
                isBorder: true,
                borderColor: CustomColors.purple.withValues(alpha: 0.4),
                textColor: CustomColors.purple,
                icon: Icons.search_rounded,
                showShadow: false,
                onPressed: () =>
                    onChanged('Sample $entityName (Catalog Linked)'),
              ),
            ],
            if (errorText != null) ...[
              SizedBox(height: context.h(6)),
              Text(errorText, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _buildPricingSummaryWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final cfg = field.catalogConfig ?? const CatalogWidgetConfig();
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: Container(
        padding: EdgeInsets.all(context.w(14)),
        decoration: BoxDecoration(
          gradient: CustomColors.purpleBlueGradient,
          borderRadius: BorderRadius.circular(context.r(14)),
          border: Border.all(
            color: CustomColors.purple.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    field.label,
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                Text(
                  cfg.pricingSource.label,
                  style: CustomFonts.interGrey12w400,
                ),
              ],
            ),
            Divider(height: context.h(16), color: CustomColors.divider),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Subtotal:', style: CustomFonts.interGrey13w400),
                Text(
                  '${cfg.currency} 45,000',
                  style: CustomFonts.interDarkGrey14w600,
                ),
              ],
            ),
            SizedBox(height: context.h(4)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tax (${cfg.taxPercentage.toStringAsFixed(0)}%):',
                  style: CustomFonts.interGrey13w400,
                ),
                Text(
                  '${cfg.currency} 0',
                  style: CustomFonts.interDarkGrey14w500,
                ),
              ],
            ),
            Divider(height: context.h(16), color: CustomColors.divider),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Amount:', style: CustomFonts.interDarkGrey14w600),
                Text(
                  '${cfg.currency} 45,000',
                  style: CustomFonts.interPurple14w600,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<DataTableRowSpec> _resolveStructuredTableRows(
    DataTableConfig cfg,
    FormContextHolder? formContext, {
    dynamic submittedValue,
  }) {
    final summaryRows = cfg.rows.where((r) => r.isSummary).toList();
    final templateDataRows = cfg.rows.where((r) => !r.isSummary).toList();

    List<DataTableRowSpec> resolvedDataRows = templateDataRows;
    if (submittedValue is List && submittedValue.isNotEmpty) {
      final submittedMapped = <DataTableRowSpec>[];
      for (var idx = 0; idx < submittedValue.length; idx++) {
        final item = submittedValue[idx];
        if (item is Map) {
          final cells = cfg.columns.map((col) {
            final v = item[col.key];
            return v != null ? v.toString().trim() : '';
          }).toList();
          if (cells.any((c) => c.isNotEmpty)) {
            submittedMapped.add(
              DataTableRowSpec(id: 'sub_${idx + 1}', cells: cells),
            );
          }
        }
      }
      if (submittedMapped.isNotEmpty) {
        resolvedDataRows = submittedMapped;
      }
    } else {
      final srcKey = cfg.dynamicRowsSourceKey?.trim();
      if (srcKey != null && srcKey.isNotEmpty && formContext != null) {
        final raw = formContext.resolveValue(srcKey);
        if (raw is List && raw.isNotEmpty) {
          final mapped = <DataTableRowSpec>[];
          for (var idx = 0; idx < raw.length; idx++) {
            final item = raw[idx];
            if (item is Map) {
              final cells = cfg.columns.map((col) {
                final v = item[col.key];
                if (v != null && v.toString().trim().isNotEmpty) {
                  return v.toString();
                }
                return '';
              }).toList();
              mapped.add(DataTableRowSpec(id: 'dyn_${idx + 1}', cells: cells));
            }
          }
          if (mapped.isNotEmpty) {
            resolvedDataRows = mapped;
          }
        }
      }
    }

    return <DataTableRowSpec>[...resolvedDataRows, ...summaryRows];
  }

  static TextAlign _tableCellTextAlign(String align) {
    switch (align.toLowerCase()) {
      case 'right':
        return TextAlign.right;
      case 'center':
        return TextAlign.center;
      default:
        return TextAlign.left;
    }
  }

  static Widget _buildDynamicTableWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
    FormContextHolder? formContext,
  ) {
    final tableCfg = field.tableConfig;
    if (tableCfg != null && tableCfg.columns.isNotEmpty) {
      if (tableCfg.allowUserEditing && !isReadOnly) {
        return _EditableStructuredDataTable(
          key: ValueKey('editable_table_${field.id}'),
          field: field,
          config: tableCfg,
          value: value,
          onChanged: onChanged,
          errorText: errorText,
          formContext: formContext,
        );
      }

      final rows = _resolveStructuredTableRows(
        tableCfg,
        formContext,
        submittedValue: value,
      );
      final resolvedTitle = _resolveTemplate(field.label, formContext).trim();
      final resolvedHelp = _resolveTemplate(
        field.helpText ?? '',
        formContext,
      ).trim();

      return Padding(
        padding: EdgeInsets.only(bottom: context.h(16)),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: CustomColors.white,
            borderRadius: BorderRadius.circular(context.r(12)),
            border: Border.all(color: CustomColors.divider),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(context.r(11)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (resolvedTitle.isNotEmpty || resolvedHelp.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      context.w(12),
                      context.h(10),
                      context.w(12),
                      context.h(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (resolvedTitle.isNotEmpty)
                          Text(
                            resolvedTitle,
                            style: CustomFonts.interDarkGrey14w600,
                          ),
                        if (resolvedHelp.isNotEmpty) ...<Widget>[
                          SizedBox(height: context.h(3)),
                          Text(resolvedHelp, style: CustomFonts.interGrey12w400),
                        ],
                      ],
                    ),
                  ),
                if (tableCfg.showHeaderRow)
                  Container(
                    width: double.infinity,
                    color: CustomColors.lightPurple,
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(12),
                      vertical: context.h(9),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: tableCfg.columns.map((col) {
                        return Expanded(
                          flex: col.flex > 0 ? col.flex : 1,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.w(4),
                            ),
                            child: Text(
                              _resolveTemplate(col.header, formContext),
                              textAlign: _tableCellTextAlign(col.align),
                              style: CustomFonts.interDarkGrey12w600.copyWith(
                                color: CustomColors.navy,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                if (rows.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(context.w(12)),
                    child: Text(
                      _resolveTemplate(tableCfg.emptyMessage, formContext),
                      style: CustomFonts.interGrey12w400,
                    ),
                  )
                else
                  ...rows.asMap().entries.map((entry) {
                    final row = entry.value;
                    final bgColor = row.isHighlighted
                        ? CustomColors.lightPurple.withValues(alpha: 0.45)
                        : row.isSummary
                        ? CustomColors.offWhite
                        : CustomColors.white;

                    return Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: bgColor,
                        border: const Border(
                          top: BorderSide(color: CustomColors.divider, width: 0.8),
                        ),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: context.w(12),
                        vertical: context.h(9),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: tableCfg.columns.asMap().entries.map((cEntry) {
                          final cIdx = cEntry.key;
                          final col = cEntry.value;
                          final rawCell = cIdx < row.cells.length
                              ? row.cells[cIdx]
                              : '';
                          final resolvedCell = _resolveTemplate(
                            rawCell,
                            formContext,
                          );
                          return Expanded(
                            flex: col.flex > 0 ? col.flex : 1,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: context.w(4),
                              ),
                              child: Text(
                                resolvedCell,
                                textAlign: _tableCellTextAlign(col.align),
                                style: (row.isSummary || row.isHighlighted)
                                    ? CustomFonts.interDarkGrey13w600
                                    : CustomFonts.interDarkGrey13w400,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      );
    }

    final records = value is List ? value : const <dynamic>[];
    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(field.label, style: CustomFonts.interDarkGrey14w600),
            SizedBox(height: context.h(6)),
            Text(
              'Configured Records (${records.length} items)',
              style: CustomFonts.interGrey12w400,
            ),
            if (!isReadOnly) ...[
              SizedBox(height: context.h(10)),
              CustomButton(
                text: 'Add Record Entry',
                height: context.h(38),
                borderRadius: context.r(10),
                backgroundColor: CustomColors.navy,
                icon: Icons.add_rounded,
                showShadow: false,
                onPressed: () {
                  onChanged([...records, 'Entry ${records.length + 1}']);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _resolveTemplate(
    String template,
    FormContextHolder? formContext,
  ) {
    if (template.isEmpty) return '';
    if (formContext != null) {
      return FormsBindingResolver.parseTemplateString(template, formContext);
    }
    return FormTemplateParser.parse(template);
  }

  static Widget _buildPaymentAuthorizationWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    FormContextHolder? formContext,
  ) {
    final cfg = field.paymentAuthConfig ?? const PaymentAuthorizationConfig();
    final contextModeRaw = formContext?.resolveValue(
      'payment.authorization_mode',
    );
    final effectiveMode =
        contextModeRaw != null && contextModeRaw.toString().trim().isNotEmpty
            ? PaymentAuthorizationMode.fromString(contextModeRaw.toString())
            : cfg.mode;
    final isHoldMode = effectiveMode == PaymentAuthorizationMode.hold;

    final rawContextItems = formContext?.paymentData['line_items'];
    final items = rawContextItems is List
        ? rawContextItems
              .whereType<Map<String, dynamic>>()
              .map(PaymentAuthorizationLineItem.fromJson)
              .toList()
        : cfg.lineItems;

    final depositAmount = _resolveTemplate(
      cfg.depositCreditAmount,
      formContext,
    );
    final chargeAmount = _resolveTemplate(
      cfg.confirmedChargeAmount,
      formContext,
    );
    final maxHoldAmount = _resolveTemplate(cfg.maxHoldAmount, formContext);
    final paymentMethod = _resolveTemplate(
      cfg.paymentMethodTemplate,
      formContext,
    );
    final paymentTiming = _resolveTemplate(
      cfg.paymentTimingTemplate,
      formContext,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: Container(
        decoration: BoxDecoration(
          color: CustomColors.white,
          borderRadius: BorderRadius.circular(context.r(14)),
          border: Border.all(
            color: isHoldMode
                ? CustomColors.blue.withValues(alpha: 0.45)
                : CustomColors.purple.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.w(14),
                vertical: context.h(10),
              ),
              decoration: BoxDecoration(
                color: isHoldMode
                    ? CustomColors.lightBlue.withValues(alpha: 0.55)
                    : CustomColors.lightPurple.withValues(alpha: 0.7),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(context.r(13)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isHoldMode
                        ? Icons.lock_clock_outlined
                        : Icons.receipt_long_rounded,
                    size: context.sp(18),
                    color: isHoldMode ? CustomColors.blue : CustomColors.purple,
                  ),
                  SizedBox(width: context.w(8)),
                  Expanded(
                    child: Text(
                      field.label,
                      style: CustomFonts.interDarkGrey14w600,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(3),
                    ),
                    decoration: BoxDecoration(
                      color: CustomColors.white,
                      borderRadius: BorderRadius.circular(
                        CustomColors.radiusPill,
                      ),
                    ),
                    child: Text(
                      isHoldMode ? 'Authorization Hold' : 'Direct Charge',
                      style: isHoldMode
                          ? CustomFonts.interDarkGrey12w600.copyWith(
                              color: CustomColors.blue,
                            )
                          : CustomFonts.interPurple10w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(context.w(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 3-Column Header
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(6),
                    ),
                    decoration: BoxDecoration(
                      color: CustomColors.offWhite,
                      borderRadius: BorderRadius.circular(context.r(6)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text(
                            cfg.itemColumnHeader,
                            style: CustomFonts.interDarkGrey12w600,
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            cfg.calculationColumnHeader,
                            style: CustomFonts.interDarkGrey12w600,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            cfg.amountColumnHeader,
                            style: CustomFonts.interDarkGrey12w600,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: context.h(6)),
                  if (items.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.w(8),
                        vertical: context.h(8),
                      ),
                      child: Text(
                        'Itemized line items will be populated from the active appointment or clinic configuration.',
                        style: CustomFonts.interGrey12w400,
                      ),
                    )
                  else
                    ...items.map((item) {
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.w(8),
                          vertical: context.h(7),
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: CustomColors.divider),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                _resolveTemplate(item.label, formContext),
                                style: CustomFonts.interDarkGrey13w500,
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                _resolveTemplate(item.calculation, formContext),
                                style: CustomFonts.interGrey12w400,
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                _resolveTemplate(item.amount, formContext),
                                style: CustomFonts.interDarkGrey13w600,
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  if (cfg.showDepositCreditRow)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.w(8),
                        vertical: context.h(7),
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: CustomColors.divider),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Text(
                              _resolveTemplate(
                                cfg.depositCreditLabel,
                                formContext,
                              ),
                              style: CustomFonts.interDarkGrey13w400,
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              _resolveTemplate(
                                cfg.depositCreditNote,
                                formContext,
                              ),
                              style: CustomFonts.interGrey12w400,
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              depositAmount,
                              style: CustomFonts.interDarkGrey13w500,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Summary Row: strictly mode-aware (NEVER show charge language in hold mode)
                  Container(
                    margin: EdgeInsets.only(top: context.h(6)),
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(8),
                    ),
                    decoration: BoxDecoration(
                      color: isHoldMode
                          ? CustomColors.lightBlue.withValues(alpha: 0.4)
                          : CustomColors.lightPurple.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(context.r(8)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text(
                            isHoldMode
                                ? _resolveTemplate(
                                    cfg.maxHoldLabel,
                                    formContext,
                                  )
                                : _resolveTemplate(
                                    cfg.confirmedChargeLabel,
                                    formContext,
                                  ),
                            style: CustomFonts.interDarkGrey13w600,
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            isHoldMode
                                ? 'Temporary authorization hold'
                                : _resolveTemplate(
                                    cfg.confirmedChargeTimingNote,
                                    formContext,
                                  ),
                            style: CustomFonts.interGrey12w500,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            isHoldMode ? maxHoldAmount : chargeAmount,
                            style: CustomFonts.interPurple14w600.copyWith(
                              color: isHoldMode
                                  ? CustomColors.blue
                                  : CustomColors.purple,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isHoldMode) ...[
                    SizedBox(height: context.h(10)),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(context.w(10)),
                      decoration: BoxDecoration(
                        color: CustomColors.offWhite,
                        borderRadius: BorderRadius.circular(context.r(8)),
                        border: Border.all(
                          color: CustomColors.blue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Actual Charge Calculation: ${_resolveTemplate(cfg.actualChargeCalculationText, formContext)}',
                            style: CustomFonts.interDarkGrey12w400,
                          ),
                          SizedBox(height: context.h(4)),
                          Text(
                            'Capture Timing: ${_resolveTemplate(cfg.captureTimingText, formContext)}',
                            style: CustomFonts.interDarkGrey12w400,
                          ),
                          SizedBox(height: context.h(4)),
                          Text(
                            'Hold Release: ${_resolveTemplate(cfg.releaseExplanationText, formContext)}',
                            style: CustomFonts.interDarkGrey12w400,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (cfg.showPaymentMethod ||
                      (!isHoldMode && cfg.showPaymentTiming)) ...[
                    SizedBox(height: context.h(10)),
                    if (cfg.showPaymentMethod)
                      Padding(
                        padding: EdgeInsets.only(bottom: context.h(4)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${cfg.paymentMethodLabel}: ',
                              style: CustomFonts.interDarkGrey13w600,
                            ),
                            Expanded(
                              child: Text(
                                paymentMethod,
                                style: CustomFonts.interDarkGrey13w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!isHoldMode && cfg.showPaymentTiming)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${cfg.paymentTimingLabel}: ',
                            style: CustomFonts.interDarkGrey13w600,
                          ),
                          Expanded(
                            child: Text(
                              paymentTiming,
                              style: CustomFonts.interDarkGrey13w400,
                            ),
                          ),
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildPolicyDisclosureWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
    FormContextHolder? formContext,
  ) {
    final cfg = field.policyConfig ?? const PolicyDisclosureConfig();
    final rawLivePolicy = formContext?.resolveValue(cfg.policySourceKey);
    final livePolicy = rawLivePolicy?.toString().trim() ?? '';
    final fallbackPolicy = cfg.fallbackPolicyText.trim().isNotEmpty
        ? _resolveTemplate(cfg.fallbackPolicyText, formContext)
        : '';
    final resolvedPolicy = livePolicy.isNotEmpty ? livePolicy : fallbackPolicy;

    final rawLiveVersion = cfg.policyVersionSourceKey.isNotEmpty
        ? formContext?.resolveValue(cfg.policyVersionSourceKey)
        : null;
    final resolvedVersion =
        (rawLiveVersion != null && rawLiveVersion.toString().trim().isNotEmpty)
            ? rawLiveVersion.toString().trim()
            : cfg.policyVersionLabel.trim();

    final isEmpty = resolvedPolicy.isEmpty;
    final isAcked =
        value == true ||
        value?.toString().toLowerCase() == 'true' ||
        (value is Map && value['acknowledged'] == true);

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: Container(
        padding: EdgeInsets.all(context.w(14)),
        decoration: BoxDecoration(
          color: isEmpty && cfg.warnWhenEmpty
              ? const Color(0xFFFFFBEB)
              : CustomColors.ivory,
          borderRadius: BorderRadius.circular(context.r(12)),
          border: Border.all(
            color: isEmpty && cfg.warnWhenEmpty
                ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
                : CustomColors.divider,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isEmpty && cfg.warnWhenEmpty
                      ? Icons.warning_amber_rounded
                      : Icons.policy_outlined,
                  size: context.sp(18),
                  color: isEmpty && cfg.warnWhenEmpty
                      ? const Color(0xFFD97706)
                      : CustomColors.purple,
                ),
                SizedBox(width: context.w(8)),
                Expanded(
                  child: Text(
                    field.label,
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                if (cfg.showVersionBadge && resolvedVersion.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(3),
                    ),
                    decoration: BoxDecoration(
                      color: CustomColors.lightPurple,
                      borderRadius: BorderRadius.circular(
                        CustomColors.radiusPill,
                      ),
                    ),
                    child: Text(
                      resolvedVersion,
                      style: CustomFonts.interPurple10w700,
                    ),
                  ),
              ],
            ),
            SizedBox(height: context.h(8)),
            Text(
              isEmpty ? cfg.emptyPolicyNotice : resolvedPolicy,
              style: isEmpty
                  ? CustomFonts.interGrey13w400.copyWith(
                      fontStyle: FontStyle.italic,
                    )
                  : CustomFonts.interDarkGrey13w400.copyWith(height: 1.45),
            ),
            if (cfg.requireAcknowledgment) ...[
              SizedBox(height: context.h(8)),
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: CustomColors.purple,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    _resolveTemplate(cfg.acknowledgmentLabel, formContext) +
                        (field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey13w500,
                  ),
                  value: isAcked,
                  onChanged: isReadOnly
                      ? null
                      : (checked) {
                          final nextChecked = checked ?? false;
                          onChanged(<String, dynamic>{
                            'acknowledged': nextChecked,
                            'policy_source_key': cfg.policySourceKey,
                            'policy_version': resolvedVersion,
                            'policy_text': resolvedPolicy,
                            'acknowledged_at': nextChecked
                                ? DateTime.now().toIso8601String()
                                : null,
                          });
                        },
                ),
              ),
            ],
            if (errorText != null) ...[
              SizedBox(height: context.h(4)),
              Text(errorText, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _buildAttestationCheckboxesWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
    FormContextHolder? formContext,
  ) {
    final cfg = field.attestationConfig ?? const AttestationCheckboxesConfig();
    final statements = field.options
        .map((opt) => _resolveTemplate(opt, formContext))
        .toList();

    final checkedByIndex = <int, bool>{};
    final timestampByIndex = <int, String?>{};

    if (value is List) {
      if (value.isNotEmpty && value.every((e) => e is Map)) {
        for (var idx = 0; idx < value.length; idx++) {
          final entry = value[idx] as Map;
          final entryIndex = (entry['index'] as num?)?.toInt() ?? idx;
          checkedByIndex[entryIndex] = entry['checked'] == true;
          timestampByIndex[entryIndex] = entry['checked_at']?.toString();
        }
      } else {
        final selectedSet = value.map((e) => e.toString()).toSet();
        for (var i = 0; i < statements.length; i++) {
          if (selectedSet.contains(statements[i]) ||
              selectedSet.contains(field.options[i])) {
            checkedByIndex[i] = true;
          }
        }
      }
    } else if (value is Map) {
      for (var i = 0; i < statements.length; i++) {
        final v = value[statements[i]] ?? value[i.toString()];
        if (v == true) checkedByIndex[i] = true;
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        padding: EdgeInsets.all(context.w(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    field.label + (field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                if (cfg.requireAll)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(2),
                    ),
                    decoration: BoxDecoration(
                      color: CustomColors.lightPurple,
                      borderRadius: BorderRadius.circular(
                        CustomColors.radiusPill,
                      ),
                    ),
                    child: Text(
                      'All Required',
                      style: CustomFonts.interPurple10w700,
                    ),
                  ),
              ],
            ),
            if (field.helpText != null && field.helpText!.isNotEmpty) ...[
              SizedBox(height: context.h(4)),
              Text(field.helpText!, style: CustomFonts.interGrey12w400),
            ],
            SizedBox(height: context.h(8)),
            if (statements.isEmpty)
              Text(
                'No attestation statements configured.',
                style: CustomFonts.interGrey12w400,
              )
            else
              Material(
                type: MaterialType.transparency,
                child: Column(
                  children: statements.asMap().entries.map((entry) {
                    final i = entry.key;
                    final statement = entry.value;
                    final isChecked = checkedByIndex[i] ?? false;
                    final checkedAt = timestampByIndex[i];

                    return CheckboxListTile(
                      key: ValueKey('attestation_${field.id}_$i'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: CustomColors.purple,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        statement,
                        style: CustomFonts.interDarkGrey13w500.copyWith(
                          height: 1.35,
                        ),
                      ),
                      subtitle:
                          cfg.captureTimestampEvidence &&
                              isChecked &&
                              checkedAt != null &&
                              checkedAt.isNotEmpty
                          ? Text(
                              'Checked at $checkedAt',
                              style: CustomFonts.interGrey12w400,
                            )
                          : null,
                      value: isChecked,
                      onChanged: isReadOnly
                          ? null
                          : (nextVal) {
                              final updatedChecked = Map<int, bool>.from(
                                checkedByIndex,
                              );
                              final updatedTimestamps = Map<int, String?>.from(
                                timestampByIndex,
                              );
                              updatedChecked[i] = nextVal ?? false;
                              updatedTimestamps[i] = (nextVal ?? false)
                                  ? DateTime.now().toIso8601String()
                                  : null;

                              if (cfg.captureTimestampEvidence) {
                                final evidence = List<Map<String, dynamic>>.generate(
                                  statements.length,
                                  (idx) => <String, dynamic>{
                                    'index': idx,
                                    'statement': statements[idx],
                                    'checked': updatedChecked[idx] ?? false,
                                    'checked_at': updatedTimestamps[idx],
                                    'tag': cfg.evidenceTag,
                                  },
                                );
                                onChanged(evidence);
                              } else {
                                final selectedList = <String>[];
                                for (var idx = 0; idx < statements.length; idx++) {
                                  if (updatedChecked[idx] == true) {
                                    selectedList.add(statements[idx]);
                                  }
                                }
                                onChanged(selectedList);
                              }
                            },
                    );
                  }).toList(),
                ),
              ),
            if (errorText != null) ...[
              SizedBox(height: context.h(6)),
              Text(errorText, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }
}

class _DocumentAccessCheckField extends StatefulWidget {
  const _DocumentAccessCheckField({
    required this.field,
    required this.value,
    required this.onChanged,
    required this.isReadOnly,
    required this.errorText,
    required this.formContext,
    required this.onOpenSamplePdf,
  });

  final FormDynamicFieldModel field;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final bool isReadOnly;
  final String? errorText;
  final FormContextHolder? formContext;
  final Future<bool> Function(FormDynamicFieldModel field, String? samplePdfUrl)?
  onOpenSamplePdf;

  @override
  State<_DocumentAccessCheckField> createState() =>
      _DocumentAccessCheckFieldState();
}

class _DocumentAccessCheckFieldState extends State<_DocumentAccessCheckField> {
  bool _isOpening = false;
  bool _showFailureFallback = false;

  DocumentAccessCheckConfig get _cfg =>
      widget.field.accessCheckConfig ?? const DocumentAccessCheckConfig();

  Map<String, dynamic> get _currentMap =>
      widget.value is Map ? Map<String, dynamic>.from(widget.value as Map) : <String, dynamic>{};

  bool get _isOpened => _currentMap['opened'] == true;

  bool get _isConfirmed =>
      widget.value == true ||
      widget.value?.toString().toLowerCase() == 'true' ||
      _currentMap['confirmed'] == true;

  String? get _resolvedSampleUrl {
    final key = _cfg.samplePdfUrlKey.trim();
    if (key.isEmpty || widget.formContext == null) return null;
    final resolved = widget.formContext!.resolveValue(key)?.toString().trim();
    if (resolved == null || resolved.isEmpty) return null;
    return resolved;
  }

  Future<void> _handleOpenSamplePdf() async {
    if (_isOpening || widget.isReadOnly) return;
    setState(() => _isOpening = true);
    final url = _resolvedSampleUrl;
    var openedOk = false;

    try {
      if (widget.onOpenSamplePdf != null) {
        openedOk = await widget.onOpenSamplePdf!(widget.field, url);
      } else {
        final sampleTitle = FormWidgetRendererDispatcher._resolveTemplate(
          _cfg.sampleDocumentTitle,
          widget.formContext,
        );
        final sampleBody = FormWidgetRendererDispatcher._resolveTemplate(
          _cfg.sampleDocumentBody,
          widget.formContext,
        );
        final bytes = await MedSpaPdfGenerator.generateSampleAccessPdf(
          formContext: widget.formContext ?? const FormContextHolder(),
          title: sampleTitle,
          body: sampleBody,
        );
        if (!mounted) return;
        final dialogResult = await showDialog<bool>(
          context: context,
          builder: (dialogCtx) => AlertDialog(
            title: Row(
              children: <Widget>[
                const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: CustomColors.purple,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    sampleTitle,
                    style: CustomFonts.interDarkGrey16w600,
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: CustomColors.lightPurple,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Verified PDF document (${bytes.length} bytes)',
                      style: CustomFonts.interPurple12w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(sampleBody, style: CustomFonts.interDarkGrey13w400),
                  if (url != null && url.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      'Source: $url',
                      style: CustomFonts.interGrey12w400,
                    ),
                  ],
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: const Text('Could not read'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: CustomColors.navy,
                  foregroundColor: CustomColors.white,
                ),
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: const Text('Close sample PDF'),
              ),
            ],
          ),
        );
        openedOk = dialogResult ?? true;
      }
    } catch (_) {
      openedOk = false;
    }

    if (!mounted) return;
    setState(() {
      _isOpening = false;
      _showFailureFallback = !openedOk;
    });

    final next = Map<String, dynamic>.from(_currentMap);
    next['opened'] = openedOk;
    if (openedOk) {
      next['opened_at'] = _cfg.captureTimestampEvidence
          ? DateTime.now().toUtc().toIso8601String()
          : null;
      next['failed'] = false;
    } else {
      next['confirmed'] = false;
      next['confirmed_at'] = null;
      next['failed'] = true;
    }
    if (url != null) {
      next['sample_pdf_url'] = url;
    }
    widget.onChanged(next);
  }

  void _handleToggleConfirmed(bool? checked) {
    if (widget.isReadOnly) return;
    if (_cfg.requireOpenBeforeConfirm && !_isOpened) return;
    final nextChecked = checked ?? false;
    final next = Map<String, dynamic>.from(_currentMap);
    next['opened'] = _isOpened;
    next['confirmed'] = nextChecked;
    next['confirmed_at'] = (nextChecked && _cfg.captureTimestampEvidence)
        ? DateTime.now().toUtc().toIso8601String()
        : null;
    if (_resolvedSampleUrl != null) {
      next['sample_pdf_url'] = _resolvedSampleUrl;
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final cfg = _cfg;
    final resolvedActionLabel = FormWidgetRendererDispatcher._resolveTemplate(
      cfg.actionButtonLabel,
      widget.formContext,
    );
    final resolvedConfirmLabel = FormWidgetRendererDispatcher._resolveTemplate(
      cfg.confirmationLabel,
      widget.formContext,
    );
    final resolvedFailureText = FormWidgetRendererDispatcher._resolveTemplate(
      cfg.failureHelpText,
      widget.formContext,
    );
    final canConfirm =
        !widget.isReadOnly && (!cfg.requireOpenBeforeConfirm || _isOpened);

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: BorderedContainerWidget(
        padding: EdgeInsets.all(context.w(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.picture_as_pdf_outlined,
                  size: context.sp(18),
                  color: CustomColors.purple,
                ),
                SizedBox(width: context.w(8)),
                Expanded(
                  child: Text(
                    widget.field.label + (widget.field.isRequired ? ' *' : ''),
                    style: CustomFonts.interDarkGrey14w600,
                  ),
                ),
                if (_isOpened)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(8),
                      vertical: context.h(3),
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(
                        CustomColors.radiusPill,
                      ),
                    ),
                    child: Text(
                      'Sample Opened',
                      style: CustomFonts.interDarkGrey12w600.copyWith(
                        color: const Color(0xFF047857),
                      ),
                    ),
                  ),
              ],
            ),
            if (widget.field.helpText != null &&
                widget.field.helpText!.trim().isNotEmpty) ...<Widget>[
              SizedBox(height: context.h(6)),
              Text(widget.field.helpText!, style: CustomFonts.interGrey12w400),
            ],
            if (!widget.isReadOnly) ...<Widget>[
              SizedBox(height: context.h(10)),
              CustomButton(
                key: ValueKey('open_sample_pdf_${widget.field.id}'),
                text: _isOpening ? 'Opening sample PDF...' : resolvedActionLabel,
                height: context.h(42),
                borderRadius: context.r(10),
                isBorder: true,
                borderColor: CustomColors.purple.withValues(alpha: 0.45),
                textColor: CustomColors.purple,
                icon: Icons.open_in_new_rounded,
                showShadow: false,
                onPressed: _isOpening ? () {} : _handleOpenSamplePdf,
              ),
            ],
            SizedBox(height: context.h(8)),
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: ValueKey('confirm_sample_pdf_${widget.field.id}'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: CustomColors.purple,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  resolvedConfirmLabel + (widget.field.isRequired ? ' *' : ''),
                  style: CustomFonts.interDarkGrey13w500.copyWith(
                    color: canConfirm || widget.isReadOnly
                        ? null
                        : CustomColors.grey,
                  ),
                ),
                subtitle: (!widget.isReadOnly &&
                        cfg.requireOpenBeforeConfirm &&
                        !_isOpened)
                    ? Text(
                        'Open the sample PDF above first to confirm readability.',
                        style: CustomFonts.interGrey12w400,
                      )
                    : (_isConfirmed &&
                            _currentMap['confirmed_at'] != null &&
                            _currentMap['confirmed_at'].toString().isNotEmpty)
                        ? Text(
                            'Confirmed at ${_currentMap['confirmed_at']}',
                            style: CustomFonts.interGrey12w400,
                          )
                        : null,
                value: _isConfirmed,
                onChanged: canConfirm ? _handleToggleConfirmed : null,
              ),
            ),
            if (!widget.isReadOnly)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: ValueKey('trouble_sample_pdf_${widget.field.id}'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(
                    () => _showFailureFallback = !_showFailureFallback,
                  ),
                  child: Text(
                    cfg.troubleActionLabel,
                    style: CustomFonts.interPurple12w600,
                  ),
                ),
              ),
            if (_showFailureFallback || _currentMap['failed'] == true) ...<Widget>[
              SizedBox(height: context.h(6)),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(context.w(10)),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(context.r(8)),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  resolvedFailureText,
                  style: CustomFonts.interDarkGrey12w400.copyWith(height: 1.4),
                ),
              ),
            ],
            if (widget.errorText != null) ...<Widget>[
              SizedBox(height: context.h(6)),
              Text(widget.errorText!, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditableStructuredDataTable extends StatefulWidget {
  const _EditableStructuredDataTable({
    super.key,
    required this.field,
    required this.config,
    required this.value,
    required this.onChanged,
    required this.errorText,
    required this.formContext,
  });

  final FormDynamicFieldModel field;
  final DataTableConfig config;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final String? errorText;
  final FormContextHolder? formContext;

  @override
  State<_EditableStructuredDataTable> createState() =>
      _EditableStructuredDataTableState();
}

class _EditableStructuredDataTableState
    extends State<_EditableStructuredDataTable> {
  late List<Map<String, String>> _rows;
  int _rowGeneration = 0;

  @override
  void initState() {
    super.initState();
    _rows = _extractInitialRows(widget.value);
  }

  @override
  void didUpdateWidget(covariant _EditableStructuredDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.field.id != widget.field.id) {
      _rows = _extractInitialRows(widget.value);
      _rowGeneration++;
    }
  }

  Map<String, String> _emptyRow() => <String, String>{
    for (final col in widget.config.columns) col.key: '',
  };

  List<Map<String, String>> _extractInitialRows(dynamic raw) {
    final parsed = <Map<String, String>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          parsed.add(<String, String>{
            for (final col in widget.config.columns)
              col.key: item[col.key]?.toString() ?? '',
          });
        }
      }
    }
    if (parsed.isEmpty) {
      final initialCount = widget.config.minRows > 0 ? widget.config.minRows : 1;
      for (var i = 0; i < initialCount; i++) {
        parsed.add(_emptyRow());
      }
    }
    return parsed;
  }

  void _emitRows() {
    widget.onChanged(
      _rows.map((r) => Map<String, String>.from(r)).toList(growable: false),
    );
  }

  void _addRow() {
    setState(() {
      _rows.add(_emptyRow());
    });
    _emitRows();
  }

  void _removeRow(int index) {
    final minKeep = widget.config.minRows > 0 ? widget.config.minRows : 1;
    setState(() {
      if (_rows.length <= minKeep) {
        _rows[index] = _emptyRow();
      } else {
        _rows.removeAt(index);
      }
      _rowGeneration++;
    });
    _emitRows();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final resolvedTitle = FormWidgetRendererDispatcher._resolveTemplate(
      widget.field.label,
      widget.formContext,
    ).trim();
    final resolvedHelp = FormWidgetRendererDispatcher._resolveTemplate(
      widget.field.helpText ?? '',
      widget.formContext,
    ).trim();
    final minKeep = cfg.minRows > 0 ? cfg.minRows : 1;

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: CustomColors.white,
          borderRadius: BorderRadius.circular(context.r(12)),
          border: Border.all(
            color: widget.errorText != null
                ? CustomColors.red
                : CustomColors.divider,
          ),
        ),
        padding: EdgeInsets.all(context.w(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (resolvedTitle.isNotEmpty)
              Text(
                resolvedTitle + (widget.field.isRequired ? ' *' : ''),
                style: CustomFonts.interDarkGrey14w600,
              ),
            if (resolvedHelp.isNotEmpty) ...<Widget>[
              SizedBox(height: context.h(4)),
              Text(resolvedHelp, style: CustomFonts.interGrey12w400),
            ],
            SizedBox(height: context.h(10)),
            ..._rows.asMap().entries.map((entry) {
              final rowIdx = entry.key;
              final rowData = entry.value;
              return Container(
                key: ValueKey(
                  '${widget.field.id}_row_${_rowGeneration}_$rowIdx',
                ),
                margin: EdgeInsets.only(bottom: context.h(10)),
                padding: EdgeInsets.all(context.w(10)),
                decoration: BoxDecoration(
                  color: CustomColors.offWhite,
                  borderRadius: BorderRadius.circular(context.r(10)),
                  border: Border.all(color: CustomColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          'Entry ${rowIdx + 1}',
                          style: CustomFonts.interDarkGrey12w600.copyWith(
                            color: CustomColors.navy,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          key: ValueKey(
                            'remove_row_${widget.field.id}_$rowIdx',
                          ),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.w(6),
                              vertical: 0,
                            ),
                            minimumSize: const Size(0, 28),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => _removeRow(rowIdx),
                          icon: Icon(
                            _rows.length <= minKeep
                                ? Icons.backspace_outlined
                                : Icons.delete_outline_rounded,
                            size: 16,
                            color: CustomColors.red,
                          ),
                          label: Text(
                            _rows.length <= minKeep ? 'Clear' : 'Remove',
                            style: CustomFonts.interRed12w400,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: context.h(8)),
                    ...cfg.columns.map((col) {
                      final colHeader =
                          FormWidgetRendererDispatcher._resolveTemplate(
                            col.header,
                            widget.formContext,
                          );
                      final colHint =
                          col.placeholder != null &&
                              col.placeholder!.trim().isNotEmpty
                          ? col.placeholder!
                          : 'Enter $colHeader';
                      return Padding(
                        padding: EdgeInsets.only(bottom: context.h(8)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              colHeader,
                              style: CustomFonts.interDarkGrey12w600,
                            ),
                            SizedBox(height: context.h(4)),
                            TextFormField(
                              key: ValueKey(
                                'cell_${widget.field.id}_${_rowGeneration}_${rowIdx}_${col.key}',
                              ),
                              initialValue: rowData[col.key] ?? '',
                              style: CustomFonts.interDarkGrey13w400,
                              decoration: InputDecoration(
                                hintText: colHint,
                                hintStyle: CustomFonts.interGrey12w400,
                                filled: true,
                                fillColor: CustomColors.white,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: context.w(10),
                                  vertical: context.h(10),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    context.r(8),
                                  ),
                                  borderSide: const BorderSide(
                                    color: CustomColors.divider,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    context.r(8),
                                  ),
                                  borderSide: const BorderSide(
                                    color: CustomColors.divider,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    context.r(8),
                                  ),
                                  borderSide: const BorderSide(
                                    color: CustomColors.purple,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                              onChanged: (val) {
                                _rows[rowIdx][col.key] = val;
                                _emitRows();
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: ValueKey('add_row_${widget.field.id}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CustomColors.purple,
                  side: BorderSide(
                    color: CustomColors.purple.withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(context.r(10)),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(12),
                    vertical: context.h(8),
                  ),
                ),
                onPressed: _addRow,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  cfg.addRowLabel,
                  style: CustomFonts.interPurple12w600,
                ),
              ),
            ),
            if (widget.errorText != null) ...<Widget>[
              SizedBox(height: context.h(6)),
              Text(widget.errorText!, style: CustomFonts.interRed12w400),
            ],
          ],
        ),
      ),
    );
  }
}
