import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/sante_api.dart';

void main() {
  test('un événement santé conserve ses champs hors connexion', () {
    final evenement = EvenementSante(
      id: 'event-1',
      animalId: 'animal-1',
      type: 'vaccination',
      titre: 'Rappel annuel',
      date: DateTime.utc(2026, 11, 19),
      note: 'Vaccin administré',
      prochaineEcheance: DateTime.utc(2027, 11, 19),
      enAttente: true,
    );

    final recharge = EvenementSante.fromJson(evenement.toJson());

    expect(recharge.id, evenement.id);
    expect(recharge.animalId, evenement.animalId);
    expect(recharge.date, evenement.date);
    expect(recharge.prochaineEcheance, evenement.prochaineEcheance);
    expect(recharge.enAttente, isTrue);
    expect(evenement.toApiJson(), isNot(contains('id')));
    expect(evenement.toApiJson(), isNot(contains('animal_id')));
  });
}
