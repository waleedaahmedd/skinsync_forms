import 'dart:convert';
import '../models/form_schema.dart';

/// Parses and serializes [FormDefinitionModel] JSON payloads, supporting both
/// raw JSON files and Markdown specifications containing a fenced ```json``` block.
class FormSchemaJsonImporter {
  const FormSchemaJsonImporter._();

  static String extractJsonPayload(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('JSON content is empty.');
    }

    final fencedMatch = RegExp(
      r'```(?:json)?\s*([\s\S]*?)```',
      caseSensitive: false,
    ).firstMatch(trimmed);

    if (fencedMatch != null) {
      return fencedMatch.group(1)!.trim();
    }

    return trimmed;
  }

  static FormDefinitionModel parse(String rawInput) {
    final payload = extractJsonPayload(rawInput);
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Top-level JSON value must be a FormDefinitionModel object ({ ... }).',
      );
    }
    if (decoded['sections'] is! List) {
      throw const FormatException(
        'Invalid form JSON: missing required "sections" array.',
      );
    }
    return FormDefinitionModel.fromJson(decoded);
  }

  static String toPrettyJson(FormDefinitionModel form) {
    return const JsonEncoder.withIndent('  ').convert(form.toJson());
  }
}

/// Validates a [FormDefinitionModel] against SkinSync cross-app contract rules.
class FormContractValidator {
  const FormContractValidator._();

  static List<String> validate(FormDefinitionModel form) {
    final issues = <String>[];
    if (form.name.trim().isEmpty) {
      issues.add('Form template name is empty.');
    }
    if (form.version.trim().isEmpty) {
      issues.add('Form version number is required (e.g. v1.0).');
    }
    if (form.sections.isEmpty) {
      issues.add('Form must contain at least one section.');
    }
    final dupKeys = form.duplicateFieldKeys;
    if (dupKeys.isNotEmpty) {
      issues.add(
        'Duplicate field keys detected: ${dupKeys.join(", ")}. Every data field must have a unique fieldKey.',
      );
    }
    for (final sec in form.sections) {
      if (sec.title.trim().isEmpty) {
        issues.add('Section "${sec.id}" is missing a title.');
      }
      for (final f in sec.fields) {
        if (f.label.trim().isEmpty && f.type != FormDynamicFieldType.divider) {
          issues.add(
            'Field (${f.effectiveFieldKey}) in "${sec.title}" is missing a label.',
          );
        }
        if (f.type.supportsOptions &&
            !f.type.isCatalogOrFinancialWidget &&
            f.type != FormDynamicFieldType.yesNo &&
            f.options.isEmpty) {
          issues.add(
            'Choice field "${f.label}" (${f.effectiveFieldKey}) has no options configured.',
          );
        }
        if (f.type == FormDynamicFieldType.paymentAuthorizationSummary) {
          final payCfg =
              f.paymentAuthConfig ?? const PaymentAuthorizationConfig();
          if (payCfg.currency.trim().isEmpty) {
            issues.add(
              'Payment Authorization widget "${f.label}" (${f.effectiveFieldKey}) is missing a currency code.',
            );
          }
          if (payCfg.mode == PaymentAuthorizationMode.hold) {
            if (payCfg.maxHoldAmount.trim().isEmpty) {
              issues.add(
                'Hold Mode widget "${f.label}" requires a Maximum Authorization Hold amount/token.',
              );
            }
            if (payCfg.actualChargeCalculationText.trim().isEmpty ||
                payCfg.captureTimingText.trim().isEmpty ||
                payCfg.releaseExplanationText.trim().isEmpty) {
              issues.add(
                'Hold Mode widget "${f.label}" requires actual-charge calculation, capture timing, and release explanation text.',
              );
            }
          }
        } else if (f.type == FormDynamicFieldType.policyDisclosureBlock) {
          final polCfg = f.policyConfig ?? const PolicyDisclosureConfig();
          if (polCfg.policySourceKey.trim().isEmpty) {
            issues.add(
              'Policy Disclosure widget "${f.label}" (${f.effectiveFieldKey}) is missing a clinic policySourceKey binding.',
            );
          }
        } else if (f.type == FormDynamicFieldType.dynamicDataTable &&
            f.tableConfig != null) {
          if (f.tableConfig!.columns.isEmpty) {
            issues.add(
              'Data Table widget "${f.label}" (${f.effectiveFieldKey}) must define at least one column.',
            );
          }
        } else if (f.type == FormDynamicFieldType.documentAccessCheck) {
          final accessCfg =
              f.accessCheckConfig ?? const DocumentAccessCheckConfig();
          if (accessCfg.actionButtonLabel.trim().isEmpty) {
            issues.add(
              'Document Access Check "${f.label}" (${f.effectiveFieldKey}) must define an action button label.',
            );
          }
          if (accessCfg.confirmationLabel.trim().isEmpty) {
            issues.add(
              'Document Access Check "${f.label}" (${f.effectiveFieldKey}) must define a readability confirmation label.',
            );
          }
        } else if (f.type.isCatalogOrFinancialWidget) {
          final cfg = f.catalogConfig ?? const CatalogWidgetConfig();
          if (cfg.currency.trim().isEmpty) {
            issues.add(
              'Catalog/Financial widget "${f.label}" (${f.effectiveFieldKey}) is missing a currency code.',
            );
          }
          if (cfg.taxPercentage < 0 || cfg.taxPercentage > 100) {
            issues.add(
              'Financial widget "${f.label}" (${f.effectiveFieldKey}) has an invalid tax percentage (${cfg.taxPercentage}%).',
            );
          }
          if (cfg.maxDiscountPercent < 0 || cfg.maxDiscountPercent > 100) {
            issues.add(
              'Financial widget "${f.label}" (${f.effectiveFieldKey}) has an invalid discount cap (${cfg.maxDiscountPercent}%).',
            );
          }
        }
      }
    }
    return issues;
  }
}

/// Top-level convenience alias for [FormContractValidator.validate].
List<String> validateFormSchemaContract(FormDefinitionModel form) =>
    FormContractValidator.validate(form);
