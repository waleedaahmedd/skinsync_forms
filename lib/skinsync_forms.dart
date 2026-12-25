/// Professional Shared Forms Engine for SkinSync AI MedSpa Ecosystem
library skinsync_forms;

// Utils & Enums
export 'utils/enums.dart';

// Models & Schema
export 'models/form_delivery_policy.dart';
export 'models/form_schema.dart';
export 'models/form_context.dart';
export 'models/form_submission.dart';

// Curated Widget Catalog & Bindings
export 'catalog/form_widget_catalog.dart';
export 'bindings/binding_registry.dart';
export 'bindings/binding_resolver.dart';

// Engines, Validators & Resolvers
export 'engine/validation_engine.dart';
export 'engine/conditional_logic_engine.dart';
export 'engine/permission_resolver.dart';
export 'engine/form_contract_validator.dart';
export 'engine/profile_sharing_subset_filter.dart';

// Widgets: Builder, Renderer, Preview, Signed PDF Viewer & Dialogs
export 'widgets/form_ui_tokens.dart';
export 'widgets/form_document_header.dart';
export 'widgets/form_renderer.dart';
export 'widgets/form_builder.dart';
export 'widgets/form_builder_inspector.dart';
export 'widgets/form_delivery_policy_widgets.dart';
export 'widgets/form_placement_widgets.dart';
export 'widgets/form_preview_view.dart';
export 'widgets/signed_pdf_viewer.dart';
export 'widgets/signature_pad_field.dart';
export 'widgets/form_contract_dialogs.dart';
export 'widgets/widgets_registry.dart';

// Platform-Owned Templates
export 'templates/skinsync_new_patient_intake_template.dart';

// PDF Engine
export 'pdf/medspa_pdf_generator.dart';
