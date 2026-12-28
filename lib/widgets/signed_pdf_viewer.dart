import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../catalog/form_widget_catalog.dart';
import '../engine/profile_sharing_subset_filter.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import '../pdf/medspa_pdf_generator.dart';
import 'form_ui_tokens.dart';

/// Shared Signed Document PDF Viewer for all SkinSync apps
/// (`skinsync_admin`, `skinsync_clinic`, `skinsync_ai`, `skinsync_ai_crm`).
///
/// Supports three zero-networking input modes:
/// 1. Pre-rendered [pdfBytes] downloaded by the host app.
/// 2. Live generation from [formDefinition] + [submission] + [formContext].
/// 3. Direct [SkinSyncSignedPdfViewer.fromSubmissionResult] right after signing.
class SkinSyncSignedPdfViewer extends StatefulWidget {
  const SkinSyncSignedPdfViewer({
    this.pdfBytes,
    this.formDefinition,
    this.submission,
    this.formContext,
    this.title,
    this.subtitle,
    this.documentBadge,
    this.versionBadge,
    this.showHeader = true,
    this.allowPrint = true,
    this.allowShare = true,
    this.onClose,
    this.onDownload,
    this.onShare,
    this.headerTrailing,
    this.sharingScopes,
    this.stampedClinicName,
    super.key,
  }) : assert(
         pdfBytes != null || formDefinition != null,
         'Either pdfBytes or formDefinition must be provided.',
       );

  factory SkinSyncSignedPdfViewer.fromSubmissionResult({
    required FormSubmissionResult result,
    bool showHeader = true,
    bool allowPrint = true,
    bool allowShare = true,
    VoidCallback? onClose,
    ValueChanged<Uint8List>? onDownload,
    ValueChanged<Uint8List>? onShare,
    Widget? headerTrailing,
    ProfileSharingScopeSet? sharingScopes,
    String? stampedClinicName,
    Key? key,
  }) {
    return SkinSyncSignedPdfViewer(
      key: key,
      formDefinition: result.formDefinition,
      submission: result.submission,
      formContext: result.formContext,
      title: result.formDefinition.name,
      documentBadge: result.formDefinition.globalSku,
      versionBadge: result.formDefinition.version,
      showHeader: showHeader,
      allowPrint: allowPrint,
      allowShare: allowShare,
      onClose: onClose,
      onDownload: onDownload,
      onShare: onShare,
      headerTrailing: headerTrailing,
      sharingScopes: sharingScopes,
      stampedClinicName: stampedClinicName,
    );
  }

  final Uint8List? pdfBytes;
  final FormDefinitionModel? formDefinition;
  final FormSubmissionModel? submission;
  final FormContextHolder? formContext;
  final String? title;
  final String? subtitle;
  final String? documentBadge;
  final String? versionBadge;
  final bool showHeader;
  final bool allowPrint;
  final bool allowShare;
  final VoidCallback? onClose;

  /// Optional host callback for custom file download / saving.
  /// If omitted, defaults to `Printing.sharePdf`.
  final ValueChanged<Uint8List>? onDownload;

  /// Optional host callback for custom sharing.
  /// If omitted, defaults to `Printing.sharePdf`.
  final ValueChanged<Uint8List>? onShare;
  final Widget? headerTrailing;

  /// Optional patient profile sharing scope filter (`v1.1`). When provided on
  /// `SS-NPI-V12` intake documents, live PDF generation applies
  /// [ProfileSharingSubsetFilter] and redacts all withheld sections/fields.
  final ProfileSharingScopeSet? sharingScopes;

  /// Optional clinic name stamped onto a clinic-scoped copy of an intake PDF
  /// without mutating the patient's master intake record.
  final String? stampedClinicName;

  @override
  State<SkinSyncSignedPdfViewer> createState() =>
      _SkinSyncSignedPdfViewerState();
}

class _SkinSyncSignedPdfViewerState extends State<SkinSyncSignedPdfViewer> {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 4.0;
  static const double _zoomStep = 0.5;

  final TransformationController _transformationController =
      TransformationController();
  double _zoomLevel = _minZoom;
  Size _viewportSize = Size.zero;
  TapDownDetails? _doubleTapDetails;
  Uint8List? _cachedBytes;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformChanged);
    _transformationController.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final nextScale = _transformationController.value
        .getMaxScaleOnAxis()
        .clamp(_minZoom, _maxZoom);
    if (mounted && (nextScale - _zoomLevel).abs() > 0.01) {
      setState(() => _zoomLevel = nextScale);
    }
  }

  void _setZoom(double targetScale, {Offset? focalPoint}) {
    final clamped = targetScale.clamp(_minZoom, _maxZoom);
    if (clamped <= _minZoom + 0.01) {
      _transformationController.value = Matrix4.identity();
      if (mounted && _zoomLevel != _minZoom) {
        setState(() => _zoomLevel = _minZoom);
      }
      return;
    }

    final width = _viewportSize.width;
    final height = _viewportSize.height;
    final current = _transformationController.value;
    final currentScale = current.getMaxScaleOnAxis().clamp(_minZoom, _maxZoom);
    final currentTx = current.storage[12];
    final currentTy = current.storage[13];

    final fx = focalPoint?.dx ?? (width / 2);
    final fy = focalPoint?.dy ?? (height / 2);

    final contentX = (fx - currentTx) / currentScale;
    final contentY = (fy - currentTy) / currentScale;

    var nextTx = fx - contentX * clamped;
    var nextTy = fy - contentY * clamped;
    if (width > 0 && height > 0) {
      nextTx = nextTx.clamp(width * (1 - clamped), 0.0);
      nextTy = nextTy.clamp(height * (1 - clamped), 0.0);
    }

    final matrix = Matrix4.identity()
      ..setEntry(0, 0, clamped)
      ..setEntry(1, 1, clamped)
      ..setEntry(0, 3, nextTx)
      ..setEntry(1, 3, nextTy);

    _transformationController.value = matrix;
    if (mounted) {
      setState(() => _zoomLevel = clamped);
    }
  }

  void _handleDoubleTap() {
    if (_zoomLevel > _minZoom + 0.05) {
      _setZoom(_minZoom);
    } else {
      _setZoom(2.0, focalPoint: _doubleTapDetails?.localPosition);
    }
  }

  String get _effectiveTitle =>
      widget.title ?? widget.formDefinition?.name ?? 'Signed Form Document';

  String get _effectiveFileName {
    final safe = _effectiveTitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final sku = widget.documentBadge ?? widget.formDefinition?.globalSku;
    final prefix = (sku != null && sku.trim().isNotEmpty)
        ? '${sku.trim().toLowerCase()}_'
        : '';
    return '$prefix${safe.isEmpty ? 'skinsync_form' : safe}.pdf';
  }

  @override
  void didUpdateWidget(covariant SkinSyncSignedPdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pdfBytes != widget.pdfBytes ||
        oldWidget.formDefinition != widget.formDefinition ||
        oldWidget.submission != widget.submission ||
        oldWidget.formContext != widget.formContext ||
        oldWidget.sharingScopes != widget.sharingScopes ||
        oldWidget.stampedClinicName != widget.stampedClinicName) {
      _cachedBytes = null;
      _transformationController.value = Matrix4.identity();
      _zoomLevel = _minZoom;
    }
  }

  Future<Uint8List> _buildPdfBytes(PdfPageFormat format) async {
    if (widget.pdfBytes != null) {
      _cachedBytes = widget.pdfBytes;
      return widget.pdfBytes!;
    }
    final form = widget.formDefinition!;
    final ctx = widget.formContext ?? FormWidgetLibraryCatalog.sampleFormContext();
    final sub =
        widget.submission ??
        FormSubmissionModel(
          templateId: form.id,
          templateVersion: form.version,
          status: FormSubmissionStatus.signed,
          submittedAt: DateTime.now(),
        );
    final bytes = await MedSpaPdfGenerator.generateFormPdf(
      formDefinition: form,
      submission: sub,
      formContext: ctx,
      sharingScopes: widget.sharingScopes,
      stampedClinicName: widget.stampedClinicName,
    );
    _cachedBytes = bytes;
    return bytes;
  }

  Future<Uint8List> _ensureBytes() async {
    if (_cachedBytes != null) return _cachedBytes!;
    return _buildPdfBytes(PdfPageFormat.a4);
  }

  Future<void> _handlePrint() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await Printing.layoutPdf(
        name: _effectiveFileName,
        onLayout: _buildPdfBytes,
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleShareOrDownload({required bool isDownload}) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final bytes = await _ensureBytes();
      if (isDownload && widget.onDownload != null) {
        widget.onDownload!(bytes);
      } else if (!isDownload && widget.onShare != null) {
        widget.onShare!(bytes);
      } else {
        await Printing.sharePdf(bytes: bytes, filename: _effectiveFileName);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sku = widget.documentBadge ?? widget.formDefinition?.globalSku;
    final ver = widget.versionBadge ?? widget.formDefinition?.version;
    final isSigned =
        widget.submission?.status == FormSubmissionStatus.signed ||
        (widget.submission?.signatures.isNotEmpty ?? false);

    return Container(
      color: SkinSyncFormUi.surfaceBg,
      child: Column(
        children: <Widget>[
          if (widget.showHeader)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: CustomColors.white,
                border: Border(
                  bottom: BorderSide(color: CustomColors.divider),
                ),
              ),
              child: Row(
                children: <Widget>[
                  if (widget.onClose != null) ...<Widget>[
                    IconButton(
                      tooltip: 'Close PDF Viewer',
                      onPressed: widget.onClose,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: CustomColors.navy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: CustomColors.lightPurple,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: CustomColors.purple,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              _effectiveTitle,
                              style: SkinSyncFormUi.textStyle(
                                size: 15,
                                weight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (sku != null && sku.trim().isNotEmpty)
                              SkinSyncFormUi.badge(label: sku.trim()),
                            if (ver != null && ver.trim().isNotEmpty)
                              SkinSyncFormUi.badge(
                                label: ver.trim(),
                                background: CustomColors.offWhite,
                                foreground: CustomColors.navy,
                                borderColor: CustomColors.divider,
                              ),
                            if (isSigned)
                              SkinSyncFormUi.badge(
                                label: 'SIGNED & LOCKED',
                                background: CustomColors.lightGreen,
                                foreground: CustomColors.green,
                                icon: Icons.verified_rounded,
                              ),
                          ],
                        ),
                        if (widget.subtitle != null &&
                            widget.subtitle!.trim().isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle!,
                            style: SkinSyncFormUi.textStyle(
                              size: 11.5,
                              color: CustomColors.grey,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (widget.headerTrailing != null) ...<Widget>[
                    widget.headerTrailing!,
                    const SizedBox(width: 8),
                  ],
                  if (widget.allowPrint)
                    OutlinedButton.icon(
                      onPressed: _isBusy ? null : _handlePrint,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CustomColors.navy,
                        side: const BorderSide(color: CustomColors.divider),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.print_outlined, size: 16),
                      label: Text(
                        'Print',
                        style: SkinSyncFormUi.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (widget.allowShare) ...<Widget>[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => _handleShareOrDownload(
                              isDownload: widget.onDownload != null,
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CustomColors.purple,
                        foregroundColor: CustomColors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: Icon(
                        widget.onDownload != null
                            ? Icons.download_rounded
                            : Icons.ios_share_rounded,
                        size: 16,
                      ),
                      label: Text(
                        widget.onDownload != null ? 'Download PDF' : 'Share PDF',
                        style: SkinSyncFormUi.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: CustomColors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                _viewportSize = constraints.biggest;
                return Stack(
                  children: <Widget>[
                    GestureDetector(
                      onDoubleTapDown: (TapDownDetails details) {
                        _doubleTapDetails = details;
                      },
                      onDoubleTap: _handleDoubleTap,
                      child: InteractiveViewer(
                        transformationController: _transformationController,
                        minScale: _minZoom,
                        maxScale: _maxZoom,
                        panEnabled: _zoomLevel > _minZoom + 0.01,
                        scaleEnabled: true,
                        child: PdfPreview(
                          key: ValueKey<String>(
                            '${widget.formDefinition?.id}_${widget.formDefinition?.version}_${widget.submission?.submissionId}_${widget.pdfBytes?.length ?? 0}',
                          ),
                          build: _buildPdfBytes,
                          initialPageFormat: PdfPageFormat.a4,
                          canChangePageFormat: false,
                          canChangeOrientation: false,
                          canDebug: false,
                          allowPrinting: widget.allowPrint,
                          allowSharing: widget.allowShare,
                          useActions: !widget.showHeader,
                          maxPageWidth: 760,
                          pdfFileName: _effectiveFileName,
                          scrollViewDecoration: const BoxDecoration(
                            color: SkinSyncFormUi.surfaceBg,
                          ),
                          loadingWidget: const Center(
                            child: CircularProgressIndicator(
                              color: CustomColors.purple,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: SafeArea(
                        top: false,
                        left: false,
                        child: _buildZoomControls(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZoomControls() {
    final canZoomOut = _zoomLevel > _minZoom + 0.01;
    final canZoomIn = _zoomLevel < _maxZoom - 0.01;

    return Material(
      color: CustomColors.white.withValues(alpha: 0.95),
      elevation: 4,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: CustomColors.divider),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: 'Zoom out',
              onPressed: canZoomOut
                  ? () => _setZoom(_zoomLevel - _zoomStep)
                  : null,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(
                Icons.remove_rounded,
                size: 20,
                color: canZoomOut ? CustomColors.navy : CustomColors.grey,
              ),
            ),
            InkWell(
              onTap: canZoomOut ? () => _setZoom(_minZoom) : null,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  '${(_zoomLevel * 100).round()}%',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                    color: CustomColors.navy,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Zoom in',
              onPressed: canZoomIn
                  ? () => _setZoom(_zoomLevel + _zoomStep)
                  : null,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(
                Icons.add_rounded,
                size: 20,
                color: canZoomIn ? CustomColors.navy : CustomColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
