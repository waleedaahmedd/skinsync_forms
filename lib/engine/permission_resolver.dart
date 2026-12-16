import '../models/form_context.dart';
import '../models/form_schema.dart';

class FormsPermissionResolver {
  const FormsPermissionResolver._();

  static bool isSectionVisible(
    FormSectionModel section,
    FormAudienceRole role,
  ) {
    return section.rolePermissions.isVisibleFor(role);
  }

  static bool isFieldVisible(
    FormDynamicFieldModel field,
    FormAudienceRole role,
  ) {
    return field.rolePermissions.isVisibleFor(role);
  }

  /// Determines whether [role] can currently edit [field].
  ///
  /// Multi-party signing rules enforced:
  /// 1. Signature fields are strictly locked to their designated [FormSignerRole]
  ///    and become permanently read-only once that signer role has signed.
  ///    Auto-signed platform representative fields (`skinsync_admin`) and their
  ///    fixed representative name/title bindings are always locked read-only.
  /// 2. When [lockSignerFieldsAfterSign] is `true` and an earlier human signer
  ///    (e.g. Patient) has already signed, fields that were editable by that
  ///    prior signer become read-only for subsequent co-signers so attested
  ///    answers cannot be altered post-signature.
  static bool canEditField(
    FormDynamicFieldModel field,
    FormAudienceRole role,
    bool isReadOnlyMode, {
    Set<FormSignerRole> completedSigners = const <FormSignerRole>{},
    bool lockSignerFieldsAfterSign = true,
  }) {
    if (isReadOnlyMode) return false;
    if (field.isReadOnly) return false;
    if (field.bindingMode == FormBindingMode.readOnly) return false;

    if (field.type == FormDynamicFieldType.signature) {
      if (field.signerRole.isAutoSignedByDefault) {
        return false;
      }
      if (completedSigners.contains(field.signerRole)) {
        return false;
      }
      return field.signerRole.matchesAudienceRole(role);
    }

    if (SkinSyncDefaultAdminSigner.isFixedDetailKey(field.effectiveFieldKey) ||
        SkinSyncDefaultAdminSigner.isFixedDetailKey(field.profileMapping)) {
      return false;
    }

    if (!field.rolePermissions.isEditableFor(role)) {
      return false;
    }

    if (lockSignerFieldsAfterSign && completedSigners.isNotEmpty) {
      for (final signedRole in completedSigners) {
        if (signedRole.isAutoSignedByDefault) {
          // Fixed auto-signed platform representative never freezes fields
          // owned by human signers (Clinic, Patient, Provider).
          continue;
        }
        if (signedRole.matchesAudienceRole(role)) {
          // If this audience already signed, their own answers are frozen.
          return false;
        }
        final priorAudience = signedRole.primaryAudienceRole;
        if (priorAudience != role &&
            field.rolePermissions.isEditableFor(priorAudience)) {
          // Prior signer (e.g. Patient) already attested to this field -> lock it.
          return false;
        }
      }
    }

    return true;
  }

  /// Returns `true` when [field] should be validated during submission by [role].
  ///
  /// Only fields currently editable by [role] are validated so that e.g. a
  /// Patient submitting a 2- or 3-signer consent is never blocked by a missing
  /// Provider or Clinic Staff co-signature.
  static bool shouldValidateFieldForRole(
    FormDynamicFieldModel field,
    FormAudienceRole role, {
    bool isReadOnlyMode = false,
    Set<FormSignerRole> completedSigners = const <FormSignerRole>{},
    bool lockSignerFieldsAfterSign = true,
  }) {
    if (field.type.isDisplayOnlyLayout) return false;
    return canEditField(
      field,
      role,
      isReadOnlyMode,
      completedSigners: completedSigners,
      lockSignerFieldsAfterSign: lockSignerFieldsAfterSign,
    );
  }

  static bool isFieldRequired(
    FormDynamicFieldModel field,
    FormAudienceRole role,
  ) {
    if (field.type == FormDynamicFieldType.signature) {
      if (field.signerRole.isAutoSignedByDefault) {
        return false;
      }
      return field.isRequired && field.signerRole.matchesAudienceRole(role);
    }
    return field.isRequired || field.rolePermissions.isRequiredFor(role);
  }
}
