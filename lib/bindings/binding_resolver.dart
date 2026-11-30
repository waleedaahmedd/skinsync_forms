import '../models/form_context.dart';

class FormsBindingResolver {
  const FormsBindingResolver._();

  /// Parses text containing `{{key}}` or `{key}` tokens and replaces them with resolved context values
  static String parseTemplateString(String text, FormContextHolder context) {
    if (!text.contains('{')) return text;

    final doubleBraceRegex = RegExp(r'\{\{([^}]+)\}\}');
    var result = text.replaceAllMapped(doubleBraceRegex, (match) {
      final token = match.group(1)?.trim();
      if (token == null || token.isEmpty) return match.group(0)!;
      final resolved = context.resolveValue(token);
      if (resolved != null) return resolved.toString();
      return match.group(0)!;
    });

    final singleBraceRegex = RegExp(r'\{([a-zA-Z0-9_.]+)\}');
    result = result.replaceAllMapped(singleBraceRegex, (match) {
      final token = match.group(1)?.trim();
      if (token == null || token.isEmpty) return match.group(0)!;
      final resolved = context.resolveValue(token);
      if (resolved != null) return resolved.toString();
      return match.group(0)!;
    });

    return result;
  }

  /// Resolves initial field value based on field binding profile mapping and context
  static dynamic resolveFieldValue(
    String? profileMapping,
    dynamic defaultValue,
    FormContextHolder context,
  ) {
    if (profileMapping != null && profileMapping.isNotEmpty) {
      final val = context.resolveValue(profileMapping);
      if (val != null) return val;
    }
    return defaultValue;
  }
}
