import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/colliers_service.dart';

void main() {
  test('decode the current collar assignment and its reassignment history', () {
    final collier = Collier.fromJson({
      'collier_id': 'imei-123',
      'animal_id': 'animal-b',
      'derniere_reception': '2025-03-10T12:00:00Z',
      'affectations': [
        {
          'animal_id': 'animal-a',
          'debut': '2025-03-08T10:00:00Z',
          'fin': '2025-03-09T10:00:00Z',
        },
        {'animal_id': 'animal-b', 'debut': '2025-03-09T10:00:00Z', 'fin': null},
      ],
    });

    expect(collier.id, 'imei-123');
    expect(collier.animalId, 'animal-b');
    expect(collier.derniereReception, DateTime.utc(2025, 3, 10, 12));
    expect(collier.historique, hasLength(2));
    expect(collier.historique.first.fin, DateTime.utc(2025, 3, 9, 10));
    expect(collier.historique.last.fin, isNull);
  });

  test('rejects malformed collar assignment records', () {
    expect(
      () => Collier.fromJson({
        'collier_id': 'imei-123',
        'animal_id': null,
        'affectations': [
          {'animal_id': 'animal-a', 'debut': null, 'fin': null},
        ],
      }),
      throwsFormatException,
    );
  });
}
