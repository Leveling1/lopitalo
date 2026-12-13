import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/features/ward/domain/entities/ward_plan.dart';
import 'package:lopitalo/features/ward/domain/usecases/search_ward_services.dart';

void main() {
  const services = [
    WardService('1', 'Unité exemple', 2),
    WardService('2', 'Service fictif', 0),
  ];
  Future<List<WardService>> search(String query) async =>
      (await SearchWardServices()(
        SearchWardServicesParams(services, query),
      )).getOrElse(() => []);
  test('recherche locale sans accents ni casse', () async {
    expect(await search(' UNITE '), [services.first]);
    expect(await search('fictif'), [services.last]);
  });
  test('le filtre lits libres se combine avec la recherche', () async {
    final usecase = SearchWardServices();
    final free = await usecase(
      SearchWardServicesParams(services, '', onlyFree: true),
    );
    expect(free.getOrElse(() => []), [services.first]);
    final full = await usecase(
      SearchWardServicesParams(services, 'fictif', onlyFree: true),
    );
    expect(full.getOrElse(() => []), isEmpty);
  });
  test('requête vide et résultat vide', () async {
    expect(await search('  '), services);
    expect(await search('absent'), isEmpty);
  });
}
