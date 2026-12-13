import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/enums/enums.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/filter_ward_beds.dart';

void main() {
  const urgent = WardBed(
    bedId: 'a1',
    bed: 'A1',
    room: 'Salle A',
    patient: 'Testeur Paul',
    tone: PriorityTone.urgent,
  );
  const watch = WardBed(
    bedId: 'a2',
    bed: 'A2',
    room: 'Salle A',
    patient: 'Testeuse Marie',
    tone: PriorityTone.watch,
  );
  const standard = WardBed(
    bedId: 'b1',
    bed: 'B1',
    room: 'Salle B',
    patient: 'Testeur Jean',
  );
  const free = WardBed.free('B2', 'Salle B', bedId: 'b2');
  const unavailable = WardBed(
    bedId: 'b3',
    bed: 'B3',
    room: 'Salle B',
    state: BedState.unavailable,
    tone: PriorityTone.urgent,
  );
  const rooms = [
    WardRoom(name: 'Salle A', occupancy: '2 sur 2', beds: [urgent, watch]),
    WardRoom(
      name: 'Salle B',
      occupancy: '1 sur 3',
      beds: [standard, free, unavailable],
    ),
  ];

  Future<List<WardRoom>> filter(WardBedFilter f) async =>
      (await FilterWardBeds()(
        FilterWardBedsParams(rooms, f),
      )).getOrElse(() => []);

  List<String> labels(List<WardRoom> rooms) => [
    for (final r in rooms)
      for (final b in r.beds) b.bed,
  ];

  test('« Tous » garde toutes les salles et tous les lits', () async {
    expect(await filter(WardBedFilter.all), rooms);
  });

  test('« Prioritaires » ne garde que les lits occupés urgents', () async {
    final result = await filter(WardBedFilter.priority);
    expect(labels(result), ['A1']);
    expect(result.single.name, 'Salle A');
    expect(result.single.occupancy, '2 sur 2');
  });

  test('« À surveiller » et « Libres »', () async {
    expect(labels(await filter(WardBedFilter.watch)), ['A2']);
    final freeRooms = await filter(WardBedFilter.free);
    expect(labels(freeRooms), ['B2']);
    expect(freeRooms.single.name, 'Salle B');
  });

  test('aucun lit correspondant : aucune salle', () async {
    final result = await FilterWardBeds()(
      const FilterWardBedsParams([
        WardRoom(name: 'Salle C', occupancy: '0 sur 1', beds: [standard]),
      ], WardBedFilter.priority),
    );
    expect(result.getOrElse(() => rooms), isEmpty);
  });
}
