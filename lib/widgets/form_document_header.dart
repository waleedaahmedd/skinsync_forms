import 'dart:typed_data';

import 'package:skinsync_ui_kit/skinsync_ui_kit.dart';

import '../bindings/binding_resolver.dart';
import '../models/form_context.dart';
import '../models/form_schema.dart';
import 'form_ui_tokens.dart';

/// Resolved branding data for the fixed SkinSync form document header.
///
/// Resolution priority across all SkinSync apps (`skinsync_admin`, `skinsync_ai`,
/// `skinsync_clinic`, `skinsync_ai_crm`, `skinsync_clinic_portal`):
/// 1. When clinic identity details (`clinic.name`, `clinic.logo`, `clinic.address`,
///    `clinic.phone`, `clinic.email`) are present in [FormContextHolder], renders
///    the clinic's branding.
/// 2. When clinic details are unavailable (e.g. SkinSync platform forms or
///    unlinked contexts), automatically falls back to `SkinSync Ai` and the
///    bundled `splashLogo` asset from `skinsync_ui_kit`.
class FormDocumentHeaderData {
  const FormDocumentHeaderData({
    required this.organizationName,
    required this.isClinicBranded,
    this.logoUrl,
    this.logoBytes,
    this.address,
    this.phone,
    this.email,
  });

  static const String defaultBrandName = 'SkinSync Ai';
  static const String defaultLogoAsset = 'assets/png/splash_logo.png';
  static const String defaultLogoPackage = CustomFonts.packageName;

  /// Asset path usable with `rootBundle.load(...)` for PDF generation.
  static const String defaultLogoBundlePath =
      'packages/${CustomFonts.packageName}/$defaultLogoAsset';

  final String organizationName;
  final bool isClinicBranded;
  final String? logoUrl;
  final Uint8List? logoBytes;
  final String? address;
  final String? phone;
  final String? email;

  factory FormDocumentHeaderData.resolve(FormContextHolder? formContext) {
    if (formContext == null) {
      return const FormDocumentHeaderData(
        organizationName: defaultBrandName,
        isClinicBranded: false,
      );
    }

    String readString(String key) {
      final raw = formContext.resolveValue(key);
      if (raw == null) return '';
      final text = raw.toString().trim();
      if (text.isEmpty || text.toLowerCase() == 'null') return '';
      return text;
    }

    final clinicName = readString('clinic.name');
    final clinicLogoUrl = readString('clinic.logo').isNotEmpty
        ? readString('clinic.logo')
        : readString('clinic.logo_url');
    final clinicAddress = readString('clinic.address');
    final clinicPhone = readString('clinic.phone');
    final clinicEmail = readString('clinic.email');

    final rawBytes =
        formContext.clinicData['logo_bytes'] ??
        formContext.clinicData['logoBytes'];
    final Uint8List? clinicLogoBytes = rawBytes is Uint8List && rawBytes.isNotEmpty
        ? rawBytes
        : null;

    final hasClinicDetails =
        clinicName.isNotEmpty ||
        clinicLogoUrl.isNotEmpty ||
        clinicLogoBytes != null ||
        clinicAddress.isNotEmpty ||
        clinicPhone.isNotEmpty ||
        clinicEmail.isNotEmpty;

    if (!hasClinicDetails) {
      return const FormDocumentHeaderData(
        organizationName: defaultBrandName,
        isClinicBranded: false,
      );
    }

    return FormDocumentHeaderData(
      organizationName: clinicName.isNotEmpty ? clinicName : defaultBrandName,
      isClinicBranded: true,
      logoUrl: clinicLogoUrl.isNotEmpty ? clinicLogoUrl : null,
      logoBytes: clinicLogoBytes,
      address: clinicAddress.isNotEmpty ? clinicAddress : null,
      phone: clinicPhone.isNotEmpty ? clinicPhone : null,
      email: clinicEmail.isNotEmpty ? clinicEmail : null,
    );
  }
}

/// Standardized, non-removable letterhead displayed at the top of every
/// SkinSync dynamic form across Builder Canvas, App Preview, Mobile/Web
/// Renderer, and Signed Document View.
///
/// Automatically binds clinic logo, name, address, phone, and email from
/// [formContext], falling back seamlessly to `splashLogo` + `SkinSync Ai`.
class SkinSyncFormDocumentHeader extends StatelessWidget {
  const SkinSyncFormDocumentHeader({
    required this.formDefinition,
    this.formContext,
    this.showBuilderLockBadge = false,
    this.builderBannerTrailing,
    super.key,
  });

  final FormDefinitionModel formDefinition;
  final FormContextHolder? formContext;

  /// When `true` (used inside `SkinSyncFormBuilder`), displays a subtle top
  /// banner indicating this header is locked and auto-populated at runtime.
  final bool showBuilderLockBadge;
  final Widget? builderBannerTrailing;

  Widget _buildFallbackLogo(double size) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Image.asset(
        FormDocumentHeaderData.defaultLogoAsset,
        package: FormDocumentHeaderData.defaultLogoPackage,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.auto_awesome_rounded,
          size: size * 0.52,
          color: CustomColors.purple,
        ),
      ),
    );
  }

  Widget _buildLogo(FormDocumentHeaderData header, {double size = 54}) {
    Widget content;
    if (header.logoBytes != null) {
      content = Image.memory(
        header.logoBytes!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildFallbackLogo(size),
      );
    } else if (header.logoUrl != null &&
        (header.logoUrl!.startsWith('http://') ||
            header.logoUrl!.startsWith('https://'))) {
      content = Image.network(
        header.logoUrl!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildFallbackLogo(size),
      );
    } else {
      content = _buildFallbackLogo(size);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CustomColors.offWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CustomColors.divider),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: content,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveContext = formContext ?? const FormContextHolder();
    final header = FormDocumentHeaderData.resolve(formContext);
    final resolvedTitle = FormsBindingResolver.parseTemplateString(
      formDefinition.name,
      effectiveContext,
    ).trim();
    final versionText = formDefinition.version.trim().isNotEmpty
        ? formDefinition.version.trim()
        : 'v1.0';
    final skuText = formDefinition.globalSku?.trim();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: CustomColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: showBuilderLockBadge
              ? CustomColors.purple.withValues(alpha: 0.35)
              : CustomColors.divider,
        ),
        boxShadow: CustomColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (showBuilderLockBadge)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: CustomColors.lightPurple.withValues(alpha: 0.55),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                border: const Border(
                  bottom: BorderSide(color: CustomColors.divider),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: CustomColors.purple,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Fixed Document Header • Auto-linked to Clinic (falls back to SkinSync Ai)',
                          style: SkinSyncFormUi.textStyle(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: CustomColors.purple,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (builderBannerTrailing != null) ...<Widget>[
                    const SizedBox(height: 6),
                    builderBannerTrailing!,
                  ],
                ],
              ),
            ),

          // Clinic / SkinSync Ai Branded Letterhead
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildLogo(header),
                const SizedBox(width: 14),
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
                            header.organizationName,
                            style: SkinSyncFormUi.textStyle(
                              size: 16,
                              weight: FontWeight.w700,
                              color: CustomColors.navy,
                            ),
                          ),
                          SkinSyncFormUi.badge(
                            label: versionText,
                            background: CustomColors.offWhite,
                            foreground: CustomColors.navy,
                            borderColor: CustomColors.divider,
                          ),
                          if (skuText != null && skuText.isNotEmpty)
                            SkinSyncFormUi.badge(label: skuText),
                        ],
                      ),
                      if (header.address != null) ...<Widget>[
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Padding(
                              padding: EdgeInsets.only(top: 1.5),
                              child: Icon(
                                Icons.location_on_outlined,
                                size: 13.5,
                                color: CustomColors.grey,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                header.address!,
                                style: SkinSyncFormUi.textStyle(
                                  size: 12,
                                  color: CustomColors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (header.phone != null || header.email != null) ...<Widget>[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: <Widget>[
                            if (header.phone != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.phone_outlined,
                                    size: 13,
                                    color: CustomColors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      header.phone!,
                                      style: SkinSyncFormUi.textStyle(
                                        size: 12,
                                        color: CustomColors.grey,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            if (header.email != null)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.email_outlined,
                                    size: 13,
                                    color: CustomColors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      header.email!,
                                      style: SkinSyncFormUi.textStyle(
                                        size: 12,
                                        color: CustomColors.grey,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ] else if (!header.isClinicBranded) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          'Official Clinical & Consent Document',
                          style: SkinSyncFormUi.textStyle(
                            size: 12,
                            color: CustomColors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Document Title Strip
          if (resolvedTitle.isNotEmpty) ...<Widget>[
            const Divider(height: 1, color: CustomColors.divider),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: CustomColors.offWhite.withValues(alpha: 0.65),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(15),
                ),
              ),
              child: Text(
                resolvedTitle,
                style: SkinSyncFormUi.textStyle(
                  size: 18,
                  weight: FontWeight.w600,
                  color: CustomColors.navy,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
