import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import 'package:syncfusion_flutter_signaturepad/signaturepad.dart';

import '../models/form_context.dart';
import '../models/form_schema.dart';
import 'form_ui_tokens.dart';

/// Codec for encoding, decoding, and inspecting captured electronic signatures
/// stored inside `FormSubmissionModel.responses` / `signatures`.
///
/// Captured handwritten signatures are persisted as self-contained PNG data
/// URIs (`data:image/png;base64,...`) so they serialize cleanly to JSON and
/// embed directly into generated PDFs with zero external network calls.
/// Legacy plain-text stamps (e.g. `'/s/ Patient • 2026-01-01T12:00:00'`)
/// remain supported for backward compatibility.
class SkinSyncSignatureCodec {
  const SkinSyncSignatureCodec._();

  static const String pngDataUriPrefix = 'data:image/png;base64,';

  /// Default SkinSync Admin / Authorized Representative signatory name
  /// automatically linked to all `FormSignerRole.skinsyncAdmin` signature
  /// fields across every form viewer and PDF.
  static const String defaultAdminSignatureName =
      SkinSyncDefaultAdminSigner.name;

  /// Default SkinSync Admin / Authorized Representative designation shown
  /// beneath the auto-filled signature in form viewers and generated PDFs.
  static const String defaultAdminSignatureTitle =
      SkinSyncDefaultAdminSigner.title;

  /// Default SkinSync Legal contact email pre-filled on forms and PDFs.
  static const String defaultAdminLegalEmail =
      SkinSyncDefaultAdminSigner.legalEmail;

  /// Encodes raw PNG bytes into a JSON-safe data URI string.
  static String encodePngBytes(Uint8List bytes) {
    return '$pngDataUriPrefix${base64Encode(bytes)}';
  }

  /// Returns `true` when [raw] is a base64 image data URI.
  static bool isImageDataUri(String? raw) {
    if (raw == null) return false;
    final trimmed = raw.trim();
    return trimmed.startsWith('data:image/') && trimmed.contains(';base64,');
  }

  /// Decodes a base64 image data URI into raw bytes, or returns `null` if
  /// [raw] is empty, invalid, or a legacy plain-text signature stamp.
  static Uint8List? decodeBytes(String? raw) {
    if (!isImageDataUri(raw)) return null;
    final trimmed = raw!.trim();
    final commaIndex = trimmed.indexOf(',');
    if (commaIndex < 0 || commaIndex + 1 >= trimmed.length) return null;
    try {
      final bytes = base64Decode(trimmed.substring(commaIndex + 1));
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  /// Returns `true` when a dynamic form value contains a non-empty signature
  /// (either a valid PNG data URI or a legacy plain-text stamp).
  static bool hasSignatureValue(dynamic raw) {
    if (raw == null) return false;
    final str = raw.toString().trim();
    if (str.isEmpty) return false;
    if (isImageDataUri(str)) {
      return decodeBytes(str) != null;
    }
    return true;
  }

  /// Returns the displayable plain-text stamp when [raw] is a legacy string
  /// signature, or `null` when [raw] is empty or an image data URI.
  static String? extractLegacyTextStamp(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty || isImageDataUri(trimmed)) return null;
    return trimmed;
  }
}

/// Adaptive Syncfusion signature capture surface.
///
/// Renders as a rounded bottom sheet on compact mobile screens (`< 600px`) and
/// as a centered dialog on tablets, desktops, and web browsers (`>= 600px`) so
/// patients, providers, clinic staff, and admins all get a comfortable drawing
/// canvas without competing with vertical form scrolling.
class SkinSyncSignatureCaptureSheet extends StatefulWidget {
  final String title;
  final FormSignerRole signerRole;
  final String? subtitle;
  final Color strokeColor;

  const SkinSyncSignatureCaptureSheet({
    super.key,
    required this.title,
    required this.signerRole,
    this.subtitle,
    this.strokeColor = CustomColors.navy,
  });

  /// Opens the signature capture modal and resolves to a PNG data URI string
  /// (`data:image/png;base64,...`) when the user confirms, or `null` if
  /// cancelled.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required FormSignerRole signerRole,
    String? subtitle,
    Color strokeColor = CustomColors.navy,
  }) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final useDialog = screenWidth >= 600;

    if (useDialog) {
      return showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => Dialog(
          backgroundColor: CustomColors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: SkinSyncSignatureCaptureSheet(
              title: title,
              signerRole: signerRole,
              subtitle: subtitle,
              strokeColor: strokeColor,
            ),
          ),
        ),
      );
    }

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: const BoxDecoration(
          color: CustomColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SkinSyncSignatureCaptureSheet(
            title: title,
            signerRole: signerRole,
            subtitle: subtitle,
            strokeColor: strokeColor,
          ),
        ),
      ),
    );
  }

  @override
  State<SkinSyncSignatureCaptureSheet> createState() =>
      _SkinSyncSignatureCaptureSheetState();
}

class _SkinSyncSignatureCaptureSheetState
    extends State<SkinSyncSignatureCaptureSheet> {
  final GlobalKey<SfSignaturePadState> _signaturePadKey =
      GlobalKey<SfSignaturePadState>();
  bool _hasStroke = false;
  bool _isExporting = false;
  String? _errorMessage;

  void _clearPad() {
    _signaturePadKey.currentState?.clear();
    setState(() {
      _hasStroke = false;
      _errorMessage = null;
    });
  }

  Future<void> _confirmSignature() async {
    final padState = _signaturePadKey.currentState;
    if (padState == null || !_hasStroke || _isExporting) return;

    setState(() {
      _isExporting = true;
      _errorMessage = null;
    });

    ui.Image? signatureImage;
    try {
      signatureImage = await padState.toImage(pixelRatio: 3.0);
      final byteData = await signatureImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) {
        throw StateError('Unable to encode signature image.');
      }
      final encoded = SkinSyncSignatureCodec.encodePngBytes(
        byteData.buffer.asUint8List(),
      );
      if (!mounted) return;
      Navigator.of(context).pop<String>(encoded);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _errorMessage = 'Could not capture signature. Please try again.';
      });
    } finally {
      signatureImage?.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: CustomColors.lightPurple,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.draw_rounded,
                  color: CustomColors.purple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.title.trim().isNotEmpty
                          ? widget.title.trim()
                          : 'Please Sign Below',
                      style: SkinSyncFormUi.textStyle(
                        size: 16,
                        weight: FontWeight.w700,
                        color: CustomColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SkinSyncFormUi.badge(
                      label: widget.signerRole.label,
                      icon: Icons.verified_user_outlined,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: _isExporting
                    ? null
                    : () => Navigator.of(context).pop<String>(),
                icon: const Icon(Icons.close_rounded, color: CustomColors.grey),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.subtitle?.trim().isNotEmpty == true
                ? widget.subtitle!.trim()
                : 'Draw your signature inside the box below. Your electronic signature will be embedded directly into the clinical PDF record.',
            style: SkinSyncFormUi.textStyle(
              size: 12,
              weight: FontWeight.w400,
              color: CustomColors.grey,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: CustomColors.offWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hasStroke ? CustomColors.purple : CustomColors.divider,
                width: _hasStroke ? 1.5 : 1.0,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 42,
                    child: IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                'X',
                                style: SkinSyncFormUi.textStyle(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: CustomColors.lightGrey,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: CustomColors.divider,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: _hasStroke ? 0.0 : 1.0,
                            child: Text(
                              'Sign above this line',
                              style: SkinSyncFormUi.textStyle(
                                size: 11,
                                weight: FontWeight.w400,
                                color: CustomColors.lightGrey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: SfSignaturePad(
                      key: _signaturePadKey,
                      minimumStrokeWidth: 1.8,
                      maximumStrokeWidth: 4.2,
                      strokeColor: widget.strokeColor,
                      backgroundColor: Colors.transparent,
                      onDrawStart: () {
                        if (!_hasStroke) {
                          setState(() {
                            _hasStroke = true;
                            _errorMessage = null;
                          });
                        }
                        return false;
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w500,
                color: CustomColors.red,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: (_hasStroke && !_isExporting) ? _clearPad : null,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Clear Signature'),
              style: TextButton.styleFrom(
                foregroundColor: CustomColors.red,
                disabledForegroundColor: CustomColors.lightGrey,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: _isExporting
                      ? null
                      : () => Navigator.of(context).pop<String>(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CustomColors.grey,
                    side: const BorderSide(color: CustomColors.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: (_hasStroke && !_isExporting)
                      ? _confirmSignature
                      : null,
                  icon: _isExporting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: CustomColors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 17),
                  label: Text(
                    _isExporting ? 'Saving...' : 'Apply Signature',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CustomColors.purple,
                    foregroundColor: CustomColors.white,
                    disabledBackgroundColor: CustomColors.divider,
                    disabledForegroundColor: CustomColors.grey,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shared electronic signature form field powered by
/// `syncfusion_flutter_signaturepad`.
///
/// Works seamlessly for Patient, Provider / Practitioner, Clinic Witness /
/// Staff, Guardian, and Admin roles across mobile, tablet, and web apps.
class SkinSyncSignaturePadField extends StatelessWidget {
  final FormDynamicFieldModel field;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final bool isReadOnly;
  final String? errorText;
  final InputDecoration? decoration;
  final String? signerDesignation;

  const SkinSyncSignaturePadField({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.isReadOnly,
    this.errorText,
    this.decoration,
    this.signerDesignation,
  });

  bool get _isEffectivelyReadOnly =>
      isReadOnly || field.signerRole.isAutoSignedByDefault;

  Future<void> _openCaptureSheet(BuildContext context) async {
    if (_isEffectivelyReadOnly) return;
    final captured = await SkinSyncSignatureCaptureSheet.show(
      context,
      title: field.label,
      signerRole: field.signerRole,
      subtitle: field.helpText,
    );
    if (captured != null && captured.isNotEmpty) {
      onChanged(captured);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAutoAdmin = field.signerRole.isAutoSignedByDefault;
    final rawCandidate = value?.toString().trim() ?? '';
    final rawStr = (rawCandidate.isEmpty && isAutoAdmin)
        ? SkinSyncDefaultAdminSigner.resolveSignatureName(
            fieldKey: field.effectiveFieldKey,
            defaultValue: field.defaultValue,
          )
        : rawCandidate;
    final signatureBytes = SkinSyncSignatureCodec.decodeBytes(rawStr);
    final legacyStamp = SkinSyncSignatureCodec.extractLegacyTextStamp(rawStr);
    final hasSigned = signatureBytes != null || legacyStamp != null;
    final effectiveReadOnly = _isEffectivelyReadOnly;

    final effectiveDecoration =
        decoration ??
        InputDecoration(
          labelText: field.label + (field.isRequired ? ' *' : ''),
          helperText: field.helpText,
          helperMaxLines: 3,
          errorText: errorText,
          filled: true,
          fillColor: effectiveReadOnly
              ? CustomColors.offWhite
              : CustomColors.white,
          contentPadding: const EdgeInsets.all(14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: CustomColors.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: CustomColors.divider),
          ),
        );

    return InputDecorator(
      decoration: effectiveDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: effectiveReadOnly ? null : () => _openCaptureSheet(context),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: hasSigned
                      ? CustomColors.lightGreen.withValues(alpha: 0.45)
                      : CustomColors.offWhite,
                  border: Border.all(
                    color: hasSigned
                        ? CustomColors.green
                        : CustomColors.divider,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: hasSigned
                    ? _buildSignedPreview(signatureBytes, legacyStamp)
                    : _buildUnsignedPrompt(),
              ),
            ),
          ),
          if (!effectiveReadOnly) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton.icon(
                      onPressed: () => _openCaptureSheet(context),
                      icon: const Icon(Icons.draw_rounded, size: 17),
                      label: Text(
                        hasSigned ? 'Re-Sign' : 'Capture Signature',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CustomColors.purple,
                        foregroundColor: CustomColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    ),
                  ),
                ),
                if (hasSigned) ...<Widget>[
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 40,
                    child: OutlinedButton(
                      onPressed: () => onChanged(''),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CustomColors.red,
                        side: BorderSide(
                          color: CustomColors.red.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text('Clear'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSignedPreview(Uint8List? signatureBytes, String? legacyStamp) {
    final isAutoAdmin = field.signerRole.isAutoSignedByDefault;
    final effectiveDesignation =
        (signerDesignation != null && signerDesignation!.trim().isNotEmpty)
        ? signerDesignation!.trim()
        : (isAutoAdmin
              ? SkinSyncDefaultAdminSigner.resolveSignatureTitle(
                  fieldKey: field.effectiveFieldKey,
                  defaultValue: field.defaultValue,
                  placeholder: field.placeholder,
                )
              : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.verified_rounded,
              color: CustomColors.green,
              size: 16,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                isAutoAdmin
                    ? 'Pre-Signed • ${field.signerRole.label}'
                    : 'Signed • ${field.signerRole.label}',
                style: SkinSyncFormUi.textStyle(
                  size: 12,
                  weight: FontWeight.w600,
                  color: CustomColors.green,
                ),
              ),
            ),
            SkinSyncFormUi.badge(
              label: signatureBytes != null
                  ? 'Handwritten'
                  : (isAutoAdmin ? 'Auto-Signed' : 'Verified'),
              background: CustomColors.white,
              foreground: CustomColors.green,
              borderColor: CustomColors.green.withValues(alpha: 0.35),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (signatureBytes != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: CustomColors.green.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  height: 104,
                  width: double.infinity,
                  child: Image.memory(
                    signatureBytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
                if (effectiveDesignation != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Divider(
                    height: 1,
                    color: CustomColors.divider.withValues(alpha: 0.8),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    effectiveDesignation,
                    style: SkinSyncFormUi.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                      color: CustomColors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          )
        else if (legacyStamp != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: CustomColors.green.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  legacyStamp,
                  style: const TextStyle(
                    fontFamily: CustomFonts.instrumentSerifFontFamily,
                    package: CustomFonts.packageName,
                    fontSize: 28,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w400,
                    color: CustomColors.navy,
                    letterSpacing: 0.4,
                    height: 1.15,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Divider(
                  height: 1,
                  color: CustomColors.divider.withValues(alpha: 0.8),
                ),
                if (effectiveDesignation != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    effectiveDesignation,
                    style: SkinSyncFormUi.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                      color: CustomColors.grey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildUnsignedPrompt() {
    return SizedBox(
      height: 92,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              isReadOnly ? Icons.lock_outline_rounded : Icons.draw_outlined,
              color: CustomColors.grey,
              size: 24,
            ),
            const SizedBox(height: 6),
            Text(
              isReadOnly
                  ? 'No Signature Recorded (${field.signerRole.label})'
                  : 'Tap here to sign (${field.signerRole.label})',
              style: SkinSyncFormUi.textStyle(
                size: 13,
                weight: FontWeight.w500,
                color: CustomColors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
