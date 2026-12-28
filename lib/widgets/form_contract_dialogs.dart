import 'package:flutter/services.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../engine/form_contract_validator.dart';
import '../models/form_schema.dart';
import 'form_ui_tokens.dart';

/// Shared JSON Import / Export & Cross-App Contract Validation Dialog for
/// Admin Portal and Clinic Portal.
class SkinSyncFormContractDialog extends StatefulWidget {
  const SkinSyncFormContractDialog({
    required this.form,
    this.initialImportMode = false,
    this.onImportForm,
    this.onPickJsonFile,
    super.key,
  });

  final FormDefinitionModel form;
  final bool initialImportMode;
  final ValueChanged<FormDefinitionModel>? onImportForm;

  /// Optional host file-picker hook returning raw `.json` / `.md` file contents.
  final Future<String?> Function()? onPickJsonFile;

  @override
  State<SkinSyncFormContractDialog> createState() =>
      _SkinSyncFormContractDialogState();
}

class _SkinSyncFormContractDialogState
    extends State<SkinSyncFormContractDialog> {
  late bool _importMode;
  final TextEditingController _importController = TextEditingController();
  String? _importError;
  FormDefinitionModel? _parsedPreview;

  @override
  void initState() {
    super.initState();
    _importMode = widget.initialImportMode;
  }

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  void _tryParseInput(String raw) {
    if (raw.trim().isEmpty) {
      setState(() {
        _importError = null;
        _parsedPreview = null;
      });
      return;
    }
    try {
      final parsed = FormSchemaJsonImporter.parse(raw);
      setState(() {
        _parsedPreview = parsed;
        _importError = null;
      });
    } catch (e) {
      setState(() {
        _parsedPreview = null;
        _importError = e.toString().replaceFirst('FormatException: ', '');
      });
    }
  }

  Future<void> _handlePickFile() async {
    final picker = widget.onPickJsonFile;
    if (picker == null) return;
    final contents = await picker();
    if (contents != null && contents.trim().isNotEmpty && mounted) {
      _importController.text = contents;
      _tryParseInput(contents);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prettyJson = FormSchemaJsonImporter.toPrettyJson(widget.form);
    final issues = FormContractValidator.validate(widget.form);
    final previewIssues = _parsedPreview != null
        ? FormContractValidator.validate(_parsedPreview!)
        : const <String>[];

    return Dialog(
      backgroundColor: CustomColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
        child: Column(
          children: <Widget>[
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: CustomColors.divider)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    _importMode
                        ? Icons.file_open_outlined
                        : Icons.fact_check_outlined,
                    color: CustomColors.purple,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _importMode
                          ? 'Import Form JSON / Markdown Spec'
                          : 'Schema Contract Check & JSON Export',
                      style: SkinSyncFormUi.textStyle(
                        size: 16,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.onImportForm != null)
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<bool>>[
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('Contract & JSON'),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('Import JSON'),
                        ),
                      ],
                      selected: <bool>{_importMode},
                      onSelectionChanged: (sel) {
                        setState(() => _importMode = sel.first);
                      },
                    ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _importMode
                    ? _buildImportBody(previewIssues)
                    : _buildContractBody(issues, prettyJson),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: CustomColors.divider)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  if (!_importMode)
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: prettyJson));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Form JSON copied to clipboard.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy JSON'),
                    ),
                  if (_importMode && widget.onPickJsonFile != null) ...<Widget>[
                    OutlinedButton.icon(
                      onPressed: _handlePickFile,
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Load .json / .md File'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                  if (_importMode && widget.onImportForm != null) ...<Widget>[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _parsedPreview == null
                          ? null
                          : () {
                              widget.onImportForm!(_parsedPreview!);
                              Navigator.of(context).pop();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CustomColors.purple,
                        foregroundColor: CustomColors.white,
                      ),
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: const Text('Apply to Builder'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContractBody(List<String> issues, String prettyJson) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: issues.isEmpty
                ? CustomColors.lightGreen
                : CustomColors.lightYellow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: issues.isEmpty
                  ? CustomColors.green.withValues(alpha: 0.4)
                  : CustomColors.yellow.withValues(alpha: 0.4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    issues.isEmpty
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    size: 18,
                    color: issues.isEmpty
                        ? CustomColors.green
                        : CustomColors.yellow,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    issues.isEmpty
                        ? 'Schema contract passed (${widget.form.sections.length} sections, ${widget.form.fieldCount} fields)'
                        : '${issues.length} contract issue(s) found',
                    style: SkinSyncFormUi.textStyle(
                      size: 13,
                      weight: FontWeight.w600,
                      color: issues.isEmpty
                          ? CustomColors.green
                          : CustomColors.yellow,
                    ),
                  ),
                ],
              ),
              if (issues.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                ...issues.map(
                  (msg) => Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      '• $msg',
                      style: SkinSyncFormUi.textStyle(
                        size: 12,
                        color: CustomColors.navy,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CustomColors.offWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CustomColors.divider),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                prettyJson,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  color: CustomColors.navy,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImportBody(List<String> previewIssues) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Paste a FormDefinitionModel JSON payload or a Markdown template containing a ```json block:',
          style: SkinSyncFormUi.textStyle(size: 12.5, color: CustomColors.grey),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: TextField(
            controller: _importController,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: SkinSyncFormUi.inputDecoration(
              hintText: '{ "name": "...", "sections": [ ... ] }',
            ),
            onChanged: _tryParseInput,
          ),
        ),
        if (_importError != null) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            _importError!,
            style: SkinSyncFormUi.textStyle(
              size: 12,
              weight: FontWeight.w600,
              color: CustomColors.red,
            ),
          ),
        ] else if (_parsedPreview != null) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CustomColors.lightGreen,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Parsed "${_parsedPreview!.name}" (${_parsedPreview!.version}) — '
              '${_parsedPreview!.sections.length} sections, ${_parsedPreview!.fieldCount} fields'
              '${previewIssues.isEmpty ? ' • 0 contract issues' : ' • ${previewIssues.length} warning(s)'}'
              '${widget.form.id != null ? ' • Updates existing form #${widget.form.id}' : ''}',
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
                color: CustomColors.green,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Shared Version History & Snapshot Diff Dialog for Admin Portal and Clinic Portal.
class SkinSyncFormVersionHistoryDialog extends StatefulWidget {
  const SkinSyncFormVersionHistoryDialog({
    required this.form,
    this.onRestoreVersion,
    this.onLoadVersions,
    super.key,
  });

  final FormDefinitionModel form;
  final ValueChanged<FormVersionHistoryEntry>? onRestoreVersion;

  /// Optional async loader fetching persistent server snapshots from
  /// `GET /api/{admin|clinic}/forms/:id/versions`.
  final Future<List<FormVersionHistoryEntry>> Function()? onLoadVersions;

  @override
  State<SkinSyncFormVersionHistoryDialog> createState() =>
      _SkinSyncFormVersionHistoryDialogState();
}

class _SkinSyncFormVersionHistoryDialogState
    extends State<SkinSyncFormVersionHistoryDialog> {
  List<FormVersionHistoryEntry> _entries = const <FormVersionHistoryEntry>[];
  bool _loading = false;
  String? _loadError;
  final Set<String> _expandedDiffIds = <String>{};

  @override
  void initState() {
    super.initState();
    _entries = _fallbackEntries();
    if (widget.onLoadVersions != null) {
      _fetchServerVersions();
    }
  }

  List<FormVersionHistoryEntry> _fallbackEntries() {
    if (widget.form.versionHistory.isNotEmpty) {
      return widget.form.versionHistory;
    }
    return <FormVersionHistoryEntry>[
      FormVersionHistoryEntry(
        versionId: widget.form.versionId ?? 'ver_current',
        versionNumber: widget.form.version,
        status: widget.form.status,
        updatedAt:
            widget.form.updatedAt ?? widget.form.createdAt ?? DateTime.now(),
        updatedBy: widget.form.updatedBy ?? widget.form.createdBy ?? 'Author',
        notes:
            widget.form.changeNotes?.trim().isNotEmpty == true
                ? widget.form.changeNotes!.trim()
                : (widget.form.status == FormStatus.published
                      ? 'Active published template locked for signed submissions.'
                      : 'Current working draft template.'),
        fieldCount: widget.form.fieldCount,
        sectionCount: widget.form.sections.length,
        deliveryPolicySnapshot: widget.form.deliveryPolicy,
        signingPolicySnapshot: widget.form.signingPolicy,
        sectionsSnapshot: widget.form.sections,
      ),
    ];
  }

  Future<void> _fetchServerVersions() async {
    final loader = widget.onLoadVersions;
    if (loader == null) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await loader();
      if (!mounted) return;
      setState(() {
        _entries = fetched.isNotEmpty ? fetched : _fallbackEntries();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = months[(local.month - 1).clamp(0, 11)];
    final day = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$m $day, ${local.year} • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: CustomColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 580),
        child: Column(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: CustomColors.divider)),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.history_rounded,
                    color: CustomColors.purple,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Version History & Snapshots',
                          style: SkinSyncFormUi.textStyle(
                            size: 16,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${widget.form.name} • ${_entries.length} snapshot(s)',
                          style: SkinSyncFormUi.textStyle(
                            size: 11.5,
                            color: CustomColors.grey,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (widget.onLoadVersions != null)
                    IconButton(
                      tooltip: 'Refresh version history',
                      onPressed: _loading ? null : _fetchServerVersions,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                    ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: CustomColors.purple,
              ),
            if (_loadError != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                color: CustomColors.lightYellow,
                child: Text(
                  'Showing local snapshot (could not load server history: $_loadError)',
                  style: SkinSyncFormUi.textStyle(
                    size: 11.5,
                    color: CustomColors.navy,
                  ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final entry = _entries[index];
                  final older = index + 1 < _entries.length
                      ? _entries[index + 1]
                      : null;
                  final diff = older != null
                      ? FormVersionDiffSummary.compare(
                          older: older,
                          newer: entry,
                        )
                      : null;
                  final diffKey = '${entry.versionId}_$index';
                  final isExpanded = _expandedDiffIds.contains(diffKey);

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: index == 0
                          ? CustomColors.lightPurple.withValues(alpha: 0.25)
                          : CustomColors.offWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: index == 0
                            ? CustomColors.purple.withValues(alpha: 0.35)
                            : CustomColors.divider,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        entry.versionNumber,
                                        style: SkinSyncFormUi.textStyle(
                                          size: 14,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      if (index == 0)
                                        SkinSyncFormUi.badge(
                                          label: 'LATEST',
                                          background: CustomColors.purple,
                                          foreground: CustomColors.white,
                                        ),
                                      SkinSyncFormUi.badge(
                                        label: entry.status.label.toUpperCase(),
                                        background:
                                            entry.status == FormStatus.published
                                            ? CustomColors.lightGreen
                                            : CustomColors.lightPurple,
                                        foreground:
                                            entry.status == FormStatus.published
                                            ? CustomColors.green
                                            : CustomColors.purple,
                                      ),
                                      if (entry.deliveryPolicySnapshot != null)
                                        SkinSyncFormUi.badge(
                                          label: entry
                                              .deliveryPolicySnapshot!
                                              .shortBadgeLabel,
                                          background: CustomColors.white,
                                          foreground: CustomColors.navy,
                                          borderColor: CustomColors.divider,
                                        ),
                                      Text(
                                        '${entry.sectionCount > 0 ? entry.sectionCount : entry.sectionsSnapshot.length} sections • ${entry.fieldCount} fields',
                                        style: SkinSyncFormUi.textStyle(
                                          size: 11.5,
                                          color: CustomColors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Updated by ${entry.updatedBy} • ${_formatDateTime(entry.updatedAt)}',
                                    style: SkinSyncFormUi.textStyle(
                                      size: 11.5,
                                      weight: FontWeight.w500,
                                      color: CustomColors.darkGrey,
                                    ),
                                  ),
                                  if (entry.notes != null &&
                                      entry.notes!.trim().isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      entry.notes!.trim(),
                                      style: SkinSyncFormUi.textStyle(
                                        size: 12,
                                        color: CustomColors.grey,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                if (widget.onRestoreVersion != null &&
                                    entry.sectionsSnapshot.isNotEmpty &&
                                    index > 0)
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      widget.onRestoreVersion!(entry);
                                      Navigator.of(context).pop();
                                    },
                                    icon: const Icon(
                                      Icons.restore_rounded,
                                      size: 15,
                                    ),
                                    label: const Text('Restore'),
                                  ),
                                if (diff != null && diff.hasChanges)
                                  TextButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        if (isExpanded) {
                                          _expandedDiffIds.remove(diffKey);
                                        } else {
                                          _expandedDiffIds.add(diffKey);
                                        }
                                      });
                                    },
                                    icon: Icon(
                                      isExpanded
                                          ? Icons.expand_less_rounded
                                          : Icons.compare_arrows_rounded,
                                      size: 15,
                                    ),
                                    label: Text(
                                      isExpanded
                                          ? 'Hide Changes'
                                          : 'Changes vs ${older!.versionNumber}',
                                      style: SkinSyncFormUi.textStyle(
                                        size: 11.5,
                                        weight: FontWeight.w600,
                                        color: CustomColors.purple,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (isExpanded && diff != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: CustomColors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: CustomColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (final p in diff.policyChanges)
                                  _diffRow(
                                    prefix: '•',
                                    color: CustomColors.purple,
                                    text: p,
                                  ),
                                for (final a in diff.addedFields)
                                  _diffRow(
                                    prefix: '+',
                                    color: CustomColors.green,
                                    text: 'Added field: $a',
                                  ),
                                for (final m in diff.modifiedFields)
                                  _diffRow(
                                    prefix: '~',
                                    color: CustomColors.navy,
                                    text: 'Updated field: $m',
                                  ),
                                for (final r in diff.removedFields)
                                  _diffRow(
                                    prefix: '-',
                                    color: CustomColors.red,
                                    text: 'Removed field: $r',
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _diffRow({
    required String prefix,
    required Color color,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 14,
            child: Text(
              prefix,
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: SkinSyncFormUi.textStyle(
                size: 11.5,
                color: CustomColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
