import 'package:dartz/dartz.dart';
import 'package:lopitalo/core/errors/failure.dart';
import 'package:lopitalo/core/usecases/usecase.dart';
import '../entities/registration_draft.dart';
import '../entities/registration_validation.dart';
import '../entities/registration_location.dart';

enum RegistrationField {
  name,
  type,
  country,
  city,
  timezone,
  lastName,
  firstName,
  function,
  email,
  newService,
  addService,
  renameService,
  removeService,
  selectService,
  addRoom,
  removeRoom,
  saveBed,
  removeBed,
  saveRole,
  removeRole,
  saveLevel,
  removeLevel,
}

class RegistrationEdit {
  const RegistrationEdit(this.draft, this.field, this.value, {this.index});
  final RegistrationDraft draft;
  final RegistrationField field;
  final Object value;
  final int? index;
}

/// Toutes les mutations et validations de l'organisation restent hors UI.
class EditRegistration extends UseCase<RegistrationDraft, RegistrationEdit> {
  @override
  Future<Either<Failure, RegistrationDraft>> call(RegistrationEdit p) async {
    final d = p.draft;
    final value = p.value;
    final text = value is String ? value : '';
    final indexedLength = switch (p.field) {
      RegistrationField.renameService ||
      RegistrationField.removeService => d.services.length,
      RegistrationField.addRoom ||
      RegistrationField.removeRoom ||
      RegistrationField.saveBed ||
      RegistrationField.removeBed => d.rooms.length,
      RegistrationField.saveRole ||
      RegistrationField.removeRole => d.roles.length,
      RegistrationField.saveLevel ||
      RegistrationField.removeLevel => d.levels.length,
      _ => null,
    };
    if (p.index != null &&
        indexedLength != null &&
        (p.index! < 0 || p.index! >= indexedLength)) {
      return _error('Cet élément n’existe plus.');
    }
    if (p.index == null &&
        const {
          RegistrationField.renameService,
          RegistrationField.removeService,
          RegistrationField.removeRoom,
          RegistrationField.saveBed,
          RegistrationField.removeBed,
          RegistrationField.removeRole,
          RegistrationField.removeLevel,
        }.contains(p.field)) {
      return _error('Choisissez un élément à modifier.');
    }
    RegistrationDraft next;
    switch (p.field) {
      case RegistrationField.name:
        next = d.copyWith(name: text);
      case RegistrationField.type:
        next = d.copyWith(type: text);
      case RegistrationField.country:
        if (!RegistrationLocation.countries.contains(text)) {
          return _error('Choisissez un pays dans la liste.');
        }
        next = text == d.country
            ? d
            : d.copyWith(country: text, city: '', timezone: '');
      case RegistrationField.city:
        final timezone = RegistrationLocation.timezone(d.country, text);
        if (timezone == null) return _error('Choisissez une ville de ce pays.');
        next = d.copyWith(city: text, timezone: timezone);
      case RegistrationField.timezone:
        next = d.copyWith(
          timezone: RegistrationLocation.timezone(d.country, d.city) ?? '',
        );
      case RegistrationField.newService:
        next = d.copyWith(newService: text);
      case RegistrationField.lastName:
      case RegistrationField.firstName:
      case RegistrationField.function:
      case RegistrationField.email:
        next = d.copyWith(
          admin: AdminDraft(
            lastName: p.field == RegistrationField.lastName
                ? text
                : d.admin.lastName,
            firstName: p.field == RegistrationField.firstName
                ? text
                : d.admin.firstName,
            function: p.field == RegistrationField.function
                ? text
                : d.admin.function,
            email: p.field == RegistrationField.email ? text : d.admin.email,
          ),
        );
      case RegistrationField.addService:
      case RegistrationField.renameService:
        final name = text.trim();
        if (name.isEmpty) {
          return _error(
            'Saisissez le nom du service.',
            field: p.field == RegistrationField.addService
                ? 'services'
                : 'editor.name',
          );
        }
        final index = p.index;
        if (d.services.indexed.any(
          (s) => s.$1 != index && s.$2.toLowerCase() == name.toLowerCase(),
        )) {
          return _error(
            'Ce service existe déjà.',
            field: p.field == RegistrationField.addService
                ? 'services'
                : 'editor.name',
          );
        }
        final services = [...d.services];
        var rooms = d.rooms;
        if (index == null) {
          services.add(name);
        } else {
          final old = services[index];
          services[index] = name;
          rooms = rooms
              .map(
                (r) => r.service == old
                    ? RoomDraft(
                        name: r.name,
                        prefix: r.prefix,
                        beds: r.beds,
                        service: name,
                      )
                    : r,
              )
              .toList();
        }
        next = d.copyWith(services: services, rooms: rooms, newService: '');
      case RegistrationField.removeService:
        final services = [...d.services]..removeAt(p.index!);
        final removed = d.services[p.index!];
        final selected = d.services.isEmpty
            ? ''
            : d.services[d.selectedService];
        final selectedIndex = services.indexOf(selected);
        next = d.copyWith(
          services: services,
          rooms: d.rooms.where((r) => r.service != removed).toList(),
          selectedService: selectedIndex < 0 ? 0 : selectedIndex,
        );
      case RegistrationField.removeRoom:
        next = d.copyWith(rooms: [...d.rooms]..removeAt(p.index!));
      case RegistrationField.removeRole:
        if (d.roles[p.index!].isSystem)
          return _error('Le rôle du propriétaire doit être conservé.');
        next = d.copyWith(roles: [...d.roles]..removeAt(p.index!));
      case RegistrationField.removeLevel:
        next = d.copyWith(levels: [...d.levels]..removeAt(p.index!));
      case RegistrationField.saveBed:
      case RegistrationField.removeBed:
        final room = d.rooms[p.index!];
        final input = value as Map<String, String>;
        final beds = [...room.beds];
        final bedIndex = beds.indexOf(input['original'] ?? '');
        if (bedIndex < 0) return _error('Ce lit n’existe plus.');
        if (p.field == RegistrationField.removeBed) {
          if (beds.length == 1) {
            return _error(
              'Une salle doit garder au moins un lit. Supprimez la salle si nécessaire.',
            );
          }
          beds.removeAt(bedIndex);
        } else {
          final name = (input['name'] ?? '').trim();
          if (name.isEmpty) return _error('Saisissez le nom du lit.');
          if (d.rooms.any(
            (r) =>
                r.service == room.service &&
                r.beds.any(
                  (b) =>
                      !(identical(r, room) && b == input['original']) &&
                      b.toLowerCase() == name.toLowerCase(),
                ),
          )) {
            return _error('Un lit porte déjà ce nom dans ce service.');
          }
          beds[bedIndex] = name;
        }
        final rooms = [...d.rooms];
        rooms[p.index!] = RoomDraft(
          name: room.name,
          prefix: room.prefix,
          beds: beds,
          service: room.service,
        );
        next = d.copyWith(rooms: rooms);
      case RegistrationField.selectService:
        final selected = value as int;
        if (selected < 0 || selected >= d.services.length) {
          return _error('Ce service n’existe plus.');
        }
        next = d.copyWith(selectedService: selected);
      case RegistrationField.addRoom:
        final input = value as Map<String, String>;
        final count = int.tryParse(input['count'] ?? '') ?? 0;
        if (count < 1 || count > 500) {
          return _error('Indiquez de 1 à 500 lits.', field: 'editor.count');
        }
        final prefix = (input['prefix'] ?? '').trim();
        final r = RoomDraft(
          name: input['name'] ?? '',
          prefix: prefix,
          beds:
              p.index != null &&
                  d.rooms[p.index!].prefix == prefix &&
                  d.rooms[p.index!].beds.length == count
              ? d.rooms[p.index!].beds
              : List.generate(count, (i) => '$prefix${i + 1}'),
        );
        if (d.services.isEmpty) {
          return _error('Ajoutez un service avant ses salles.');
        }
        if (r.name.trim().isEmpty) {
          return _error('Saisissez le nom de la salle.');
        }
        if (r.prefix.isEmpty) {
          return _error('Saisissez un préfixe.', field: 'editor.prefix');
        }
        final service = d.services[d.selectedService];
        if (d.organisation.any((o) => o.name == service && o.technical)) {
          return _error('Un plateau technique ne contient pas de lits.');
        }
        if (d.rooms.indexed.any((entry) {
          final (index, x) = entry;
          return index != p.index &&
              x.service == service &&
              (x.name.toLowerCase() == r.name.trim().toLowerCase() ||
                  x.beds.any(r.beds.contains));
        })) {
          return _error(
            'Une salle ou un lit porte déjà ce nom dans ce service.',
          );
        }
        final rooms = [...d.rooms];
        final updated = RoomDraft(
          name: r.name.trim(),
          prefix: r.prefix.trim(),
          beds: r.beds,
          service: service,
        );
        if (p.index == null) {
          rooms.add(updated);
        } else {
          rooms[p.index!] = updated;
        }
        next = d.copyWith(rooms: rooms);
      case RegistrationField.saveRole:
        final role = value as RoleDraft;
        if (role.rights.length != d.rights.length) {
          return _error('Les droits du rôle sont incomplets.');
        }
        if (role.name.trim().isEmpty) {
          return _error('Saisissez le nom du rôle.');
        }
        if (d.roles.indexed.any(
          (r) =>
              r.$1 != p.index &&
              r.$2.name.toLowerCase() == role.name.trim().toLowerCase(),
        )) {
          return _error('Ce rôle existe déjà.');
        }
        if (p.index != null && d.roles[p.index!].isSystem && !role.rights[5]) {
          return _error('Le propriétaire doit pouvoir gérer le personnel.');
        }
        final roles = [...d.roles];
        final cleaned = RoleDraft(
          name: role.name.trim(),
          summary: [
            for (var i = 0; i < d.rights.length; i++)
              if (role.rights[i]) d.rights[i],
          ],
          rights: role.rights,
          scope: p.index == null ? role.scope : d.roles[p.index!].scope,
          permissions: p.index == null
              ? role.permissions
              : d.roles[p.index!].permissions,
          isSystem: p.index == null
              ? role.isSystem
              : d.roles[p.index!].isSystem,
        );
        if (p.index == null) {
          roles.add(cleaned);
        } else {
          roles[p.index!] = cleaned;
        }
        next = d.copyWith(roles: roles);
      case RegistrationField.saveLevel:
        final level = value as PriorityLevelDraft;
        if (level.label.trim().isEmpty) {
          return _error('Saisissez le nom du niveau.');
        }
        final minutes = int.tryParse(level.alarm);
        if (minutes == null || minutes < 0 || minutes > 10080) {
          return _error(
            'Indiquez un délai entre 0 et 10080 minutes.',
            field: 'editor.delay',
          );
        }
        if (d.levels.indexed.any(
          (l) =>
              l.$1 != p.index &&
              l.$2.label.toLowerCase() == level.label.trim().toLowerCase(),
        )) {
          return _error('Ce niveau existe déjà.');
        }
        final levels = [...d.levels];
        final cleaned = PriorityLevelDraft(
          label: level.label.trim(),
          tone: level.tone,
          alarm: '$minutes',
        );
        if (p.index == null) {
          levels.add(cleaned);
        } else {
          levels[p.index!] = cleaned;
        }
        next = d.copyWith(levels: levels);
    }
    return Right(
      next.copyWith(
        organisation: [
          for (final s in next.services)
            ServiceDraft(
              name: s,
              shortName: s,
              technical: d.organisation.any(
                (o) =>
                    o.technical &&
                    (o.name == s ||
                        (p.field == RegistrationField.renameService &&
                            p.index != null &&
                            o.name == d.services[p.index!])),
              ),
              roomCount: next.rooms.where((r) => r.service == s).length,
            ),
        ],
        summary: [
          ('Services', next.services.length),
          ('Salles', next.rooms.length),
          ('Lits', next.rooms.fold(0, (n, r) => n + r.beds.length)),
          ('Rôles', next.roles.length),
        ],
      ),
    );
  }

  Either<Failure, RegistrationDraft> _error(
    String message, {
    String field = 'editor.name',
  }) => Left(RegistrationValidation({field: message}));
}
