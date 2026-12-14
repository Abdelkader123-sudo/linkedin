import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/offline_photo_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');

  test(
    'les photos sont déléguées au stockage natif et isolées par compte',
    () async {
      final fichiers = <String, Uint8List>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = Map<Object?, Object?>.from(call.arguments as Map);
            final cle = '${arguments['scope']}:${arguments['animalId']}';
            switch (call.method) {
              case 'writePhoto':
                fichiers[cle] = arguments['bytes'] as Uint8List;
                return null;
              case 'readPhoto':
                return fichiers[cle];
              case 'deletePhoto':
                fichiers.remove(cle);
                return null;
              default:
                throw MissingPluginException('Méthode inattendue.');
            }
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final compteA = OfflinePhotoStorage(
        scopeForTesting: () => 'ferme-a:utilisateur-a',
      );
      final compteB = OfflinePhotoStorage(
        scopeForTesting: () => 'ferme-b:utilisateur-b',
      );
      final image = [0xFF, 0xD8, 0xFF, 0x01];

      await compteA.ecrire('animal-1', image);

      expect(await compteA.lire('animal-1'), image);
      expect(await compteB.lire('animal-1'), isNull);
      await compteA.supprimer('animal-1');
      expect(await compteA.lire('animal-1'), isNull);
    },
  );
}
