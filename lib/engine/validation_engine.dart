import '../models/form_schema.dart';

class FormsValidationEngine {
  const FormsValidationEngine._();

  static String? validateField(
    FormDynamicFieldModel field,
    dynamic value, {
    bool forceRequired = false,
  }) {
    final isEditableTable =
        field.type == FormDynamicFieldType.dynamicDataTable &&
        field.tableConfig?.allowUserEditing == true &&
        !field.isReadOnly;

    if (field.type.isDisplayOnlyLayout ||
        field.type == FormDynamicFieldType.paymentAuthorizationSummary ||
        (field.type == FormDynamicFieldType.dynamicDataTable &&
            !isEditableTable &&
            (field.tableConfig != null || field.isReadOnly))) {
      return null;
    }

    final isRequired = field.isRequired || forceRequired;

    if (isEditableTable) {
      if (!isRequired) {
        return null;
      }
      final cfg = field.tableConfig!;
      final requiredRows = cfg.minRows > 0 ? cfg.minRows : 1;
      var filledRows = 0;
      if (value is List) {
        for (final item in value) {
          if (item is Map) {
            final hasAnyCell = item.values.any(
              (v) => v != null && v.toString().trim().isNotEmpty,
            );
            if (hasAnyCell) {
              filledRows++;
            }
          } else if (item != null && item.toString().trim().isNotEmpty) {
            filledRows++;
          }
        }
      }
      if (filledRows < requiredRows) {
        return field.validationRules?.customErrorMessage ??
            'Please add at least $requiredRows completed entry in ${field.label}.';
      }
      return null;
    }

    if (field.type == FormDynamicFieldType.policyDisclosureBlock) {
      final requireAck = field.policyConfig?.requireAcknowledgment ?? false;
      if (!requireAck || !isRequired) {
        return null;
      }
      final acked =
          value == true ||
          value?.toString().toLowerCase() == 'true' ||
          (value is Map && value['acknowledged'] == true);
      if (!acked) {
        return field.validationRules?.customErrorMessage ??
            '${field.label} must be acknowledged.';
      }
      return null;
    }

    if (field.type == FormDynamicFieldType.attestationCheckboxes) {
      if (!isRequired) {
        return null;
      }
      final cfg = field.attestationConfig ?? const AttestationCheckboxesConfig();
      final totalOptions = field.options.length;
      var checkedCount = 0;

      if (value is List) {
        if (value.isNotEmpty && value.every((e) => e is Map)) {
          checkedCount = value
              .where((e) => (e as Map)['checked'] == true)
              .length;
        } else {
          checkedCount = value
              .where((e) => e != null && e.toString().trim().isNotEmpty)
              .length;
        }
      } else if (value is Map) {
        checkedCount = value.values.where((v) => v == true).length;
      }

      if (cfg.requireAll) {
        final requiredCount = totalOptions > 0 ? totalOptions : 1;
        if (checkedCount < requiredCount) {
          return field.validationRules?.customErrorMessage ??
              'All statements in ${field.label} must be checked.';
        }
      } else if (checkedCount < 1) {
        return field.validationRules?.customErrorMessage ??
            'Please check at least one statement in ${field.label}.';
      }
      return null;
    }

    if (field.type == FormDynamicFieldType.documentAccessCheck) {
      if (!isRequired) {
        return null;
      }
      final cfg = field.accessCheckConfig ?? const DocumentAccessCheckConfig();
      final opened = value is Map && value['opened'] == true;
      final confirmed =
          value == true ||
          value?.toString().toLowerCase() == 'true' ||
          (value is Map && value['confirmed'] == true);
      if (cfg.requireOpenBeforeConfirm && !opened) {
        return field.validationRules?.customErrorMessage ??
            'Please open the sample PDF first and confirm that you can read it.';
      }
      if (!confirmed) {
        return field.validationRules?.customErrorMessage ??
            'Please confirm that you opened and could read the sample PDF.';
      }
      return null;
    }

    if (isRequired) {
      if (value == null) {
        return field.validationRules?.customErrorMessage ??
            '${field.label} is required.';
      }
      if (value is String && value.trim().isEmpty) {
        return field.validationRules?.customErrorMessage ??
            '${field.label} is required.';
      }
      if (value is List && value.isEmpty) {
        return field.validationRules?.customErrorMessage ??
            '${field.label} is required.';
      }
      if (value is bool &&
          !value &&
          (field.type == FormDynamicFieldType.singleCheckbox ||
              field.type == FormDynamicFieldType.legalClause)) {
        return field.validationRules?.customErrorMessage ??
            '${field.label} must be acknowledged.';
      }
    }

    if (value == null || (value is String && value.trim().isEmpty)) {
      return null;
    }

    // Signatures store base64-encoded PNG data URIs (or legacy stamps), so
    // character-length / numeric / regex text rules must not reject them.
    if (field.type == FormDynamicFieldType.signature) {
      return null;
    }

    final stringVal = value.toString().trim();

    if (field.type == FormDynamicFieldType.email) {
      final emailRegex = RegExp(r'^[\w\-.]+@([\w\-]+\.)+[\w\-]{2,4}$');
      if (!emailRegex.hasMatch(stringVal)) {
        return 'Please enter a valid email address.';
      }
    }

    if (field.type == FormDynamicFieldType.phone) {
      if (stringVal.replaceAll(RegExp(r'\D'), '').length < 7) {
        return 'Please enter a valid phone number.';
      }
    }

    final rules = field.validationRules;
    if (rules == null) return null;

    if (rules.minLength != null && stringVal.length < rules.minLength!) {
      return 'Must be at least ${rules.minLength} characters.';
    }

    if (rules.maxLength != null && stringVal.length > rules.maxLength!) {
      return 'Must be at most ${rules.maxLength} characters.';
    }

    if (rules.min != null || rules.max != null) {
      final numVal = num.tryParse(stringVal);
      if (numVal != null) {
        if (rules.min != null && numVal < rules.min!) {
          return 'Must be at least ${rules.min}.';
        }
        if (rules.max != null && numVal > rules.max!) {
          return 'Must be at most ${rules.max}.';
        }
      }
    }

    if (rules.regex != null && rules.regex!.isNotEmpty) {
      final regExp = RegExp(rules.regex!);
      if (!regExp.hasMatch(stringVal)) {
        return rules.customErrorMessage ?? 'Invalid format for ${field.label}.';
      }
    }

    return null;
  }
}
