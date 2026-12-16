import 'package:flutter/services.dart';
import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_delivery_policy.dart';
import 'form_ui_tokens.dart';

/// Multi-App, Multi-Trigger Runtime Delivery & Re-Sign Policy editor rendered
/// inside the Form Configuration dialog and (optionally) `SkinSyncFormInspector`.
///
/// Trigger points are **100% backend-driven** (`GET /api/{admin|clinic}/forms/triggers`):
/// - Zero triggers selected → automatically `manual_only` (no extra toggle needed).
/// - Switch between Target App tabs (`Patient App`, `Clinic Portal`,
///   `Provider App`, `Admin Portal`) and toggle **one or more** backend trigger
///   points across one or multiple apps — or click **+ New Trigger** to register
///   a new runtime trigger key.
/// - Includes full **Signing Scope** descriptions in both the dropdown list and
///   inline helper text.
class SkinSyncFormDeliveryPolicyEditor extends StatefulWidget {
  const SkinSyncFormDeliveryPolicyEditor({
    required this.policy,
    required this.onChanged,
    this.allowPlatformTriggers = true,
    this.customTriggers = const <FormTriggerDefinition>[],
    this.isLoadingTriggers = false,
    this.onCreateCustomTrigger,
    super.key,
  });

  final FormDeliveryPolicy policy;
  final ValueChanged<FormDeliveryPolicy> onChanged;

  /// When `false` (Clinic Portal), `Admin Portal` is hidden unless already
  /// assigned on the form.
  final bool allowPlatformTriggers;

  /// Persisted trigger definitions fetched from the backend
  /// (`GET /api/{admin|clinic}/forms/triggers`).
  final List<FormTriggerDefinition> customTriggers;

  /// Shows a subtle loading indicator while backend triggers are being fetched.
  final bool isLoadingTriggers;

  /// Optional host callback invoked when the user creates a new trigger via the
  /// **+ New Trigger** modal. Should persist to backend and return the created
  /// [FormTriggerDefinition] (or `null` if cancelled/failed).
  final Future<FormTriggerDefinition?> Function(FormTriggerDefinition draft)?
      onCreateCustomTrigger;

  @override
  State<SkinSyncFormDeliveryPolicyEditor> createState() =>
      _SkinSyncFormDeliveryPolicyEditorState();
}

class _SkinSyncFormDeliveryPolicyEditorState
    extends State<SkinSyncFormDeliveryPolicyEditor> {
  static const List<int> _presetDays = <int>[30, 90, 180, 365];

  late FormTargetApp _selectedApp;

  @override
  void initState() {
    super.initState();
    _selectedApp = widget.policy.isAutomaticTrigger
        ? widget.policy.effectiveTargetApp
        : FormTargetApp.patientApp;
  }

  FormDeliveryPolicy get _policy => widget.policy;

  List<FormTargetApp> get _availableApps {
    if (widget.allowPlatformTriggers) return FormTargetApp.values;
    const clinicApps = <FormTargetApp>[
      FormTargetApp.patientApp,
      FormTargetApp.clinicPortal,
      FormTargetApp.providerApp,
    ];
    final extra = _policy.effectiveTargetApps
        .where((a) => !clinicApps.contains(a))
        .toList();
    if (extra.isEmpty) return clinicApps;
    return <FormTargetApp>[...clinicApps, ...extra];
  }

  List<FormTriggerDefinition> _triggersForApp(FormTargetApp app) {
    final list = List<FormTriggerDefinition>.from(
      FormTriggerDefinition.forApp(
        app,
        customTriggers: widget.customTriggers,
        allowPlatformTriggers: widget.allowPlatformTriggers,
      ),
    );
    // Preserve any already-bound trigger keys on this form even if not yet in
    // the backend registry list (e.g., legacy forms or offline preview).
    for (final binding in _policy.effectiveTriggers) {
      if (binding.targetApp != app) continue;
      final exists = list.any((t) => t.triggerKey == binding.normalizedKey);
      if (!exists) {
        list.add(
          FormTriggerDefinition(
            triggerKey: binding.normalizedKey,
            label: binding.displayLabel(widget.customTriggers),
            description: 'Configured trigger key (${binding.normalizedKey}).',
            targetApp: app,
            isSystem: false,
            defaultScope: _policy.scope,
            defaultFrequency: _policy.frequency,
            isBlocking: _policy.isBlocking,
          ),
        );
      }
    }
    return list;
  }

  IconData _appIcon(FormTargetApp app) {
    switch (app) {
      case FormTargetApp.patientApp:
        return Icons.person_outline_rounded;
      case FormTargetApp.clinicPortal:
        return Icons.local_hospital_outlined;
      case FormTargetApp.providerApp:
        return Icons.medical_services_outlined;
      case FormTargetApp.adminPortal:
        return Icons.admin_panel_settings_outlined;
    }
  }

  void _copyKey(BuildContext context, String triggerKey) {
    Clipboard.setData(ClipboardData(text: triggerKey));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text('Copied trigger key: $triggerKey'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openCreateTriggerDialog(
    BuildContext context,
    FormTargetApp activeApp,
  ) async {
    final callback = widget.onCreateCustomTrigger;
    if (callback == null) return;

    final existingKeys = <String>{
      for (final t in widget.customTriggers) t.triggerKey.toLowerCase(),
    };

    final draft = await showDialog<FormTriggerDefinition>(
      context: context,
      builder: (_) => _CreateCustomTriggerDialog(
        initialApp: activeApp,
        availableApps: _availableApps,
        existingKeys: existingKeys,
      ),
    );
    if (draft == null) return;

    final created = await callback(draft);
    if (created != null) {
      if (mounted) {
        setState(() => _selectedApp = created.targetApp);
      }
      widget.onChanged(_policy.toggleTrigger(created));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeApp = _selectedApp;
    final triggers = _triggersForApp(activeApp);
    final selectedBindings = _policy.effectiveTriggers;
    final showResignToggle =
        _policy.frequency != FormSigningFrequency.everyOccurrence;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Active Runtime Triggers Summary Bar (0 = Manual Only, 1+ = Multi-App Chips)
        _buildSelectedTriggersBar(context, selectedBindings),
        const SizedBox(height: 12),

        // Step 1: Target App Selector Tabs (with per-app active count badge)
        _fieldLabel(
          '1. Select Target App(s) — pick triggers across one or multiple apps',
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _availableApps.map((app) {
            final isSelected = app == activeApp;
            final count = _policy.triggerCountForApp(app);
            return InkWell(
              key: ValueKey<String>('target_app_${app.value}'),
              onTap: () => setState(() => _selectedApp = app),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? CustomColors.purple.withValues(alpha: 0.12)
                      : CustomColors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? CustomColors.purple
                        : (count > 0
                              ? CustomColors.purple.withValues(alpha: 0.4)
                              : CustomColors.divider),
                    width: isSelected ? 1.4 : 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      _appIcon(app),
                      size: 14,
                      color: isSelected || count > 0
                          ? CustomColors.purple
                          : CustomColors.darkGrey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      app.label,
                      style: SkinSyncFormUi.textStyle(
                        size: 12,
                        weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? CustomColors.purple
                            : CustomColors.darkGrey,
                      ),
                    ),
                    if (count > 0) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: CustomColors.purple,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: CustomColors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: 12),

        // Step 2: Backend Trigger Points Multi-Select List + "+ New Trigger"
        Row(
          children: <Widget>[
            Expanded(
              child: _fieldLabel('2. Trigger Points in ${activeApp.label}'),
            ),
            if (widget.onCreateCustomTrigger != null)
              InkWell(
                key: const ValueKey<String>('add_custom_trigger_btn'),
                onTap: () => _openCreateTriggerDialog(context, activeApp),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 13.5,
                        color: CustomColors.purple,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'New Trigger',
                        style: SkinSyncFormUi.textStyle(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: CustomColors.purple,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),

        if (widget.isLoadingTriggers && triggers.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CustomColors.divider),
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: CustomColors.purple,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Loading trigger points for ${activeApp.label}...',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    color: CustomColors.grey,
                  ),
                ),
              ],
            ),
          )
        else if (triggers.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CustomColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CustomColors.divider),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.bolt_outlined,
                  size: 18,
                  color: CustomColors.grey.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'No trigger points registered for ${activeApp.label} yet',
                        style: SkinSyncFormUi.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: CustomColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Leave empty for manual attachment only, or create a reusable runtime trigger key for ${activeApp.label}.',
                        style: SkinSyncFormUi.textStyle(
                          size: 11,
                          color: CustomColors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onCreateCustomTrigger != null) ...<Widget>[
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _openCreateTriggerDialog(context, activeApp),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CustomColors.purple,
                      side: const BorderSide(color: CustomColors.purple),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: Text(
                      'Add Trigger',
                      style: SkinSyncFormUi.textStyle(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: CustomColors.purple,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          Column(
            children: triggers.map((t) {
              final isChecked = _policy.hasTrigger(activeApp, t.triggerKey);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: isChecked
                      ? CustomColors.purple.withValues(alpha: 0.06)
                      : CustomColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: isChecked
                          ? CustomColors.purple.withValues(alpha: 0.55)
                          : CustomColors.divider,
                      width: isChecked ? 1.25 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey<String>(
                      'trigger_option_${activeApp.value}_${t.triggerKey}',
                    ),
                    onTap: () => widget.onChanged(_policy.toggleTrigger(t)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              isChecked
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: 18,
                              color: isChecked
                                  ? CustomColors.purple
                                  : CustomColors.grey,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      t.label,
                                      style: SkinSyncFormUi.textStyle(
                                        size: 12.5,
                                        weight: isChecked
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: CustomColors.navy,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: CustomColors.lightPurple,
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: CustomColors.purple.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        t.triggerKey,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: CustomColors.purple,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (t.description.trim().isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 3),
                                  Text(
                                    t.description.trim(),
                                    style: SkinSyncFormUi.textStyle(
                                      size: 11,
                                      color: CustomColors.grey,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Tooltip(
                            message: 'Copy trigger key',
                            child: InkWell(
                              onTap: () => _copyKey(context, t.triggerKey),
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: CustomColors.purple,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),

        const SizedBox(height: 12),

        // Step 3: Signing Scope (with full descriptions in menu & inline helper)
        _fieldLabel('Signing Scope'),
        const SizedBox(height: 5),
        DropdownButtonFormField<FormSigningScope>(
          key: ValueKey<String>('delivery_scope_${_policy.scope.value}'),
          initialValue: _policy.scope,
          isExpanded: true,
          itemHeight: null,
          decoration: SkinSyncFormUi.inputDecoration(),
          selectedItemBuilder: (context) => FormSigningScope.values
              .map(
                (s) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.label,
                    style: SkinSyncFormUi.textStyle(
                      size: 12.5,
                      weight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          items: FormSigningScope.values
              .map(
                (s) => DropdownMenuItem<FormSigningScope>(
                  value: s,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          s.label,
                          style: SkinSyncFormUi.textStyle(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: CustomColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.description,
                          style: SkinSyncFormUi.textStyle(
                            size: 11,
                            color: CustomColors.grey,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (next) {
            if (next == null) return;
            widget.onChanged(_policy.copyWith(scope: next));
          },
        ),
        const SizedBox(height: 4),
        Text(
          _policy.scope.description,
          style: SkinSyncFormUi.textStyle(
            size: 11,
            color: CustomColors.grey,
          ),
        ),
        const SizedBox(height: 12),

        // Step 4: Re-Sign Frequency
        _fieldLabel('Re-Sign Frequency'),
        const SizedBox(height: 5),
        DropdownButtonFormField<FormSigningFrequency>(
          key: ValueKey<String>('delivery_freq_${_policy.frequency.value}'),
          initialValue: _policy.frequency,
          isExpanded: true,
          decoration: SkinSyncFormUi.inputDecoration(),
          items: FormSigningFrequency.values
              .map(
                (f) => DropdownMenuItem<FormSigningFrequency>(
                  value: f,
                  child: Text(
                    f.label,
                    style: SkinSyncFormUi.textStyle(size: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (next) {
            if (next == null) return;
            widget.onChanged(
              _policy.copyWith(
                frequency: next,
                validForDays: next == FormSigningFrequency.everyNDays
                    ? (_policy.validForDays ?? 365)
                    : null,
                clearValidForDays: next != FormSigningFrequency.everyNDays,
                resignOnVersionBump: next == FormSigningFrequency.onceForever
                    ? false
                    : (next == FormSigningFrequency.oncePerVersion
                          ? true
                          : _policy.resignOnVersionBump),
              ),
            );
          },
        ),
        if (_policy.frequency == FormSigningFrequency.everyNDays) ...<Widget>[
          const SizedBox(height: 10),
          _fieldLabel('Valid For (Days)'),
          const SizedBox(height: 5),
          TextFormField(
            key: ValueKey<String>(
              'delivery_valid_days_${_policy.validForDays ?? 365}',
            ),
            initialValue: '${_policy.validForDays ?? 365}',
            keyboardType: TextInputType.number,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(hintText: '365'),
            onChanged: (raw) {
              final parsed = int.tryParse(raw.trim());
              if (parsed != null && parsed > 0) {
                widget.onChanged(_policy.copyWith(validForDays: parsed));
              }
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _presetDays.map((days) {
              final selected = (_policy.validForDays ?? 365) == days;
              final label = days == 365 ? '1 Year (365d)' : '${days}d';
              return InkWell(
                onTap: () =>
                    widget.onChanged(_policy.copyWith(validForDays: days)),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? CustomColors.lightPurple
                        : CustomColors.offWhite,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected
                          ? CustomColors.purple.withValues(alpha: 0.45)
                          : CustomColors.divider,
                    ),
                  ),
                  child: Text(
                    label,
                    style: SkinSyncFormUi.textStyle(
                      size: 11,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? CustomColors.purple
                          : CustomColors.darkGrey,
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ],
        if (showResignToggle) ...<Widget>[
          const SizedBox(height: 6),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Re-Sign on Version Bump',
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Prompt existing signers again whenever this form publishes a new version (e.g. v1.0 → v2.0).',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                color: CustomColors.grey,
              ),
            ),
            value: _policy.resignOnVersionBump,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) =>
                widget.onChanged(_policy.copyWith(resignOnVersionBump: val)),
          ),
        ],
        if (_policy.isAutomaticTrigger)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              'Block Workflow Until Signed',
              style: SkinSyncFormUi.textStyle(
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'User cannot proceed past any selected trigger until required signature(s) are completed.',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                color: CustomColors.grey,
              ),
            ),
            value: _policy.isBlocking,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) =>
                widget.onChanged(_policy.copyWith(isBlocking: val)),
          ),
        const SizedBox(height: 10),

        // Plain-English Rule Summary Card
        Container(
          key: const ValueKey<String>('delivery_policy_summary_card'),
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: CustomColors.lightPurple.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: CustomColors.purple.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: 15,
                  color: CustomColors.purple,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Runtime Rule Summary',
                      style: SkinSyncFormUi.textStyle(
                        size: 11,
                        weight: FontWeight.w700,
                        color: CustomColors.purple,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _policy.plainEnglishSummaryWith(widget.customTriggers),
                      style: SkinSyncFormUi.textStyle(
                        size: 11.5,
                        color: CustomColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSelectedTriggersBar(
    BuildContext context,
    List<FormTriggerBinding> selectedBindings,
  ) {
    if (selectedBindings.isEmpty) {
      return Container(
        key: const ValueKey<String>('manual_only_status_banner'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: CustomColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: CustomColors.divider),
        ),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.link_rounded,
              size: 16,
              color: CustomColors.darkGrey,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Manual Attachment Only',
                    style: SkinSyncFormUi.textStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: CustomColors.navy,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'No automatic triggers selected. Pick one or more trigger points below (across any app) to auto-prompt this form.',
                    style: SkinSyncFormUi.textStyle(
                      size: 11,
                      color: CustomColors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey<String>('selected_triggers_summary_bar'),
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: CustomColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: CustomColors.purple.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.bolt_rounded,
                size: 15,
                color: CustomColors.purple,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Active Runtime Triggers (${selectedBindings.length})',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w700,
                    color: CustomColors.navy,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey<String>('clear_all_triggers_btn'),
                onTap: () => widget.onChanged(_policy.clearTriggers()),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    'Clear All',
                    style: SkinSyncFormUi.textStyle(
                      size: 11,
                      weight: FontWeight.w600,
                      color: CustomColors.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selectedBindings.map((b) {
              final label = b.displayLabel(widget.customTriggers);
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: CustomColors.lightPurple.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CustomColors.purple.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      _appIcon(b.targetApp),
                      size: 13,
                      color: CustomColors.purple,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '${b.targetApp.label}: $label',
                            style: SkinSyncFormUi.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: CustomColors.navy,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: CustomColors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: CustomColors.purple.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: Text(
                              b.normalizedKey,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: CustomColors.purple,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Copy trigger key',
                      child: InkWell(
                        onTap: () => _copyKey(context, b.normalizedKey),
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 12.5,
                            color: CustomColors.purple,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Tooltip(
                      message: 'Remove trigger',
                      child: InkWell(
                        key: ValueKey<String>(
                          'remove_trigger_${b.targetApp.value}_${b.normalizedKey}',
                        ),
                        onTap: () => widget.onChanged(_policy.removeTrigger(b)),
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 13.5,
                            color: CustomColors.darkGrey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: SkinSyncFormUi.textStyle(
        size: 11.5,
        weight: FontWeight.w600,
        color: CustomColors.darkGrey,
      ),
    );
  }
}

/// Shared modal dialog for registering a new custom runtime trigger key for any
/// SkinSync application (`Patient App`, `Clinic Portal`, `Provider App`, or
/// `Admin Portal`).
class _CreateCustomTriggerDialog extends StatefulWidget {
  const _CreateCustomTriggerDialog({
    required this.initialApp,
    required this.availableApps,
    required this.existingKeys,
  });

  final FormTargetApp initialApp;
  final List<FormTargetApp> availableApps;
  final Set<String> existingKeys;

  @override
  State<_CreateCustomTriggerDialog> createState() =>
      _CreateCustomTriggerDialogState();
}

class _CreateCustomTriggerDialogState
    extends State<_CreateCustomTriggerDialog> {
  final _formKey = GlobalKey<FormState>();
  late FormTargetApp _selectedApp;
  late final TextEditingController _labelController;
  late final TextEditingController _keyController;
  late final TextEditingController _descriptionController;

  bool _keyManuallyEdited = false;
  late FormSigningScope _defaultScope;
  FormSigningFrequency _defaultFrequency = FormSigningFrequency.oncePerVersion;
  bool _isBlocking = true;

  @override
  void initState() {
    super.initState();
    _selectedApp = widget.initialApp;
    _defaultScope = _recommendedScopeForApp(_selectedApp);
    _labelController = TextEditingController();
    _keyController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _labelController.dispose();
    _keyController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  FormSigningScope _recommendedScopeForApp(FormTargetApp app) {
    switch (app) {
      case FormTargetApp.patientApp:
        return FormSigningScope.patientGlobal;
      case FormTargetApp.clinicPortal:
      case FormTargetApp.adminPortal:
        return FormSigningScope.perClinic;
      case FormTargetApp.providerApp:
        return FormSigningScope.perProvider;
    }
  }

  void _onLabelChanged(String val) {
    if (_keyManuallyEdited) return;
    _keyController.text = FormTriggerDefinition.slugifyKey(_selectedApp, val);
  }

  void _onAppChanged(FormTargetApp? next) {
    if (next == null || next == _selectedApp) return;
    setState(() {
      _selectedApp = next;
      _defaultScope = _recommendedScopeForApp(next);
      if (!_keyManuallyEdited && _labelController.text.trim().isNotEmpty) {
        _keyController.text = FormTriggerDefinition.slugifyKey(
          next,
          _labelController.text,
        );
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      FormTriggerDefinition(
        triggerKey: _keyController.text.trim().toLowerCase(),
        label: _labelController.text.trim(),
        description: _descriptionController.text.trim(),
        targetApp: _selectedApp,
        isSystem: false,
        defaultScope: _defaultScope,
        defaultFrequency: _defaultFrequency,
        isBlocking: _isBlocking,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: CustomColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: CustomColors.lightPurple,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        size: 18,
                        color: CustomColors.purple,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Create Custom Trigger Point',
                            style: SkinSyncFormUi.textStyle(
                              size: 16,
                              weight: FontWeight.w700,
                              color: CustomColors.navy,
                            ),
                          ),
                          Text(
                            'Register a new runtime trigger key for any SkinSync app.',
                            style: SkinSyncFormUi.textStyle(
                              size: 11.5,
                              color: CustomColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Target App *',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<FormTargetApp>(
                  key: ValueKey<String>('new_trigger_app_${_selectedApp.value}'),
                  initialValue: _selectedApp,
                  isExpanded: true,
                  decoration: SkinSyncFormUi.inputDecoration(),
                  items: widget.availableApps
                      .map(
                        (app) => DropdownMenuItem<FormTargetApp>(
                          value: app,
                          child: Text(
                            app.label,
                            style: SkinSyncFormUi.textStyle(size: 12.5),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _onAppChanged,
                ),
                const SizedBox(height: 12),
                Text(
                  'Trigger Name *',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _labelController,
                  style: SkinSyncFormUi.textStyle(size: 12.5),
                  decoration: SkinSyncFormUi.inputDecoration(
                    hintText: 'e.g., Before Membership Checkout',
                  ),
                  onChanged: _onLabelChanged,
                  validator: (v) {
                    if (v == null || v.trim().length < 3) {
                      return 'Enter at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Trigger Key (API Identifier) *',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _keyController,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: CustomColors.purple,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
                  ],
                  decoration: SkinSyncFormUi.inputDecoration(
                    hintText: '${_selectedApp.keyPrefix}before_checkout',
                  ),
                  onChanged: (_) => _keyManuallyEdited = true,
                  validator: (v) {
                    final key = (v ?? '').trim().toLowerCase();
                    if (!FormTriggerDefinition.isValidTriggerKey(key)) {
                      return 'Use lowercase letters, numbers & underscores (min 3 chars, start with letter)';
                    }
                    if (widget.existingKeys.contains(key)) {
                      return 'This trigger key already exists';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Description (Optional)',
                  style: SkinSyncFormUi.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  style: SkinSyncFormUi.textStyle(size: 12.5),
                  decoration: SkinSyncFormUi.inputDecoration(
                    hintText:
                        'Explain when this trigger fires inside ${_selectedApp.label}...',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Default Scope',
                            style: SkinSyncFormUi.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          DropdownButtonFormField<FormSigningScope>(
                            key: ValueKey<String>(
                              'new_trig_scope_${_defaultScope.value}',
                            ),
                            initialValue: _defaultScope,
                            isExpanded: true,
                            itemHeight: null,
                            decoration: SkinSyncFormUi.inputDecoration(),
                            selectedItemBuilder: (context) => FormSigningScope
                                .values
                                .map(
                                  (s) => Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      s.shortLabel,
                                      style: SkinSyncFormUi.textStyle(size: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                            items: FormSigningScope.values
                                .map(
                                  (s) => DropdownMenuItem<FormSigningScope>(
                                    value: s,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            s.label,
                                            style: SkinSyncFormUi.textStyle(
                                              size: 12,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            s.description,
                                            style: SkinSyncFormUi.textStyle(
                                              size: 10.5,
                                              color: CustomColors.grey,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _defaultScope = v);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Default Frequency',
                            style: SkinSyncFormUi.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          DropdownButtonFormField<FormSigningFrequency>(
                            key: ValueKey<String>(
                              'new_trig_freq_${_defaultFrequency.value}',
                            ),
                            initialValue: _defaultFrequency,
                            isExpanded: true,
                            decoration: SkinSyncFormUi.inputDecoration(),
                            items: FormSigningFrequency.values
                                .map(
                                  (f) => DropdownMenuItem<FormSigningFrequency>(
                                    value: f,
                                    child: Text(
                                      f.shortLabel,
                                      style: SkinSyncFormUi.textStyle(size: 12),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _defaultFrequency = v);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeTrackColor: CustomColors.purple,
                  title: Text(
                    'Block workflow by default',
                    style: SkinSyncFormUi.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                  value: _isBlocking,
                  onChanged: (v) => setState(() => _isBlocking = v),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CustomColors.purple,
                        foregroundColor: CustomColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Create Trigger'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact App, Trigger Point, Key & Re-Sign badge strip for Admin / Clinic
/// form listing tables, inspector summary cards, and detail screens.
///
/// Automatically adapts between Manual Only, Single-Trigger, and Multi-App /
/// Multi-Trigger configurations.
class SkinSyncFormDeliveryBadges extends StatelessWidget {
  const SkinSyncFormDeliveryBadges({
    required this.policy,
    this.customTriggers = const <FormTriggerDefinition>[],
    this.showTargetApp = true,
    this.showTriggerKey = false,
    this.showFrequency = true,
    this.maxVisibleTriggers = 2,
    super.key,
  });

  final FormDeliveryPolicy policy;
  final List<FormTriggerDefinition> customTriggers;
  final bool showTargetApp;
  final bool showTriggerKey;
  final bool showFrequency;

  /// Caps inline trigger badges in dense table cells (remaining shown as `+N more`).
  /// Set to `null` to display all bindings.
  final int? maxVisibleTriggers;

  IconData _appIcon(FormTargetApp app) {
    switch (app) {
      case FormTargetApp.patientApp:
        return Icons.person_outline_rounded;
      case FormTargetApp.clinicPortal:
        return Icons.local_hospital_outlined;
      case FormTargetApp.providerApp:
        return Icons.medical_services_outlined;
      case FormTargetApp.adminPortal:
        return Icons.admin_panel_settings_outlined;
    }
  }

  Widget _copyableKeyChip(BuildContext context, String triggerKey) {
    return InkWell(
      onTap: () {
        Clipboard.setData(ClipboardData(text: triggerKey));
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text('Copied trigger key: $triggerKey'),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: CustomColors.offWhite,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: CustomColors.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              triggerKey,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: CustomColors.purple,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.copy_rounded,
              size: 10.5,
              color: CustomColors.purple,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = policy.effectiveTriggers;
    final freqText = policy.frequency == FormSigningFrequency.everyNDays
        ? 'Every ${policy.validForDays ?? 365}d'
        : policy.frequency.shortLabel;

    final visible = maxVisibleTriggers != null &&
            active.length > maxVisibleTriggers!
        ? active.take(maxVisibleTriggers!).toList(growable: false)
        : active;
    final overflowCount = active.length - visible.length;

    return Tooltip(
      message: policy.plainEnglishSummaryWith(customTriggers),
      child: Wrap(
        spacing: 5,
        runSpacing: 4,
        children: <Widget>[
          if (active.isEmpty)
            SkinSyncFormUi.badge(
              label: FormTriggerPoint.manualOnly.shortLabel,
              icon: Icons.link_rounded,
              background: CustomColors.offWhite,
              foreground: CustomColors.darkGrey,
              borderColor: CustomColors.divider,
            )
          else if (active.length == 1) ...<Widget>[
            if (showTargetApp)
              SkinSyncFormUi.badge(
                label: active.first.targetApp.label,
                icon: _appIcon(active.first.targetApp),
                background: CustomColors.navy.withValues(alpha: 0.08),
                foreground: CustomColors.navy,
                borderColor: CustomColors.navy.withValues(alpha: 0.18),
              ),
            SkinSyncFormUi.badge(
              label: active.first.displayShortLabel(customTriggers),
              icon: Icons.bolt_rounded,
              background: CustomColors.lightPurple,
              foreground: CustomColors.purple,
              borderColor: CustomColors.purple.withValues(alpha: 0.25),
            ),
            if (showTriggerKey)
              _copyableKeyChip(context, active.first.normalizedKey),
          ] else ...<Widget>[
            for (final b in visible) ...<Widget>[
              SkinSyncFormUi.badge(
                label: showTargetApp
                    ? '${b.targetApp.label}: ${b.displayShortLabel(customTriggers)}'
                    : b.displayShortLabel(customTriggers),
                icon: _appIcon(b.targetApp),
                background: CustomColors.lightPurple,
                foreground: CustomColors.purple,
                borderColor: CustomColors.purple.withValues(alpha: 0.25),
              ),
              if (showTriggerKey) _copyableKeyChip(context, b.normalizedKey),
            ],
            if (overflowCount > 0)
              SkinSyncFormUi.badge(
                label: '+$overflowCount more',
                background: CustomColors.navy.withValues(alpha: 0.08),
                foreground: CustomColors.navy,
                borderColor: CustomColors.navy.withValues(alpha: 0.18),
              ),
          ],
          if (showFrequency)
            SkinSyncFormUi.badge(
              label: freqText,
              background: CustomColors.offWhite,
              foreground: CustomColors.darkGrey,
              borderColor: CustomColors.divider,
            ),
        ],
      ),
    );
  }
}
