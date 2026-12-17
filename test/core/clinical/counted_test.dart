import 'package:flutter_test/flutter_test.dart';
import 'package:lopitalo/core/clinical/counted.dart';

void main() {
  test('accorde le nombre et son nom', () {
    expect(counted(0, 'relevé'), '0 relevé');
    expect(counted(1, 'relevé'), '1 relevé');
    expect(counted(2, 'lit libre'), '2 lits libres');
  });
}
