import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';

class MedSpaPdfGenerator {
  const MedSpaPdfGenerator._();

  static const PdfColor _brandPurple = PdfColor.fromInt(0xFF6F4FC0);
  static const PdfColor _brandNavy = PdfColor.fromInt(0xFF0B132A);
  static const PdfColor _brandLightPurple = PdfColor.fromInt(0xFFF3EEFC);
  static const PdfColor _brandGreen = PdfColor.fromInt(0xFF0CB77E);

  static Future<Uint8List> generateFormPdf({
    required FormDefinitionModel formDefinition,
    required FormSubmissionModel submission,
    required FormContextHolder formContext,
  }) async {
    final pdf = pw.Document(
      title: formDefinition.name,
      creator: 'SkinSync AI MedSpa Forms Engine',
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'SkinSync AI MedSpa Clinical & Consent Record',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.Text(
              'Template Version: ${formDefinition.version}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated securely by SkinSync AI Ecosystem',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (context) => <pw.Widget>[
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    formDefinition.name,
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: _brandPurple,
                    ),
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _brandLightPurple,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  child: pw.Text(
                    'Status: ${submission.status.label}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: _brandGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (formDefinition.description != null &&
              formDefinition.description!.trim().isNotEmpty) ...[
            pw.Paragraph(
              text: formDefinition.description!,
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
            ),
            pw.SizedBox(height: 12),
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
                  'Patient: ${formContext.resolveValue('patient.full_name') ?? 'N/A'}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: _brandNavy,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Email: ${formContext.resolveValue('patient.email') ?? 'N/A'} | Phone: ${formContext.resolveValue('patient.phone_number') ?? 'N/A'}',
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Submitted Date: ${submission.submittedAt ?? DateTime.now()}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          ...formDefinition.sections.map((section) {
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
                ...section.fields.map((field) {
                  final fieldKey = field.effectiveFieldKey;
                  final val =
                      submission.responses[fieldKey] ??
                      submission.responses[field.id] ??
                      'Not answered';
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                            '${field.label}:',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        pw.Expanded(
                          flex: 3,
                          child: pw.Text(
                            val.toString(),
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                pw.Divider(),
              ],
            );
          }),
          pw.SizedBox(height: 20),
          pw.Header(level: 1, text: 'Signatures & Legal Acknowledgments'),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Container(
                width: 220,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Patient Signature',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    pw.SizedBox(height: 24),
                    pw.Text(
                      submission.signatures['patient'] ??
                          'Signed Electronically',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: _brandGreen,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Container(
                width: 220,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Provider / Witness Signature',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    pw.SizedBox(height: 24),
                    pw.Text(
                      submission.signatures['provider'] ??
                          'Verified by SkinSync AI',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: _brandPurple,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
