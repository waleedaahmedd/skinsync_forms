import '../models/form_schema.dart';

class FormsValidationEngine {
  const FormsValidationEngine._();

  static String? validateField(
    FormDynamicFieldModel field,
    dynamic value, {
    bool forceRequired = false,
  }) {
    if (field.type.isDisplayOnlyLayout) {
      return null;
    }

    final isRequired = field.isRequired || forceRequired;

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
