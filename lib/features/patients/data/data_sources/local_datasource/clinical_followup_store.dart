import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:lopitalo/core/clinical/clinical_format.dart';
import 'package:lopitalo/core/clinical/service_field.dart';
import 'package:lopitalo/core/database/app_database.dart';
import 'package:lopitalo/core/database/services/clinical_reader.dart';
import '../../../domain/entities/clinical_followup.dart';

/// Enveloppe versionnée : les corrections restent des ajouts synchronisables.
class ClinicalFollowupStore {
  ClinicalFollowupStore(this.db, this.reader);
  final AppDatabase db;
  final ClinicalReader reader;

  static String encode(
    String sheet,
    String text, {
    String? target,
    ClinicalSection? customSection,
  }) => jsonEncode({
    'clinical_followup': 1,
    'sheet': sheet,
    'text': text,
    'target': ?target,
    if (customSection != null) ...{
      'section': customSection.code,
      'label': customSection.label,
    },
  });

  static Map<String, dynamic>? _decode(String content) {
    try {
      final value = jsonDecode(content);
      if (value is Map<String, dynamic> &&
          value['clinical_followup'] == 1 &&
          value['sheet'] is String &&
          value['text'] is String) {
        return value;
      }
    } on FormatException {
      // Les anciennes notes sont du texte brut.
    }
    return null;
  }

  Future<List<ClinicalEntry>> read(
    String admissionId,
    List<ServiceField> fields,
  ) async {
    final labels = {for (final field in fields) field.code: field.label};
    final order = {
      for (final (index, code) in [
        ...labels.keys,
        ClinicalSection.priority.code,
      ].indexed)
        code: index,
    };
    final notes =
        await (db.select(db.clinicalNotes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() &
                    n.admissionId.equals(admissionId) &
                    n.kind.isIn(ClinicalSection.values.map((s) => s.code)),
              )
              ..orderBy([
                (n) => OrderingTerm.asc(n.writtenAt),
                (n) => OrderingTerm.asc(n.id),
              ]))
            .get();
    final originals = <String, ClinicalNoteRow>{};
    final corrections = <String, ClinicalNoteRow>{};
    for (final note in notes) {
      final target = _decode(note.content)?['target'];
      if (target is String) {
        final previous = corrections[target];
        if (previous == null ||
            note.updatedAt.compareTo(previous.updatedAt) > 0 ||
            (note.updatedAt == previous.updatedAt &&
                note.id.compareTo(previous.id) > 0)) {
          corrections[target] = note;
        }
      } else {
        originals[note.id] = note;
      }
    }
    final groups = <String, List<ClinicalNoteRow>>{};
    for (final note in originals.values) {
      final sheet =
          _decode(note.content)?['sheet'] as String? ??
          'legacy:${note.writtenAt.toIso8601String()}:${note.createdBy}';
      groups.putIfAbsent(sheet, () => []).add(note);
    }
    final latest = <String, String>{};
    final sheets = <List<ClinicalEntry>>[];
    final authors = <String?, String>{};
    for (final group in groups.entries) {
      final entries = <ClinicalEntry>[];
      for (final original in group.value) {
        final correction = corrections[original.id];
        final note =
            correction != null &&
                correction.kind == original.kind &&
                _sectionCode(correction) == _sectionCode(original) &&
                _decode(correction.content)?['sheet'] == group.key
            ? correction
            : original;
        final content =
            _decode(note.content)?['text'] as String? ?? note.content;
        if (content.trim().isEmpty) continue;
        final code = _sectionCode(original);
        final label =
            labels[code] ??
            ClinicalSection.values
                .where((s) => s.code == code)
                .firstOrNull
                ?.label ??
            (_decode(original.content)?['label'] as String? ??
                'Rubrique clinique');
        final section = ClinicalSection(code, label);
        final author = authors[note.createdBy] ??= await reader.fullName(
          note.createdBy,
        );
        entries.add(
          ClinicalEntry(
            id: original.id,
            sheetId: group.key,
            date: ClinicalFormat.dateTime(original.writtenAt),
            section: section,
            content: content,
            before: latest[code],
            meta:
                '${note.id != original.id ? 'Modifié le ' : ''}'
                '${ClinicalFormat.dateTime(note.writtenAt)} · $author',
          ),
        );
      }
      for (final entry in entries) {
        latest[entry.section.code] = entry.content;
      }
      entries.sort(
        (a, b) => (order[a.section.code] ?? order.length).compareTo(
          order[b.section.code] ?? order.length,
        ),
      );
      sheets.add(entries);
    }
    return [for (final sheet in sheets.reversed) ...sheet];
  }

  static String _sectionCode(ClinicalNoteRow note) {
    final custom = _decode(note.content)?['section'];
    // Les rubriques libres restent des observations pour les compteurs de suivi.
    if (note.kind == ClinicalSection.monitoring.code &&
        custom is String &&
        custom.startsWith(ServiceField.customFollowupPrefix)) {
      return custom;
    }
    return note.kind;
  }
}
