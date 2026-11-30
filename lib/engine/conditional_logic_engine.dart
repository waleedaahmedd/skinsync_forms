import '../models/form_context.dart';
import '../models/form_schema.dart';

class FormsConditionalEngine {
  const FormsConditionalEngine._();

  static bool evaluateVisibility(
    ConditionalVisibilityRule? rule,
    Map<String, dynamic> currentValues, {
    FormContextHolder? formContext,
  }) {
    if (rule == null) return true;
    return rule.evaluate(
      currentValues,
      formContext?.toFlatStringMap(),
    );
  }

  static bool evaluatesToRequired(
    ConditionalVisibilityRule? rule,
    Map<String, dynamic> currentValues, {
    FormContextHolder? formContext,
  }) {
    if (rule == null) return false;
    return rule.evaluatesToRequired(
      currentValues,
      formContext?.toFlatStringMap(),
    );
  }
}
