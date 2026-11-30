import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_schema.dart';

class FormWidgetRendererDispatcher {
  const FormWidgetRendererDispatcher._();

  static Widget renderField({
    required BuildContext context,
    required FormDynamicFieldModel field,
    required dynamic value,
    required ValueChanged<dynamic> onChanged,
    required bool isReadOnly,
    String? errorText,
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
      hintText: field.placeholder,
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

  static Widget _buildRadioGroup(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
    final options = field.options.isNotEmpty
        ? field.options
        : <String>['Yes', 'No'];

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InputDecorator(
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
        child: RadioGroup<String>(
          groupValue: value?.toString(),
          onChanged: isReadOnly
              ? (_) {}
              : (val) {
                  if (val != null) onChanged(val);
                },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: options.map((opt) {
              return RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: CustomColors.purple,
                title: Text(opt, style: CustomFonts.interDarkGrey14w400),
                value: opt,
              );
            }).toList(),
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
    String? errorText,
  ) {
    final sigStr = value?.toString().trim() ?? '';
    final hasSigned = sigStr.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: context.h(16)),
      child: InputDecorator(
        decoration: _inputDecoration(context, field, isReadOnly, errorText),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: context.h(110),
              width: double.infinity,
              decoration: BoxDecoration(
                color: hasSigned ? CustomColors.lightGreen : CustomColors.offWhite,
                border: Border.all(
                  color: hasSigned ? CustomColors.green : CustomColors.divider,
                ),
                borderRadius: BorderRadius.circular(context.r(10)),
              ),
              child: Center(
                child: hasSigned
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: CustomColors.green,
                            size: context.sp(26),
                          ),
                          SizedBox(height: context.h(6)),
                          Text(
                            sigStr,
                            style: CustomFonts.interDarkGrey13w600,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    : Text(
                        isReadOnly
                            ? 'No Signature Recorded'
                            : 'Tap Capture Signature (${field.signerRole.label})',
                        style: CustomFonts.interGrey13w400,
                      ),
              ),
            ),
            if (!isReadOnly) ...[
              SizedBox(height: context.h(10)),
              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      text: hasSigned ? 'Re-Sign' : 'Capture Signature',
                      height: context.h(40),
                      borderRadius: context.r(10),
                      backgroundColor: CustomColors.purple,
                      icon: Icons.draw_rounded,
                      showShadow: false,
                      onPressed: () {
                        final stamp = DateTime.now()
                            .toIso8601String()
                            .split('.')
                            .first;
                        onChanged('/s/ ${field.signerRole.label} • $stamp');
                      },
                    ),
                  ),
                  if (hasSigned) ...[
                    SizedBox(width: context.w(8)),
                    CustomButton(
                      text: 'Clear',
                      height: context.h(40).clamp(36.0, 48.0).toDouble(),
                      width: context.w(90).clamp(76.0, 120.0).toDouble(),
                      borderRadius: context.r(10),
                      isBorder: true,
                      borderColor: CustomColors.red.withValues(alpha: 0.4),
                      textColor: CustomColors.red,
                      showShadow: false,
                      onPressed: () => onChanged(''),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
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

  static Widget _buildDynamicTableWidget(
    BuildContext context,
    FormDynamicFieldModel field,
    dynamic value,
    ValueChanged<dynamic> onChanged,
    bool isReadOnly,
    String? errorText,
  ) {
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
}
