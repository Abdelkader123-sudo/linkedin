import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/animaux_api.dart';

void main() {
  test('les fiches conservent les métadonnées des photos partagées', () {
    final fiche = InfoAnimal.fromJson({
      'type': 'Vache laitière',
      'sexe': 'femelle',
      'photo_disponible': true,
      'photo_version': '2026-03-14T12:00:00+00:00',
    });

    final miseAJour = fiche.copyWith(photoVersion: '2026-03-14T12:05:00+00:00');

    expect(miseAJour.type, 'Vache laitière');
    expect(miseAJour.photoDisponible, isTrue);
    expect(miseAJour.photoVersion, '2026-03-14T12:05:00+00:00');
    expect(miseAJour.toJson(), isNot(contains('photo_disponible')));
  });
}
