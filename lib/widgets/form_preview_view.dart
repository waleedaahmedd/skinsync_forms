import 'dart:typed_data';

import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../bindings/binding_resolver.dart';
import '../catalog/form_widget_catalog.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import '../models/form_submission.dart';
import 'form_renderer.dart';
import 'form_ui_tokens.dart';
import 'signed_pdf_viewer.dart';

/// Unified Interactive App Preview & Live Signed PDF View for SkinSync
/// (`skinsync_admin` & `skinsync_clinic`).
///
/// Renders the exact same [SkinSyncFormRenderer] and [SkinSyncSignedPdfViewer]
/// that Patients and Providers experience in mobile apps, with an audience role
/// switcher, mobile device viewport frame, interactive signing/submission test,
/// and instant signed PDF preview.
class SkinSyncFormPreview extends StatefulWidget {
  const SkinSyncFormPreview({
    required this.formDefinition,
    this.formContext,
    this.initialValues = const <String, dynamic>{},
    this.initialRole = FormAudienceRole.patient,
    this.initialTabIndex = 0,
    this.showHeaderBar = true,
    this.showMobileFrame = true,
    this.onViewConfiguration,
    this.onEditTap,
    this.onClose,
    this.onSubmissionResult,
    this.onDownloadPdf,
    this.onSharePdf,
    this.subtitle,
    super.key,
  });

  final FormDefinitionModel formDefinition;
  final FormContextHolder? formContext;
  final Map<String, dynamic> initialValues;
  final FormAudienceRole initialRole;

  /// `0` = Mobile App View, `1` = Signed PDF View.
  final int initialTabIndex;
  final bool showHeaderBar;
  final bool showMobileFrame;

  /// Optional callback opening the read-only Form Configuration summary dialog.
  final VoidCallback? onViewConfiguration;
  final VoidCallback? onEditTap;
  final VoidCallback? onClose;
  final ValueChanged<FormSubmissionResult>? onSubmissionResult;
  final ValueChanged<Uint8List>? onDownloadPdf;
  final ValueChanged<Uint8List>? onSharePdf;
  final String? subtitle;

  @override
  State<SkinSyncFormPreview> createState() => _SkinSyncFormPreviewState();
}

class _SkinSyncFormPreviewState extends State<SkinSyncFormPreview>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late FormAudienceRole _simulatedRole;
  final GlobalKey<SkinSyncFormRendererState> _rendererKey =
      GlobalKey<SkinSyncFormRendererState>();
  FormSubmissionResult? _latestSubmissionResult;
  Map<String, dynamic> _liveValues = <String, dynamic>{};

  FormContextHolder get _effectiveContext =>
      widget.formContext ?? FormWidgetLibraryCatalog.sampleFormContext();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    _simulatedRole = widget.initialRole;
    _liveValues = Map<String, dynamic>.from(widget.initialValues);
    _tabController.addListener(() {
      if (_tabController.index == 1 && !_tabController.indexIsChanging) {
        final state = _rendererKey.currentState;
        if (state != null) {
          setState(() {
            _latestSubmissionResult = state.buildSubmissionResult();
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleSubmitted(FormSubmissionResult result) {
    setState(() {
      _latestSubmissionResult = result;
      _liveValues = Map<String, dynamic>.from(result.answers);
    });
    widget.onSubmissionResult?.call(result);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Form validated & signed! Switching to Signed PDF preview...',
          style: SkinSyncFormUi.textStyle(
            size: 12.5,
            color: CustomColors.white,
          ),
        ),
        backgroundColor: CustomColors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
    _tabController.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final parsedTitle = FormsBindingResolver.parseTemplateString(
      widget.formDefinition.name,
      _effectiveContext,
    );
    final sku = widget.formDefinition.globalSku;

    return Container(
      color: SkinSyncFormUi.surfaceBg,
      child: Column(
        children: <Widget>[
          if (widget.showHeaderBar) _buildHeaderBar(parsedTitle, sku),
          _buildTabAndRoleBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: <Widget>[
                _buildMobilePreviewTab(),
                _buildPdfPreviewTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderBar(String title, String? sku) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: CustomColors.white,
        border: Border(bottom: BorderSide(color: CustomColors.divider)),
      ),
      child: Row(
        children: <Widget>[
          if (widget.onClose != null) ...<Widget>[
            IconButton(
              tooltip: 'Back',
              onPressed: widget.onClose,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: CustomColors.navy,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      title,
                      style: SkinSyncFormUi.textStyle(
                        size: 18,
                        weight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (sku != null && sku.trim().isNotEmpty)
                      SkinSyncFormUi.badge(label: sku.trim()),
                    SkinSyncFormUi.badge(
                      label: widget.formDefinition.version,
                      background: CustomColors.offWhite,
                      foreground: CustomColors.navy,
                      borderColor: CustomColors.divider,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.subtitle ??
                      '${widget.formDefinition.categoryLabel} • Sample entity keys bound for interactive preview',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w400,
                    color: CustomColors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (widget.onViewConfiguration != null) ...<Widget>[
            const SizedBox(width: 12),
            OutlinedButton.icon(
              key: const ValueKey<String>('preview_form_configuration_btn'),
              onPressed: widget.onViewConfiguration,
              style: OutlinedButton.styleFrom(
                foregroundColor: CustomColors.navy,
                backgroundColor: CustomColors.offWhite,
                side: const BorderSide(color: CustomColors.divider),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.tune_rounded,
                size: 17,
                color: CustomColors.purple,
              ),
              label: Text(
                'Form Configuration',
                style: SkinSyncFormUi.textStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: CustomColors.navy,
                ),
              ),
            ),
          ],
          if (widget.onEditTap != null) ...<Widget>[
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: widget.onEditTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: CustomColors.purple,
                side: const BorderSide(color: CustomColors.purple),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: Text(
                'Edit in Builder',
                style: SkinSyncFormUi.textStyle(
                  size: 13,
                  weight: FontWeight.w600,
                  color: CustomColors.purple,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabAndRoleBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: const BoxDecoration(
        color: CustomColors.white,
        border: Border(bottom: BorderSide(color: CustomColors.divider)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 680;
          final tabBar = TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: CustomColors.purple,
            unselectedLabelColor: CustomColors.grey,
            indicatorColor: CustomColors.purple,
            indicatorWeight: 2.5,
            dividerColor: Colors.transparent,
            labelStyle: SkinSyncFormUi.textStyle(
              size: 13,
              weight: FontWeight.w600,
              color: CustomColors.purple,
            ),
            unselectedLabelStyle: SkinSyncFormUi.textStyle(
              size: 13,
              weight: FontWeight.w500,
              color: CustomColors.grey,
            ),
            tabs: const <Tab>[
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.phone_iphone_rounded, size: 17),
                    SizedBox(width: 8),
                    Text('App Form View'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.picture_as_pdf_rounded, size: 17),
                    SizedBox(width: 8),
                    Text('Signed PDF View'),
                  ],
                ),
              ),
            ],
          );

          final rolePicker = Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Simulate Role:',
                style: SkinSyncFormUi.textStyle(
                  size: 12,
                  weight: FontWeight.w600,
                  color: CustomColors.grey,
                ),
              ),
              const SizedBox(width: 8),
              ...<FormAudienceRole>[
                FormAudienceRole.patient,
                FormAudienceRole.provider,
                FormAudienceRole.clinicStaff,
              ].map((role) {
                final selected = _simulatedRole == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      role.label,
                      style: SkinSyncFormUi.textStyle(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: selected
                            ? CustomColors.purple
                            : CustomColors.grey,
                      ),
                    ),
                    selected: selected,
                    selectedColor: CustomColors.lightPurple,
                    backgroundColor: CustomColors.offWhite,
                    side: BorderSide(
                      color: selected
                          ? CustomColors.purple
                          : CustomColors.divider,
                    ),
                    onSelected: (_) {
                      setState(() => _simulatedRole = role);
                    },
                  ),
                );
              }),
            ],
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                tabBar,
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: rolePicker,
                ),
              ],
            );
          }

          return Row(
            children: <Widget>[
              Expanded(child: tabBar),
              rolePicker,
            ],
          );
        },
      ),
    );
  }

  Widget _buildMobilePreviewTab() {
    final renderer = SkinSyncFormRenderer(
      key: _rendererKey,
      formDefinition: widget.formDefinition,
      formContext: _effectiveContext,
      initialValues: _liveValues,
      audienceRole: _simulatedRole,
      submitLabel: widget.formDefinition.submitLabel ?? 'Sign & Submit Preview',
      onValuesChanged: (vals) {
        _liveValues = vals;
      },
      onSubmissionResult: _handleSubmitted,
    );

    if (!widget.showMobileFrame) {
      return renderer;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return renderer;
        }
        return Center(
          child: Container(
            width: 440,
            margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: CustomColors.navy.withValues(alpha: 0.14),
                width: 6,
              ),
              boxShadow: CustomColors.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: CustomColors.navy,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.shield_outlined,
                          size: 15,
                          color: CustomColors.white,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SkinSync App Preview (${_simulatedRole.label})',
                            style: SkinSyncFormUi.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                              color: CustomColors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SkinSyncFormUi.badge(
                          label: widget.formDefinition.version,
                          background: CustomColors.purple,
                          foreground: CustomColors.white,
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: renderer),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPdfPreviewTab() {
    final result = _latestSubmissionResult;
    if (result != null) {
      return SkinSyncSignedPdfViewer.fromSubmissionResult(
        result: result,
        showHeader: true,
        onDownload: widget.onDownloadPdf,
        onShare: widget.onSharePdf,
      );
    }

    final liveSub = FormSubmissionModel(
      submissionId: 'preview_${widget.formDefinition.id}',
      templateId: widget.formDefinition.id,
      templateVersion: widget.formDefinition.version,
      status: FormSubmissionStatus.signed,
      submittedByRole: _simulatedRole,
      submittedAt: DateTime.now(),
      responses: Map<String, dynamic>.from(_liveValues),
    );

    return SkinSyncSignedPdfViewer(
      formDefinition: widget.formDefinition,
      submission: liveSub,
      formContext: _effectiveContext,
      subtitle: 'Live A4 MedSpa PDF generated from current form schema & answers',
      onDownload: widget.onDownloadPdf,
      onShare: widget.onSharePdf,
    );
  }
}
