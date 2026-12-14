import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';
import '../models/form_schema.dart';
import 'form_ui_tokens.dart';

/// Canonical grouped ordering of workflow placement contexts shown in Form
/// Builder and form listing badges.
const List<FormContextType> kProfilePlacementContexts = <FormContextType>[
  FormContextType.patient,
  FormContextType.patientOnboarding,
  FormContextType.clinic,
  FormContextType.provider,
];

const List<FormContextType> kClinicalPlacementContexts = <FormContextType>[
  FormContextType.appointment,
  FormContextType.treatmentRequest,
  FormContextType.treatmentPlan,
  FormContextType.treatmentSession,
  FormContextType.followUp,
];

const List<FormContextType> kAllPlacementContexts = <FormContextType>[
  ...kProfilePlacementContexts,
  ...kClinicalPlacementContexts,
];

IconData iconForFormContext(FormContextType context) {
  switch (context) {
    case FormContextType.patient:
      return Icons.person_outline_rounded;
    case FormContextType.patientOnboarding:
      return Icons.how_to_reg_outlined;
    case FormContextType.clinic:
      return Icons.business_outlined;
    case FormContextType.provider:
      return Icons.medical_services_outlined;
    case FormContextType.appointment:
      return Icons.calendar_today_outlined;
    case FormContextType.treatmentRequest:
      return Icons.assignment_outlined;
    case FormContextType.treatmentPlan:
      return Icons.playlist_add_check_rounded;
    case FormContextType.treatmentSession:
      return Icons.spa_outlined;
    case FormContextType.followUp:
      return Icons.event_repeat_rounded;
  }
}

/// Interactive multi-select workflow placement picker for Form Builder.
///
/// Controls `FormDefinitionModel.supportedContexts` so Admins and Clinics can
/// explicitly specify whether a form opens at Profile level, Appointment level,
/// Treatment / Session level, or Clinic / Provider level.
class SkinSyncFormPlacementSelector extends StatelessWidget {
  const SkinSyncFormPlacementSelector({
    required this.selectedContexts,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final List<FormContextType> selectedContexts;
  final ValueChanged<List<FormContextType>> onChanged;

  /// When `true`, renders a single dense wrap layout suited for the top canvas
  /// card; when `false`, renders grouped Profile vs Appointment & Clinical
  /// sub-sections suited for the right-hand Form Settings inspector.
  final bool compact;

  void _toggle(FormContextType context) {
    final nextSet = selectedContexts.toSet();
    if (nextSet.contains(context)) {
      // Keep at least one workflow placement selected so forms are always
      // routable across SkinSync apps.
      if (nextSet.length <= 1) return;
      nextSet.remove(context);
    } else {
      nextSet.add(context);
    }
    final ordered = kAllPlacementContexts
        .where(nextSet.contains)
        .toList(growable: false);
    onChanged(ordered);
  }

  @override
  Widget build(BuildContext context) {
    final activeSet = selectedContexts.toSet();

    if (compact) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: kAllPlacementContexts
            .map(
              (ctx) => _PlacementChip(
                contextType: ctx,
                selected: activeSet.contains(ctx),
                isOnlySelected: activeSet.length <= 1 && activeSet.contains(ctx),
                compact: true,
                onTap: () => _toggle(ctx),
              ),
            )
            .toList(growable: false),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _groupLabel('Profile & Account Level'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kProfilePlacementContexts
              .map(
                (ctx) => _PlacementChip(
                  contextType: ctx,
                  selected: activeSet.contains(ctx),
                  isOnlySelected:
                      activeSet.length <= 1 && activeSet.contains(ctx),
                  compact: false,
                  onTap: () => _toggle(ctx),
                ),
              )
              .toList(growable: false),
        ),
        const SizedBox(height: 10),
        _groupLabel('Appointment & Clinical Level'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kClinicalPlacementContexts
              .map(
                (ctx) => _PlacementChip(
                  contextType: ctx,
                  selected: activeSet.contains(ctx),
                  isOnlySelected:
                      activeSet.length <= 1 && activeSet.contains(ctx),
                  compact: false,
                  onTap: () => _toggle(ctx),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }

  Widget _groupLabel(String label) {
    return Text(
      label,
      style: SkinSyncFormUi.textStyle(
        size: 11,
        weight: FontWeight.w600,
        color: CustomColors.grey,
      ),
    );
  }
}

class _PlacementChip extends StatelessWidget {
  const _PlacementChip({
    required this.contextType,
    required this.selected,
    required this.isOnlySelected,
    required this.compact,
    required this.onTap,
  });

  final FormContextType contextType;
  final bool selected;
  final bool isOnlySelected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isProfile = contextType.isProfileLevel;
    final activeBg = isProfile
        ? CustomColors.lightPurple
        : CustomColors.navy.withValues(alpha: 0.09);
    final activeFg = isProfile ? CustomColors.purple : CustomColors.navy;
    final activeBorder = isProfile
        ? CustomColors.purple.withValues(alpha: 0.45)
        : CustomColors.navy.withValues(alpha: 0.35);

    return Tooltip(
      message: isOnlySelected
          ? 'At least one workflow placement must stay selected'
          : (selected
                ? 'Remove ${contextType.placementLabel}'
                : 'Enable in ${contextType.placementLabel}'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey<String>('placement_chip_${contextType.value}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 9,
              vertical: compact ? 5 : 6,
            ),
            decoration: BoxDecoration(
              color: selected ? activeBg : CustomColors.offWhite,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? activeBorder : CustomColors.divider,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : iconForFormContext(contextType),
                  size: 13,
                  color: selected ? activeFg : CustomColors.grey,
                ),
                const SizedBox(width: 5),
                Text(
                  compact
                      ? contextType.shortLabel
                      : contextType.placementLabel,
                  style: SkinSyncFormUi.textStyle(
                    size: 11.5,
                    weight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? activeFg : CustomColors.darkGrey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact, read-only workflow placement badges for Form Listing tables and
/// cards in Admin Portal and Clinic Portal.
class SkinSyncFormPlacementBadges extends StatelessWidget {
  const SkinSyncFormPlacementBadges({
    required this.contexts,
    this.maxVisible = 2,
    super.key,
  });

  final List<FormContextType> contexts;
  final int maxVisible;

  @override
  Widget build(BuildContext context) {
    final unique = <FormContextType>[];
    for (final ctx in contexts) {
      if (!unique.contains(ctx)) {
        unique.add(ctx);
      }
    }

    if (unique.isEmpty) {
      return Text(
        '—',
        style: SkinSyncFormUi.textStyle(size: 12, color: CustomColors.grey),
      );
    }

    final tooltipMessage =
        'Opens in: ${unique.map((c) => c.placementLabel).join(' • ')}';
    final visible = unique.take(maxVisible).toList(growable: false);
    final overflowCount = unique.length - visible.length;

    return Tooltip(
      message: tooltipMessage,
      child: Wrap(
        spacing: 5,
        runSpacing: 4,
        children: <Widget>[
          ...visible.map((ctx) {
            final isProfile = ctx.isProfileLevel;
            return SkinSyncFormUi.badge(
              label: ctx.shortLabel,
              icon: iconForFormContext(ctx),
              background: isProfile
                  ? CustomColors.lightPurple
                  : CustomColors.navy.withValues(alpha: 0.08),
              foreground: isProfile ? CustomColors.purple : CustomColors.navy,
              borderColor: isProfile
                  ? CustomColors.purple.withValues(alpha: 0.2)
                  : CustomColors.navy.withValues(alpha: 0.18),
            );
          }),
          if (overflowCount > 0)
            SkinSyncFormUi.badge(
              label: '+$overflowCount',
              background: CustomColors.offWhite,
              foreground: CustomColors.darkGrey,
              borderColor: CustomColors.divider,
            ),
        ],
      ),
    );
  }
}
