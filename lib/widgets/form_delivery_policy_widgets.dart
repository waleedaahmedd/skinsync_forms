import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_delivery_policy.dart';
import 'form_ui_tokens.dart';

/// Guided Trigger Point & Re-Sign Policy editor rendered inside
/// `SkinSyncFormInspector`.
///
/// Gives Admins and Clinics a clear, plain-English way to control:
/// 1. Which workflow event opens the form (`triggerPoint`)
/// 2. Whether a signed copy applies platform-wide, per clinic, or per visit (`scope`)
/// 3. When the user must re-sign (`frequency`, `validForDays`, `resignOnVersionBump`)
/// 4. Whether signing blocks the user from proceeding (`isBlocking`)
class SkinSyncFormDeliveryPolicyEditor extends StatelessWidget {
  const SkinSyncFormDeliveryPolicyEditor({
    required this.policy,
    required this.onChanged,
    this.allowPlatformTriggers = true,
    super.key,
  });

  final FormDeliveryPolicy policy;
  final ValueChanged<FormDeliveryPolicy> onChanged;

  /// When `false` (Clinic Portal), platform-only triggers like
  /// `clinicOnboardingCompliance` or `patientSignupOnboarding` are hidden
  /// unless already selected on the form.
  final bool allowPlatformTriggers;

  static const List<int> _presetDays = <int>[30, 90, 180, 365];

  List<FormTriggerPoint> get _availableTriggers {
    if (allowPlatformTriggers) {
      return FormTriggerPoint.values;
    }
    const clinicAllowed = <FormTriggerPoint>[
      FormTriggerPoint.manualOnly,
      FormTriggerPoint.patientPreBooking,
      FormTriggerPoint.appointmentPreVisit,
      FormTriggerPoint.appointmentInSession,
      FormTriggerPoint.appointmentPostTreatment,
      FormTriggerPoint.providerOnboarding,
    ];
    if (clinicAllowed.contains(policy.triggerPoint)) {
      return clinicAllowed;
    }
    return <FormTriggerPoint>[policy.triggerPoint, ...clinicAllowed];
  }

  @override
  Widget build(BuildContext context) {
    final triggers = _availableTriggers;
    final showResignToggle =
        policy.frequency != FormSigningFrequency.everyOccurrence;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _fieldLabel('Workflow Trigger Point'),
        const SizedBox(height: 5),
        DropdownButtonFormField<FormTriggerPoint>(
          key: const ValueKey<String>('delivery_trigger_dropdown'),
          initialValue: policy.triggerPoint,
          isExpanded: true,
          decoration: SkinSyncFormUi.inputDecoration(),
          items: triggers
              .map(
                (t) => DropdownMenuItem<FormTriggerPoint>(
                  value: t,
                  child: Text(
                    t.label,
                    style: SkinSyncFormUi.textStyle(size: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (next) {
            if (next == null || next == policy.triggerPoint) return;
            onChanged(FormDeliveryPolicy.recommendedForTrigger(next));
          },
        ),
        const SizedBox(height: 4),
        Text(
          policy.triggerPoint.description,
          style: SkinSyncFormUi.textStyle(size: 11, color: CustomColors.grey),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Signing Scope'),
        const SizedBox(height: 5),
        DropdownButtonFormField<FormSigningScope>(
          key: const ValueKey<String>('delivery_scope_dropdown'),
          initialValue: policy.scope,
          isExpanded: true,
          decoration: SkinSyncFormUi.inputDecoration(),
          items: FormSigningScope.values
              .map(
                (s) => DropdownMenuItem<FormSigningScope>(
                  value: s,
                  child: Text(
                    s.label,
                    style: SkinSyncFormUi.textStyle(size: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (next) {
            if (next == null) return;
            onChanged(policy.copyWith(scope: next));
          },
        ),
        const SizedBox(height: 12),
        _fieldLabel('Re-Sign Frequency'),
        const SizedBox(height: 5),
        DropdownButtonFormField<FormSigningFrequency>(
          key: const ValueKey<String>('delivery_frequency_dropdown'),
          initialValue: policy.frequency,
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
            onChanged(
              policy.copyWith(
                frequency: next,
                validForDays: next == FormSigningFrequency.everyNDays
                    ? (policy.validForDays ?? 365)
                    : null,
                clearValidForDays: next != FormSigningFrequency.everyNDays,
                resignOnVersionBump: next == FormSigningFrequency.onceForever
                    ? false
                    : (next == FormSigningFrequency.oncePerVersion
                          ? true
                          : policy.resignOnVersionBump),
              ),
            );
          },
        ),
        if (policy.frequency == FormSigningFrequency.everyNDays) ...<Widget>[
          const SizedBox(height: 10),
          _fieldLabel('Valid For (Days)'),
          const SizedBox(height: 5),
          TextFormField(
            key: ValueKey<String>(
              'delivery_valid_days_${policy.validForDays ?? 365}',
            ),
            initialValue: '${policy.validForDays ?? 365}',
            keyboardType: TextInputType.number,
            style: SkinSyncFormUi.textStyle(size: 12.5),
            decoration: SkinSyncFormUi.inputDecoration(hintText: '365'),
            onChanged: (raw) {
              final parsed = int.tryParse(raw.trim());
              if (parsed != null && parsed > 0) {
                onChanged(policy.copyWith(validForDays: parsed));
              }
            },
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _presetDays.map((days) {
              final selected = (policy.validForDays ?? 365) == days;
              final label = days == 365 ? '1 Year (365d)' : '${days}d';
              return InkWell(
                onTap: () => onChanged(policy.copyWith(validForDays: days)),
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
            value: policy.resignOnVersionBump,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) =>
                onChanged(policy.copyWith(resignOnVersionBump: val)),
          ),
        ],
        if (policy.triggerPoint.isAutomaticTrigger)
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
              'User cannot proceed past this trigger until required signature(s) are completed.',
              style: SkinSyncFormUi.textStyle(
                size: 11,
                color: CustomColors.grey,
              ),
            ),
            value: policy.isBlocking,
            activeTrackColor: CustomColors.purple,
            onChanged: (val) => onChanged(policy.copyWith(isBlocking: val)),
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
                      policy.plainEnglishSummary,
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

/// Compact Trigger & Re-Sign badge strip for Admin / Clinic form listing tables.
class SkinSyncFormDeliveryBadges extends StatelessWidget {
  const SkinSyncFormDeliveryBadges({
    required this.policy,
    super.key,
  });

  final FormDeliveryPolicy policy;

  @override
  Widget build(BuildContext context) {
    final isAuto = policy.triggerPoint.isAutomaticTrigger;
    final freqText = policy.frequency == FormSigningFrequency.everyNDays
        ? 'Every ${policy.validForDays ?? 365}d'
        : policy.frequency.shortLabel;

    return Tooltip(
      message: policy.plainEnglishSummary,
      child: Wrap(
        spacing: 5,
        runSpacing: 4,
        children: <Widget>[
          SkinSyncFormUi.badge(
            label: policy.triggerPoint.shortLabel,
            icon: isAuto ? Icons.bolt_rounded : Icons.link_rounded,
            background: isAuto
                ? CustomColors.lightPurple
                : CustomColors.offWhite,
            foreground: isAuto ? CustomColors.purple : CustomColors.darkGrey,
            borderColor: isAuto
                ? CustomColors.purple.withValues(alpha: 0.25)
                : CustomColors.divider,
          ),
          SkinSyncFormUi.badge(
            label: freqText,
            icon: Icons.repeat_rounded,
            background: CustomColors.navy.withValues(alpha: 0.07),
            foreground: CustomColors.navy,
            borderColor: CustomColors.navy.withValues(alpha: 0.16),
          ),
        ],
      ),
    );
  }
}
