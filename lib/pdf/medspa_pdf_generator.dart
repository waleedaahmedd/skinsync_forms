import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../bindings/binding_resolver.dart';
import '../engine/conditional_logic_engine.dart';
import '../engine/permission_resolver.dart';
import '../engine/profile_sharing_subset_filter.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import '../widgets/form_document_header.dart';
import '../widgets/signature_pad_field.dart';

class MedSpaPdfGenerator {
  const MedSpaPdfGenerator._();

  static const PdfColor _brandPurple = PdfColor.fromInt(0xFF6F4FC0);
  static const PdfColor _brandNavy = PdfColor.fromInt(0xFF0B132A);
  static const PdfColor _brandLightPurple = PdfColor.fromInt(0xFFF3EEFC);
  static const PdfColor _brandGreen = PdfColor.fromInt(0xFF0CB77E);

  static String _resolve(String template, FormContextHolder formContext) {
    if (template.isEmpty) return '';
    return FormsBindingResolver.parseTemplateString(template, formContext);
  }

  static pw.Widget _buildFieldPdfWidget(
    FormDynamicFieldModel field,
    dynamic val,
    FormContextHolder formContext,
  ) {
    if (field.type == FormDynamicFieldType.paymentAuthorizationSummary) {
      final cfg = field.paymentAuthConfig ?? const PaymentAuthorizationConfig();
      final contextModeRaw = formContext.resolveValue(
        'payment.authorization_mode',
      );
      final effectiveMode =
          contextModeRaw != null && contextModeRaw.toString().trim().isNotEmpty
              ? PaymentAuthorizationMode.fromString(contextModeRaw.toString())
              : cfg.mode;
      final isHoldMode = effectiveMode == PaymentAuthorizationMode.hold;

      final rawContextItems = formContext.paymentData['line_items'];
      final items = rawContextItems is List
          ? rawContextItems
                .whereType<Map<String, dynamic>>()
                .map(PaymentAuthorizationLineItem.fromJson)
                .toList()
          : cfg.lineItems;

      final rows = <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _brandLightPurple),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                cfg.itemColumnHeader,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                cfg.calculationColumnHeader,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                cfg.amountColumnHeader,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        ...items.map(
          (item) => pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(item.label, formContext),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(item.calculation, formContext),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(item.amount, formContext),
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        ),
      ];

      if (cfg.showDepositCreditRow) {
        rows.add(
          pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(cfg.depositCreditLabel, formContext),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(cfg.depositCreditNote, formContext),
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  _resolve(cfg.depositCreditAmount, formContext),
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ),
            ],
          ),
        );
      }

      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                isHoldMode
                    ? _resolve(cfg.maxHoldLabel, formContext)
                    : _resolve(cfg.confirmedChargeLabel, formContext),
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                isHoldMode
                    ? 'Temporary authorization hold'
                    : _resolve(cfg.confirmedChargeTimingNote, formContext),
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                isHoldMode
                    ? _resolve(cfg.maxHoldAmount, formContext)
                    : _resolve(cfg.confirmedChargeAmount, formContext),
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              '${field.label} (${isHoldMode ? 'Authorization Hold Mode' : 'Direct Charge Mode'})',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(5),
                1: pw.FlexColumnWidth(4),
                2: pw.FlexColumnWidth(3),
              },
              children: rows,
            ),
            if (isHoldMode) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                'Actual Charge Calculation: ${_resolve(cfg.actualChargeCalculationText, formContext)}',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
              pw.Text(
                'Capture Timing: ${_resolve(cfg.captureTimingText, formContext)}',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
              pw.Text(
                'Hold Release: ${_resolve(cfg.releaseExplanationText, formContext)}',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ],
            if (cfg.showPaymentMethod) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                '${cfg.paymentMethodLabel}: ${_resolve(cfg.paymentMethodTemplate, formContext)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
            if (!isHoldMode && cfg.showPaymentTiming)
              pw.Text(
                '${cfg.paymentTimingLabel}: ${_resolve(cfg.paymentTimingTemplate, formContext)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.policyDisclosureBlock) {
      final cfg = field.policyConfig ?? const PolicyDisclosureConfig();
      final livePolicy =
          formContext.resolveValue(cfg.policySourceKey)?.toString().trim() ??
          '';
      final fallbackPolicy = cfg.fallbackPolicyText.trim().isNotEmpty
          ? _resolve(cfg.fallbackPolicyText, formContext)
          : '';
      final resolvedPolicy = livePolicy.isNotEmpty
          ? livePolicy
          : (fallbackPolicy.isNotEmpty
                ? fallbackPolicy
                : cfg.emptyPolicyNotice);
      final liveVersion = cfg.policyVersionSourceKey.isNotEmpty
          ? formContext.resolveValue(cfg.policyVersionSourceKey)?.toString()
          : null;
      final version =
          (liveVersion != null && liveVersion.trim().isNotEmpty)
              ? liveVersion.trim()
              : cfg.policyVersionLabel.trim();
      final acked =
          val == true || (val is Map && val['acknowledged'] == true);
      final ackAt = val is Map ? val['acknowledged_at']?.toString() : null;

      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400, width: 0.6),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              version.isNotEmpty ? '${field.label} [$version]' : field.label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(height: 4),
            pw.Text(resolvedPolicy, style: const pw.TextStyle(fontSize: 9)),
            if (cfg.requireAcknowledgment) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                '${acked ? '[X]' : '[ ]'} ${_resolve(cfg.acknowledgmentLabel, formContext)}'
                '${ackAt != null && ackAt.isNotEmpty ? ' ($ackAt)' : ''}',
                style: const pw.TextStyle(fontSize: 8.5),
              ),
            ],
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.attestationCheckboxes) {
      final statements = field.options
          .map((o) => _resolve(o, formContext))
          .toList();
      final checkedByIndex = <int, bool>{};
      final checkedAtByIndex = <int, String?>{};
      if (val is List) {
        if (val.isNotEmpty && val.every((e) => e is Map)) {
          for (var i = 0; i < val.length; i++) {
            final m = val[i] as Map;
            final idx = (m['index'] as num?)?.toInt() ?? i;
            checkedByIndex[idx] = m['checked'] == true;
            checkedAtByIndex[idx] = m['checked_at']?.toString();
          }
        } else {
          final selected = val.map((e) => e.toString()).toSet();
          for (var i = 0; i < statements.length; i++) {
            checkedByIndex[i] =
                selected.contains(statements[i]) ||
                selected.contains(field.options[i]);
          }
        }
      }
      final parsedHelp = _resolve(field.helpText ?? '', formContext);
      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _resolve(field.label, formContext),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            if (parsedHelp.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                parsedHelp,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            pw.SizedBox(height: 4),
            ...statements.asMap().entries.map((entry) {
              final i = entry.key;
              final isChecked = checkedByIndex[i] ?? false;
              final ts = checkedAtByIndex[i];
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Text(
                  '${isChecked ? '[X]' : '[ ]'} ${entry.value}'
                  '${ts != null && ts.isNotEmpty ? ' [Evidence: $ts]' : ''}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              );
            }),
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.documentAccessCheck) {
      final cfg = field.accessCheckConfig ?? const DocumentAccessCheckConfig();
      final opened = val is Map && val['opened'] == true;
      final confirmed =
          val == true ||
          val?.toString().toLowerCase() == 'true' ||
          (val is Map && val['confirmed'] == true);
      final openedAt = val is Map ? val['opened_at']?.toString() : null;
      final confirmedAt = val is Map ? val['confirmed_at']?.toString() : null;
      final evidenceParts = <String>[
        if (opened)
          'Sample PDF Opened${openedAt != null && openedAt.isNotEmpty ? ': $openedAt' : ''}'
        else
          'Sample PDF Not Opened',
        if (confirmed && confirmedAt != null && confirmedAt.isNotEmpty)
          'Confirmed: $confirmedAt',
      ];
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400, width: 0.6),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _resolve(field.label, formContext),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '${confirmed ? '[X]' : '[ ]'} ${_resolve(cfg.confirmationLabel, formContext)}',
              style: const pw.TextStyle(fontSize: 9),
            ),
            if (evidenceParts.isNotEmpty) ...[
              pw.SizedBox(height: 3),
              pw.Text(
                'E-SIGN Access Evidence: ${evidenceParts.join(' | ')}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.radioButton ||
        field.type == FormDynamicFieldType.yesNo) {
      final parsedLabel = _resolve(field.label, formContext);
      final parsedHelp = _resolve(field.helpText ?? '', formContext);
      final selectedVal = val?.toString().trim();
      final selectedNorm = selectedVal?.toLowerCase().replaceAll('.', '') ?? '';
      final options = field.options.isNotEmpty
          ? field.options
          : const <String>['Yes', 'No'];
      final isCompactInline =
          field.type == FormDynamicFieldType.yesNo ||
          (options.length <= 5 && options.every((o) => o.length <= 16));

      bool optionMatches(String opt, String resolvedOpt) {
        if (selectedVal == null || selectedVal.isEmpty) return false;
        if (selectedVal == opt || selectedVal == resolvedOpt) return true;
        final optNorm = resolvedOpt.trim().toLowerCase().replaceAll('.', '');
        if (optNorm == selectedNorm) return true;
        if ((selectedNorm == 'male' || selectedNorm == 'm') &&
            (optNorm == 'm' || optNorm == 'male')) {
          return true;
        }
        if ((selectedNorm == 'female' || selectedNorm == 'f') &&
            (optNorm == 'f' || optNorm == 'female')) {
          return true;
        }
        return false;
      }

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parsedLabel,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
            ),
            if (parsedHelp.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                parsedHelp,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            pw.SizedBox(height: 3),
            if (isCompactInline)
              pw.Wrap(
                spacing: 12,
                runSpacing: 4,
                children: options.map((opt) {
                  final resolvedOpt = _resolve(opt, formContext);
                  final isSelected = optionMatches(opt, resolvedOpt);
                  return pw.Text(
                    '${isSelected ? '(X)' : '( )'} $resolvedOpt',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: isSelected
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal,
                    ),
                  );
                }).toList(),
              )
            else
              ...options.map((opt) {
                final resolvedOpt = _resolve(opt, formContext);
                final isSelected = optionMatches(opt, resolvedOpt);
                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Text(
                    '${isSelected ? '(X)' : '( )'} $resolvedOpt',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: isSelected
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal,
                    ),
                  ),
                );
              }),
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.multiCheckbox ||
        field.type == FormDynamicFieldType.multiSelect) {
      final parsedLabel = _resolve(field.label, formContext);
      final parsedHelp = _resolve(field.helpText ?? '', formContext);
      final selectedSet = val is List
          ? val.map((e) => e.toString().trim().toLowerCase()).toSet()
          : (val != null && val.toString().trim().isNotEmpty
                ? val
                      .toString()
                      .split(',')
                      .map((e) => e.trim().toLowerCase())
                      .where((e) => e.isNotEmpty)
                      .toSet()
                : <String>{});
      final options = field.options;

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parsedLabel,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9.5),
            ),
            if (parsedHelp.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                parsedHelp,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            pw.SizedBox(height: 3),
            if (options.isNotEmpty)
              pw.Wrap(
                spacing: 10,
                runSpacing: 4,
                children: options.map((opt) {
                  final resolvedOpt = _resolve(opt, formContext);
                  final isChecked =
                      selectedSet.contains(opt.trim().toLowerCase()) ||
                      selectedSet.contains(resolvedOpt.trim().toLowerCase());
                  return pw.Text(
                    '${isChecked ? '[X]' : '[ ]'} $resolvedOpt',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: isChecked
                          ? pw.FontWeight.bold
                          : pw.FontWeight.normal,
                    ),
                  );
                }).toList(),
              )
            else
              pw.Text(
                selectedSet.isEmpty ? 'Not answered' : selectedSet.join(', '),
                style: const pw.TextStyle(fontSize: 9),
              ),
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.sectionHeading) {
      final parsedLabel = _resolve(field.label, formContext);
      final parsedHelp = _resolve(field.helpText ?? '', formContext);
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6, bottom: 6),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parsedLabel,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 11,
                color: _brandNavy,
              ),
            ),
            if (parsedHelp.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                parsedHelp,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.legalClause) {
      final parsedLabel = _resolve(field.label, formContext);
      final parsedBody = _resolve(field.helpText ?? '', formContext);
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parsedLabel,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            if (parsedBody.isNotEmpty) ...[
              pw.SizedBox(height: 3),
              pw.Text(parsedBody, style: const pw.TextStyle(fontSize: 9)),
            ],
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.alertBlock ||
        field.type == FormDynamicFieldType.instructionalText) {
      final parsedLabel = _resolve(field.label, formContext);
      final parsedBody = _resolve(field.helpText ?? '', formContext);
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: _brandLightPurple,
          border: pw.Border.all(color: _brandPurple, width: 0.5),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              parsedLabel,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
                color: _brandPurple,
              ),
            ),
            if (parsedBody.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(parsedBody, style: const pw.TextStyle(fontSize: 8.5)),
            ],
          ],
        ),
      );
    }

    if (field.type == FormDynamicFieldType.dynamicDataTable &&
        field.tableConfig != null &&
        field.tableConfig!.columns.isNotEmpty) {
      return _buildStructuredDataTablePdfWidget(
        field,
        formContext,
        fieldValue: val,
      );
    }

    if (field.type == FormDynamicFieldType.signature) {
      final parsedLabel = _resolve(field.label, formContext);
      final isAutoAdmin = field.signerRole.isAutoSignedByDefault;
      final resolvedRawSig = SkinSyncSignatureCodec.hasSignatureValue(val)
          ? val?.toString()
          : (isAutoAdmin
                ? SkinSyncDefaultAdminSigner.resolveSignatureName(
                    fieldKey: field.effectiveFieldKey,
                    defaultValue: field.defaultValue,
                    formContext: formContext,
                  )
                : null);
      final designation = isAutoAdmin
          ? SkinSyncDefaultAdminSigner.resolveSignatureTitle(
              fieldKey: field.effectiveFieldKey,
              defaultValue: field.defaultValue,
              placeholder: field.placeholder,
              formContext: formContext,
            )
          : null;
      return _buildSignaturePdfBox(
        title: parsedLabel.isNotEmpty
            ? parsedLabel
            : '${field.signerRole.label} Signature',
        roleSubtitle: field.signerRole.label,
        signerDesignation: designation,
        rawSignature: resolvedRawSig,
        accentColor: field.signerRole == FormSignerRole.patient
            ? _brandGreen
            : _brandPurple,
        emptyText: 'Not signed',
        margin: const pw.EdgeInsets.only(bottom: 10),
      );
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              '${_resolve(field.label, formContext)}:',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              (val ?? 'Not answered').toString(),
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  static pw.TextAlign _pdfTableAlign(String align) {
    switch (align.toLowerCase()) {
      case 'right':
        return pw.TextAlign.right;
      case 'center':
        return pw.TextAlign.center;
      default:
        return pw.TextAlign.left;
    }
  }

  static pw.Widget _buildStructuredDataTablePdfWidget(
    FormDynamicFieldModel field,
    FormContextHolder formContext, {
    dynamic fieldValue,
  }) {
    final cfg = field.tableConfig!;
    final summaryRows = cfg.rows.where((r) => r.isSummary).toList();
    final templateDataRows = cfg.rows.where((r) => !r.isSummary).toList();

    List<DataTableRowSpec> dataRows = templateDataRows;
    if (fieldValue is List && fieldValue.isNotEmpty) {
      final submittedMapped = <DataTableRowSpec>[];
      for (var idx = 0; idx < fieldValue.length; idx++) {
        final item = fieldValue[idx];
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
        dataRows = submittedMapped;
      }
    } else {
      final srcKey = cfg.dynamicRowsSourceKey?.trim();
      if (srcKey != null && srcKey.isNotEmpty) {
        final raw = formContext.resolveValue(srcKey);
        if (raw is List && raw.isNotEmpty) {
          final mapped = <DataTableRowSpec>[];
          for (var idx = 0; idx < raw.length; idx++) {
            final item = raw[idx];
            if (item is Map) {
              final cells = cfg.columns.map((col) {
                final v = item[col.key];
                return v != null ? v.toString() : '';
              }).toList();
              mapped.add(DataTableRowSpec(id: 'dyn_${idx + 1}', cells: cells));
            }
          }
          if (mapped.isNotEmpty) {
            dataRows = mapped;
          }
        }
      }
    }

    final allRows = <DataTableRowSpec>[...dataRows, ...summaryRows];
    final columnWidths = <int, pw.TableColumnWidth>{
      for (var i = 0; i < cfg.columns.length; i++)
        i: pw.FlexColumnWidth((cfg.columns[i].flex > 0 ? cfg.columns[i].flex : 1).toDouble()),
    };

    final pdfRows = <pw.TableRow>[
      if (cfg.showHeaderRow)
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _brandLightPurple),
          children: cfg.columns
              .map(
                (col) => pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(
                    _resolve(col.header, formContext),
                    textAlign: _pdfTableAlign(col.align),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: _brandNavy,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      if (allRows.isEmpty)
        pw.TableRow(
          children: cfg.columns.asMap().entries.map((entry) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                entry.key == 0 ? _resolve(cfg.emptyMessage, formContext) : '',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontStyle: pw.FontStyle.italic,
                  color: PdfColors.grey600,
                ),
              ),
            );
          }).toList(),
        ),
      ...allRows.map(
        (row) => pw.TableRow(
          decoration: row.isHighlighted
              ? const pw.BoxDecoration(color: _brandLightPurple)
              : row.isSummary
              ? const pw.BoxDecoration(color: PdfColors.grey100)
              : null,
          children: cfg.columns.asMap().entries.map((entry) {
            final idx = entry.key;
            final col = entry.value;
            final rawText = idx < row.cells.length ? row.cells[idx] : '';
            return pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                _resolve(rawText, formContext),
                textAlign: _pdfTableAlign(col.align),
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: (row.isSummary || row.isHighlighted)
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    ];

    final parsedTitle = _resolve(field.label, formContext).trim();
    final parsedHelp = _resolve(field.helpText ?? '', formContext).trim();

    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (parsedTitle.isNotEmpty) ...[
            pw.Text(
              parsedTitle,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
                color: _brandNavy,
              ),
            ),
            pw.SizedBox(height: 3),
          ],
          if (parsedHelp.isNotEmpty) ...[
            pw.Text(
              parsedHelp,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
          ],
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            columnWidths: columnWidths,
            children: pdfRows,
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSignaturePdfBox({
    required String title,
    String? roleSubtitle,
    String? signerDesignation,
    required String? rawSignature,
    required PdfColor accentColor,
    required String emptyText,
    pw.EdgeInsets? margin,
  }) {
    final decodedBytes = SkinSyncSignatureCodec.decodeBytes(rawSignature);
    final legacyStamp = SkinSyncSignatureCodec.extractLegacyTextStamp(
      rawSignature,
    );
    final trimmedDesignation = signerDesignation?.trim();

    pw.MemoryImage? sigImage;
    if (decodedBytes != null) {
      try {
        sigImage = pw.MemoryImage(decodedBytes);
      } catch (_) {
        sigImage = null;
      }
    }

    return pw.Container(
      margin: margin,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey400, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                    color: _brandNavy,
                  ),
                ),
              ),
              if (roleSubtitle != null && roleSubtitle.isNotEmpty)
                pw.Text(
                  roleSubtitle,
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
            ],
          ),
          pw.SizedBox(height: 6),
          if (sigImage != null) ...[
            pw.Container(
              height: 54,
              width: double.infinity,
              alignment: pw.Alignment.centerLeft,
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
                ),
              ),
              child: pw.Image(sigImage, fit: pw.BoxFit.contain),
            ),
            if (trimmedDesignation != null &&
                trimmedDesignation.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                trimmedDesignation,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandNavy,
                ),
              ),
            ],
            pw.SizedBox(height: 3),
            pw.Text(
              'Signed Electronically',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: accentColor,
              ),
            ),
          ] else if (legacyStamp != null) ...[
            pw.Container(
              height: 44,
              width: double.infinity,
              alignment: pw.Alignment.bottomLeft,
              padding: const pw.EdgeInsets.only(bottom: 4),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
                ),
              ),
              child: pw.Text(
                legacyStamp,
                style: pw.TextStyle(
                  font: pw.Font.timesItalic(),
                  fontSize: 18,
                  color: _brandNavy,
                ),
              ),
            ),
            if (trimmedDesignation != null &&
                trimmedDesignation.isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                trimmedDesignation,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: _brandNavy,
                ),
              ),
            ],
            pw.SizedBox(height: 3),
            pw.Text(
              'Signed Electronically',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: accentColor,
              ),
            ),
          ] else ...[
            pw.SizedBox(height: 18),
            pw.Divider(color: PdfColors.grey300, height: 1),
            pw.SizedBox(height: 4),
            pw.Text(
              emptyText,
              style: const pw.TextStyle(
                fontSize: 8.5,
                color: PdfColors.grey600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static List<pw.Widget> _buildFooterSignatureBlocks({
    required FormDefinitionModel formDefinition,
    required FormSubmissionModel submission,
    required FormContextHolder formContext,
  }) {
    final entries = <_PdfSignatureEntry>[];
    final seenRoles = <String>{};

    for (final section in formDefinition.sections) {
      for (final field in section.fields) {
        if (field.type != FormDynamicFieldType.signature) continue;
        final roleKey = field.signerRole.value;
        final key = field.effectiveFieldKey;
        final isAutoAdmin = field.signerRole.isAutoSignedByDefault;
        final isCanonicalAdmin =
            !isAutoAdmin ||
            SkinSyncDefaultAdminSigner.isCanonicalAdminSignatureKey(key);
        final rawCandidate =
            submission.signatures[key] ??
            submission.responses[key]?.toString() ??
            submission.responses[field.id]?.toString() ??
            (isCanonicalAdmin ? submission.signatures[roleKey] : null);
        final raw = SkinSyncSignatureCodec.hasSignatureValue(rawCandidate)
            ? rawCandidate
            : (isAutoAdmin
                  ? SkinSyncDefaultAdminSigner.resolveSignatureName(
                      fieldKey: key,
                      defaultValue: field.defaultValue,
                      formContext: formContext,
                    )
                  : null);
        final rawCreds =
            submission.signerRecords[key]?.signerCredentials?.trim() ??
            (isCanonicalAdmin
                ? submission.signerRecords[roleKey]?.signerCredentials?.trim()
                : null);
        final designation = isAutoAdmin
            ? ((rawCreds != null && rawCreds.isNotEmpty)
                  ? rawCreds
                  : SkinSyncDefaultAdminSigner.resolveSignatureTitle(
                      fieldKey: key,
                      defaultValue: field.defaultValue,
                      placeholder: field.placeholder,
                      formContext: formContext,
                    ))
            : rawCreds;
        final resolvedLabel = _resolve(field.label, formContext).trim();
        entries.add(
          _PdfSignatureEntry(
            title: resolvedLabel.isNotEmpty
                ? resolvedLabel
                : '${field.signerRole.label} Signature',
            roleLabel: field.signerRole.label,
            signerDesignation: designation,
            rawSignature: raw,
            accentColor: field.signerRole == FormSignerRole.patient
                ? _brandGreen
                : _brandPurple,
            emptyText: isAutoAdmin
                ? 'Signed Electronically'
                : 'Pending Signature',
          ),
        );
        seenRoles.add(roleKey);
      }
    }

    if (entries.isEmpty) {
      entries.add(
        _PdfSignatureEntry(
          title: 'Patient Signature',
          roleLabel: FormSignerRole.patient.label,
          rawSignature: submission.signatures['patient'],
          accentColor: _brandGreen,
          emptyText: 'Signed Electronically',
        ),
      );
      entries.add(
        _PdfSignatureEntry(
          title: 'Provider / Witness Signature',
          roleLabel: FormSignerRole.provider.label,
          rawSignature:
              submission.signatures['provider'] ??
              submission.signatures['clinic_witness'],
          accentColor: _brandPurple,
          emptyText: 'Verified by SkinSync Ai',
        ),
      );
    } else {
      for (final extra in submission.signatures.entries) {
        if (seenRoles.contains(extra.key)) continue;
        final matchedRole = FormSignerRole.values
            .where((r) => r.value == extra.key)
            .firstOrNull;
        if (matchedRole == null) continue;
        final designation = matchedRole.isAutoSignedByDefault
            ? (submission.signerRecords[matchedRole.value]?.signerCredentials ??
                  formContext
                      .resolveValue('form.skinsync_signer_title')
                      ?.toString() ??
                  SkinSyncDefaultAdminSigner.title)
            : submission.signerRecords[matchedRole.value]?.signerCredentials;
        entries.add(
          _PdfSignatureEntry(
            title: '${matchedRole.label} Signature',
            roleLabel: matchedRole.label,
            signerDesignation: designation,
            rawSignature: extra.value,
            accentColor: matchedRole == FormSignerRole.patient
                ? _brandGreen
                : _brandPurple,
            emptyText: 'Pending Signature',
          ),
        );
        seenRoles.add(extra.key);
      }
    }

    final rows = <pw.Widget>[];
    for (var i = 0; i < entries.length; i += 2) {
      final first = entries[i];
      final second = i + 1 < entries.length ? entries[i + 1] : null;
      rows.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildSignaturePdfBox(
                  title: first.title,
                  roleSubtitle: first.roleLabel,
                  signerDesignation: first.signerDesignation,
                  rawSignature: first.rawSignature,
                  accentColor: first.accentColor,
                  emptyText: first.emptyText,
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: second != null
                    ? _buildSignaturePdfBox(
                        title: second.title,
                        roleSubtitle: second.roleLabel,
                        signerDesignation: second.signerDesignation,
                        rawSignature: second.rawSignature,
                        accentColor: second.accentColor,
                        emptyText: second.emptyText,
                      )
                    : pw.SizedBox(),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  static dynamic _resolveFieldPdfValue(
    FormDynamicFieldModel field,
    FormSubmissionModel submission,
    FormContextHolder formContext,
  ) {
    final raw =
        submission.responses[field.effectiveFieldKey] ??
        submission.responses[field.id];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw;
    }
    if (field.profileMapping != null && field.profileMapping!.isNotEmpty) {
      final mapped = formContext.resolveValue(field.profileMapping);
      if (mapped != null && mapped.toString().trim().isNotEmpty) {
        return mapped;
      }
    }
    final byKey = formContext.resolveValue(field.effectiveFieldKey);
    if (byKey != null && byKey.toString().trim().isNotEmpty) {
      return byKey;
    }
    if (field.defaultValue != null &&
        field.defaultValue.toString().trim().isNotEmpty) {
      return field.defaultValue;
    }
    return raw;
  }

  static List<pw.Widget> _buildResponsiveFieldRows(
    List<FormDynamicFieldModel> fields,
    FormSubmissionModel submission,
    FormContextHolder formContext,
  ) {
    final rows = <pw.Widget>[];
    var i = 0;
    while (i < fields.length) {
      final current = fields[i];
      final currentVal = _resolveFieldPdfValue(
        current,
        submission,
        formContext,
      );
      if (current.columnSpan == 2 &&
          i + 1 < fields.length &&
          fields[i + 1].columnSpan == 2) {
        final next = fields[i + 1];
        final nextVal = _resolveFieldPdfValue(next, submission, formContext);
        rows.add(
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildFieldPdfWidget(current, currentVal, formContext),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _buildFieldPdfWidget(next, nextVal, formContext),
              ),
            ],
          ),
        );
        i += 2;
      } else {
        rows.add(_buildFieldPdfWidget(current, currentVal, formContext));
        i += 1;
      }
    }
    return rows;
  }

  static Future<pw.MemoryImage?> _loadHeaderLogoImage(
    FormDocumentHeaderData headerData, {
    Uint8List? clinicLogoBytes,
  }) async {
    final preferredBytes = clinicLogoBytes ?? headerData.logoBytes;
    if (preferredBytes != null && preferredBytes.isNotEmpty) {
      try {
        return pw.MemoryImage(preferredBytes);
      } catch (_) {
        // Fall through to bundled SkinSync Ai splash logo.
      }
    }
    try {
      final data = await rootBundle.load(
        FormDocumentHeaderData.defaultLogoBundlePath,
      );
      final bytes = data.buffer.asUint8List();
      if (bytes.isNotEmpty) {
        return pw.MemoryImage(bytes);
      }
    } catch (_) {
      // Headless unit test environments without Flutter asset bundle.
    }
    return null;
  }

  static Future<Uint8List> generateFormPdf({
    required FormDefinitionModel formDefinition,
    required FormSubmissionModel submission,
    required FormContextHolder formContext,
    Uint8List? clinicLogoBytes,
    bool includeListingDescription = false,
    FormAudienceRole? audienceRole,
    ProfileSharingScopeSet? sharingScopes,
    String? stampedClinicName,
  }) async {
    final FilteredIntakeShareBundle? shareBundle = sharingScopes != null
        ? ProfileSharingSubsetFilter.apply(
            formDefinition: formDefinition,
            scopes: sharingScopes,
            responses: submission.responses,
            formContext: formContext,
            stampedClinicName: stampedClinicName,
          )
        : null;

    final effectiveDefinition =
        shareBundle?.filteredDefinition ?? formDefinition;
    final effectiveContext = shareBundle?.redactedContext ?? formContext;
    final effectiveSubmission = shareBundle != null && shareBundle.isApplied
        ? FormSubmissionModel(
            submissionId: submission.submissionId,
            templateId: submission.templateId,
            templateVersionId: submission.templateVersionId,
            templateVersion: submission.templateVersion,
            patientId: submission.patientId,
            clinicId: submission.clinicId,
            providerId: submission.providerId,
            appointmentId: submission.appointmentId,
            treatmentRequestId: submission.treatmentRequestId,
            treatmentPlanId: submission.treatmentPlanId,
            treatmentSessionId: submission.treatmentSessionId,
            formContext: submission.formContext,
            status: submission.status,
            submittedByRole: submission.submittedByRole,
            submittedByName: submission.submittedByName,
            submittedAt: submission.submittedAt,
            responses: shareBundle.redactedResponses,
            signatures: shareBundle.isWithheldCompletely
                ? const <String, String>{}
                : submission.signatures,
            initials: shareBundle.isWithheldCompletely
                ? const <String, String>{}
                : submission.initials,
            requiredSigners: submission.requiredSigners,
            completedSigners: submission.completedSigners,
            signerRecords: shareBundle.isWithheldCompletely
                ? const <String, FormSignerRecord>{}
                : submission.signerRecords,
            signingOrder: submission.signingOrder,
            auditMetadata: submission.auditMetadata,
            pdfUrl: submission.pdfUrl,
            isLockedOverride: submission.isLockedOverride,
          )
        : submission;

    final headerData = FormDocumentHeaderData.resolve(effectiveContext);
    final logoImage = await _loadHeaderLogoImage(
      headerData,
      clinicLogoBytes: clinicLogoBytes,
    );
    final resolvedTitle =
        _resolve(effectiveDefinition.name, effectiveContext).trim();
    final effectiveTitle = resolvedTitle.isNotEmpty
        ? resolvedTitle
        : effectiveDefinition.name;
    final versionLabel = effectiveDefinition.version.trim().isNotEmpty
        ? effectiveDefinition.version.trim()
        : 'v1.0';
    final skuLabel = effectiveDefinition.globalSku?.trim();

    final evaluateConditional = effectiveSubmission.responses.isNotEmpty;
    final visibleSections = effectiveDefinition.sections
        .where((section) {
          if (audienceRole != null &&
              !FormsPermissionResolver.isSectionVisible(
                section,
                audienceRole,
              )) {
            return false;
          }
          if (evaluateConditional &&
              !FormsConditionalEngine.evaluateVisibility(
                section.visibility,
                effectiveSubmission.responses,
                formContext: effectiveContext,
              )) {
            return false;
          }
          return true;
        })
        .map(
          (section) => section.copyWith(
            fields: section.fields.where((f) {
              if (audienceRole != null &&
                  !FormsPermissionResolver.isFieldVisible(f, audienceRole)) {
                return false;
              }
              if (evaluateConditional &&
                  !FormsConditionalEngine.evaluateVisibility(
                    f.visibility,
                    effectiveSubmission.responses,
                    formContext: effectiveContext,
                  )) {
                return false;
              }
              return true;
            }).toList(),
          ),
        )
        .toList();

    final hasSignatureSection =
        (shareBundle?.isWithheldCompletely != true) &&
        (effectiveSubmission.signatures.isNotEmpty ||
            visibleSections.any(
              (s) =>
                  s.fields.any((f) => f.type == FormDynamicFieldType.signature),
            ));

    final pdf = pw.Document(
      title: effectiveTitle,
      creator: 'SkinSync AI MedSpa Forms Engine',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 50,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${headerData.organizationName} | Clinical & Consent Record',
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                skuLabel != null && skuLabel.isNotEmpty
                    ? '$skuLabel | Version: $versionLabel'
                    : 'Version: $versionLabel',
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated securely by SkinSync Ai Ecosystem',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (context) => <pw.Widget>[
          if (submission.isPartiallySigned ||
              (submission.requiredSigners.isNotEmpty &&
                  !submission.isFinalExecution)) ...<pw.Widget>[
            pw.Container(
              width: double.infinity,
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFF7ED'),
                border: pw.Border.all(
                  color: PdfColor.fromHex('#F97316'),
                  width: 1,
                ),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: <pw.Widget>[
                  pw.Text(
                    'DRAFT PREVIEW — NOT FINAL EXECUTED DOCUMENT',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#C2410C'),
                    ),
                  ),
                  pw.Text(
                    submission.pendingSignersSummary,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColor.fromHex('#9A3412'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Fixed Branded Document Letterhead (Clinic or SkinSync Ai fallback)
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (logoImage != null) ...[
                      pw.Container(
                        width: 44,
                        height: 44,
                        padding: const pw.EdgeInsets.all(4),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey100,
                          border: pw.Border.all(
                            color: PdfColors.grey300,
                            width: 0.5,
                          ),
                          borderRadius: const pw.BorderRadius.all(
                            pw.Radius.circular(6),
                          ),
                        ),
                        child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(width: 12),
                    ],
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            headerData.organizationName,
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: _brandNavy,
                            ),
                          ),
                          if (headerData.address != null) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              headerData.address!,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                          if (headerData.phone != null ||
                              headerData.email != null) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              <String?>[
                                headerData.phone,
                                headerData.email,
                              ].whereType<String>().join('  |  '),
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ] else if (!headerData.isClinicBranded) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              'Official Clinical & Consent Document',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: const pw.BoxDecoration(
                        color: _brandLightPurple,
                        borderRadius: pw.BorderRadius.all(
                          pw.Radius.circular(4),
                        ),
                      ),
                      child: pw.Text(
                        'Status: ${submission.status.label}',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: _brandGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(color: PdfColors.grey300, height: 1),
                pw.SizedBox(height: 8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        effectiveTitle,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: _brandPurple,
                        ),
                      ),
                    ),
                    pw.Text(
                      versionLabel,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _brandNavy,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          if (includeListingDescription &&
              effectiveDefinition.description != null &&
              effectiveDefinition.description!.trim().isNotEmpty) ...[
            pw.Paragraph(
              text: _resolve(effectiveDefinition.description!, effectiveContext),
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
            ),
            pw.SizedBox(height: 10),
          ],
          if (shareBundle != null && shareBundle.shouldShowSubsetBanner) ...[
            pw.Container(
              width: double.infinity,
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: shareBundle.isWithheldCompletely
                    ? PdfColor.fromHex('#FEF2F2')
                    : PdfColor.fromHex('#FFFBEB'),
                border: pw.Border.all(
                  color: shareBundle.isWithheldCompletely
                      ? PdfColor.fromHex('#FCA5A5')
                      : PdfColor.fromHex('#FCD34D'),
                  width: 0.9,
                ),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    shareBundle.isWithheldCompletely
                        ? 'INTAKE SECTIONS NOT SHARED BY PATIENT'
                        : 'PATIENT PROFILE SHARING SUBSET (${shareBundle.scopes.permissionVersion})',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: shareBundle.isWithheldCompletely
                          ? PdfColor.fromHex('#991B1B')
                          : PdfColor.fromHex('#92400E'),
                    ),
                  ),
                  if (shareBundle.scopes.permissionReference != null &&
                      shareBundle.scopes.permissionReference!.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Permission Reference: ${shareBundle.scopes.permissionReference}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 4),
                  pw.Text(
                    shareBundle.isWithheldCompletely
                        ? 'The patient did not authorize sharing New Patient Intake sections with this clinic.'
                        : 'Only sections authorized by the patient are included below. '
                              'Withheld sections are "Not shared by patient" (do not treat as "None"): '
                              '${shareBundle.withheldSectionLabels.join('; ')}.',
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.grey800,
                    ),
                  ),
                ],
              ),
            ),
          ],
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: _brandLightPurple,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Patient: ${effectiveContext.resolveValue('patient.full_name') ?? 'N/A'}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: _brandNavy,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  (shareBundle != null &&
                          shareBundle.isApplied &&
                          !shareBundle.scopes.intakeContactDetails)
                      ? 'DOB: ${effectiveContext.resolveValue('patient.date_of_birth') ?? 'N/A'} | Contact details: Not shared by patient'
                      : 'Email: ${effectiveContext.resolveValue('patient.email') ?? 'N/A'} | Phone: ${effectiveContext.resolveValue('patient.phone_number') ?? 'N/A'}',
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Submitted Date: ${effectiveSubmission.submittedAt ?? DateTime.now()}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          ...visibleSections.map((section) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 12, bottom: 6),
                  child: pw.Text(
                    section.title,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: _brandPurple,
                    ),
                  ),
                ),
                ..._buildResponsiveFieldRows(
                  section.fields,
                  effectiveSubmission,
                  effectiveContext,
                ),
                pw.Divider(),
              ],
            );
          }),
          if (hasSignatureSection) ...[
            pw.SizedBox(height: 20),
            pw.Header(level: 1, text: 'Signatures & Legal Acknowledgments'),
            pw.SizedBox(height: 10),
            ..._buildFooterSignatureBlocks(
              formDefinition:
                  effectiveDefinition.copyWith(sections: visibleSections),
              submission: effectiveSubmission,
              formContext: effectiveContext,
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  /// Generates a real in-memory sample PDF using the exact same PDF engine
  /// as clinic records so patients can verify readability for Federal E-SIGN
  /// "Demonstrate Access" (15 U.S.C. 7001(c)) before signing.
  static Future<Uint8List> generateSampleAccessPdf({
    required FormContextHolder formContext,
    String title = 'Sample Electronic Document (PDF)',
    String body =
        'If you can read this sample PDF on your device, your device and PDF viewer meet the requirements to receive electronic clinic records and notices through SkinSync AI.',
  }) async {
    final headerData = FormDocumentHeaderData.resolve(formContext);
    final pdf = pw.Document(
      title: title,
      creator: 'SkinSync AI MedSpa Forms Engine',
    );
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              headerData.organizationName,
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: _brandNavy,
              ),
            ),
            if (headerData.phone != null || headerData.email != null) ...[
              pw.SizedBox(height: 3),
              pw.Text(
                <String?>[headerData.phone, headerData.email]
                    .whereType<String>()
                    .join(' | '),
                style: const pw.TextStyle(
                  fontSize: 9.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 12),
            pw.Text(
              _resolve(title, formContext),
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: _brandPurple,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Paragraph(
              text: _resolve(body, formContext),
              style: const pw.TextStyle(fontSize: 11),
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'You may close this sample document and return to the consent screen to confirm that you opened and could read it.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    );
    return pdf.save();
  }
}

class _PdfSignatureEntry {
  final String title;
  final String roleLabel;
  final String? signerDesignation;
  final String? rawSignature;
  final PdfColor accentColor;
  final String emptyText;

  const _PdfSignatureEntry({
    required this.title,
    required this.roleLabel,
    this.signerDesignation,
    required this.rawSignature,
    required this.accentColor,
    required this.emptyText,
  });
}

/// Convenience PDF export helper on [FormSubmissionResult].
extension FormSubmissionResultPdfExtension on FormSubmissionResult {
  /// Generates the signed A4 MedSpa PDF bytes for this submission result.
  Future<Uint8List> generatePdfBytes({
    Uint8List? clinicLogoBytes,
    bool includeListingDescription = false,
    FormAudienceRole? audienceRole,
  }) {
    return MedSpaPdfGenerator.generateFormPdf(
      formDefinition: formDefinition,
      submission: submission,
      formContext: formContext,
      clinicLogoBytes: clinicLogoBytes,
      includeListingDescription: includeListingDescription,
      audienceRole: audienceRole,
    );
  }
}
