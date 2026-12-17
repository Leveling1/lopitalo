import 'package:lopitalo/core/clinical/service_field.dart';
import 'clinical_followup.dart';

List<ServiceField> serviceFollowupFields(Map<String, ServiceField> overrides) =>
    [
      for (final section in ClinicalSection.rubrics)
        overrides[section.code] ??
            ServiceField(code: section.code, label: section.label),
      for (final field in overrides.values)
        if (field.code.startsWith(ServiceField.customFollowupPrefix)) field,
    ];
