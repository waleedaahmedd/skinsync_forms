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

  /// Merges a JSON-imported [FormDefinitionModel] onto [existing] while
  /// preserving persistence identity (`id`) and server-owned metadata.
  ///
  /// - In **Edit mode** (`existing.id != null`): keeps `existing.id`,
  ///   `status`, `versionId`, audit timestamps/actors, and `versionHistory`
  ///   so saving updates the existing form in-place (`PUT`) even when the
  ///   imported template JSON carries the same `global_sku` and no `id`.
  /// - In **Create mode** (`existing.id == null`): guarantees `id` stays
  ///   `null` even if the pasted JSON was exported from another persisted
  ///   form, preventing accidental overwrites.
  /// - When [allowGlobalSku] is `false` (Clinic Portal), preserves
  ///   `existing.globalSku` when present so importing an Admin template JSON
  ///   does not overwrite the clinic form's identifier.
  static FormDefinitionModel mergeIntoExisting({
    required FormDefinitionModel existing,
    required FormDefinitionModel imported,
    bool allowGlobalSku = true,
  }) {
    final isEditingExisting = existing.id != null;

    final importedCategoryKey = imported.categoryKey?.trim();
    final effectiveCategoryKey =
        (importedCategoryKey != null && importedCategoryKey.isNotEmpty)
        ? importedCategoryKey
        : existing.categoryKey;

    final importedCustomCategory = imported.customCategory?.trim();
    final effectiveCustomCategory =
        (importedCustomCategory != null && importedCustomCategory.isNotEmpty)
        ? importedCustomCategory
        : existing.customCategory;

    final samePrimaryCategory =
        (effectiveCategoryKey ?? '').trim().toLowerCase() ==
        (existing.categoryKey ?? '').trim().toLowerCase();
    final sameSubCategoryName =
        (importedCustomCategory == null || importedCustomCategory.isEmpty) ||
        importedCustomCategory.toLowerCase() ==
            (existing.customCategory?.trim().toLowerCase() ?? '');
    final effectiveSubCategoryId =
        imported.subCategoryId ??
        (samePrimaryCategory && sameSubCategoryName
            ? existing.subCategoryId
            : null);

    final importedSku = imported.globalSku?.trim();
    final existingSku = existing.globalSku?.trim();
    final String? effectiveGlobalSku;
    if (!allowGlobalSku && existingSku != null && existingSku.isNotEmpty) {
      effectiveGlobalSku = existingSku;
    } else if (importedSku != null && importedSku.isNotEmpty) {
      effectiveGlobalSku = importedSku;
    } else {
      effectiveGlobalSku = existingSku != null && existingSku.isNotEmpty
          ? existingSku
          : null;
    }

    return FormDefinitionModel(
      id: existing.id,
      name: imported.name.trim().isNotEmpty ? imported.name : existing.name,
      description: imported.description,
      category: imported.category,
      customCategory: effectiveCustomCategory,
      categoryKey: effectiveCategoryKey,
      subCategoryId: effectiveSubCategoryId,
      status: isEditingExisting ? existing.status : imported.status,
      globalSku: effectiveGlobalSku,
      version: imported.version.trim().isNotEmpty
          ? imported.version
          : existing.version,
      versionId: isEditingExisting ? existing.versionId : null,
      submitLabel: imported.submitLabel,
      changeNotes: imported.changeNotes,
      createdAt: isEditingExisting ? existing.createdAt : null,
      updatedAt: isEditingExisting ? existing.updatedAt : null,
      createdBy: isEditingExisting ? existing.createdBy : null,
      updatedBy: isEditingExisting ? existing.updatedBy : null,
      supportedContexts: imported.supportedContexts,
      tags: imported.tags,
      versionHistory: isEditingExisting
          ? existing.versionHistory
          : const <FormVersionHistoryEntry>[],
      signingPolicy: imported.signingPolicy,
      deliveryPolicy: imported.deliveryPolicy,
      sections: imported.sections,
    );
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
