import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/lstm_page.dart';

void main() {
  test('affiche le nom du troupeau fourni par le backend', () {
    final evenement = EvenementLstm.fromJson({
      'animal_id': 'troupeau_principal',
      'nom_trajectoire': 'Troupeau principal',
      'instant_local': '2026-01-01T12:00:00',
      'erreur_m': 8.0,
      'seuil_m': 100.0,
    });

    expect(evenement.animalId, 'troupeau_principal');
    expect(evenement.nomTrajectoire, 'Troupeau principal');
  });
}
