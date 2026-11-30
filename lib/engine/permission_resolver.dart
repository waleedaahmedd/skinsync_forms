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

  static bool canEditField(
    FormDynamicFieldModel field,
    FormAudienceRole role,
    bool isReadOnlyMode,
  ) {
    if (isReadOnlyMode) return false;
    if (field.isReadOnly) return false;
    if (field.bindingMode == FormBindingMode.readOnly) return false;
    return field.rolePermissions.isEditableFor(role);
  }

  static bool isFieldRequired(
    FormDynamicFieldModel field,
    FormAudienceRole role,
  ) {
    return field.isRequired || field.rolePermissions.isRequiredFor(role);
  }
}
