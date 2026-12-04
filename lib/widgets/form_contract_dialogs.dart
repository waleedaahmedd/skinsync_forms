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
              '${previewIssues.isEmpty ? ' • 0 contract issues' : ' • ${previewIssues.length} warning(s)'}',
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

/// Shared Version History Snapshot Dialog for Admin Portal and Clinic Portal.
class SkinSyncFormVersionHistoryDialog extends StatelessWidget {
  const SkinSyncFormVersionHistoryDialog({
    required this.form,
    this.onRestoreVersion,
    super.key,
  });

  final FormDefinitionModel form;
  final ValueChanged<FormVersionHistoryEntry>? onRestoreVersion;

  List<FormVersionHistoryEntry> _entries() {
    if (form.versionHistory.isNotEmpty) {
      return form.versionHistory;
    }
    return <FormVersionHistoryEntry>[
      FormVersionHistoryEntry(
        versionId: form.versionId ?? 'ver_current',
        versionNumber: form.version,
        status: form.status,
        updatedAt: form.updatedAt ?? form.createdAt ?? DateTime.now(),
        updatedBy: form.updatedBy ?? form.createdBy ?? 'Author',
        notes: form.status == FormStatus.published
            ? 'Active published template locked for signed submissions.'
            : 'Current working draft template.',
        fieldCount: form.fieldCount,
        sectionsSnapshot: form.sections,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries();
    return Dialog(
      backgroundColor: CustomColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 520),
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
                    child: Text(
                      'Version History & Snapshots',
                      style: SkinSyncFormUi.textStyle(
                        size: 16,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: CustomColors.offWhite,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: CustomColors.divider),
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    entry.versionNumber,
                                    style: SkinSyncFormUi.textStyle(
                                      size: 14,
                                      weight: FontWeight.w700,
                                    ),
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
                                  Text(
                                    '${entry.fieldCount} fields',
                                    style: SkinSyncFormUi.textStyle(
                                      size: 11.5,
                                      color: CustomColors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entry.notes ?? '',
                                style: SkinSyncFormUi.textStyle(
                                  size: 12,
                                  color: CustomColors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (onRestoreVersion != null &&
                            entry.sectionsSnapshot.isNotEmpty)
                          OutlinedButton(
                            onPressed: () {
                              onRestoreVersion!(entry);
                              Navigator.of(context).pop();
                            },
                            child: const Text('Restore'),
                          ),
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
}
