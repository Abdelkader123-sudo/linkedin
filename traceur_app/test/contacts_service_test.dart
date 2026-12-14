import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/contacts_service.dart';
import 'package:traceur_app/messagerie_service.dart';

void main() {
  test('l’annuaire sépare le numéro courant des autres contacts', () {
    final annuaire = EtatAnnuaire.fromJson({
      'contacts': [
        {
          'id': 'me',
          'nom': 'Ben Ali',
          'prenom': 'Sami',
          'telephone': '11111111',
        },
        {
          'id': 'other',
          'nom': 'Trabelsi',
          'prenom': 'Meriem',
          'telephone': '22222222',
        },
      ],
    }, utilisateurId: 'me');

    expect(annuaire.contacts, hasLength(1));
    expect(annuaire.contacts.single.id, 'other');
  });

  test(
    'une conversation directe avec soi-même est refusée avant la requête',
    () {
      final service = MessagerieService(utilisateurId: 'current-user');

      expect(
        () => service.ouvrirConversation('current-user'),
        throwsA(
          isA<ErreurApi>().having(
            (erreur) => erreur.message,
            'message',
            'Vous ne pouvez pas vous écrire à vous-même.',
          ),
        ),
      );
    },
  );
}
