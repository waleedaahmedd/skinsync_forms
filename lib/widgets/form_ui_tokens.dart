import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

/// Shared UI tokens & helpers keeping `skinsync_forms` 100% aligned with
/// SkinSync's Admin Portal, Clinic Portal, and Mobile App design language
/// without depending on app-local theme files or `ScreenUtil` init order.
class SkinSyncFormUi {
  const SkinSyncFormUi._();

  static const Color surfaceBg = CustomColors.offWhite;
  static const Color cardBg = CustomColors.white;
  static const Color borderColor = CustomColors.divider;

  static TextStyle textStyle({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color color = CustomColors.navy,
    double? height,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFamily: CustomFonts.interFontFamily,
      package: CustomFonts.packageName,
    );
  }

  static InputDecoration inputDecoration({
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    bool filled = true,
  }) {
    return InputDecoration(
      isDense: true,
      hintText: hintText,
      hintStyle: textStyle(size: 12, color: CustomColors.lightGrey),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: filled,
      fillColor: CustomColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: CustomColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: CustomColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: CustomColors.purple, width: 1.4),
      ),
    );
  }

  static Widget badge({
    required String label,
    Color background = CustomColors.lightPurple,
    Color foreground = CustomColors.purple,
    Color? borderColor,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle(
                size: 11,
                weight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
