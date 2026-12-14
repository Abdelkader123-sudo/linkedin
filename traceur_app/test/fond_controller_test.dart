import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/fond_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');

  test(
    'le choix d’apparence est restauré après recréation du contrôleur',
    () async {
      final preferences = <String, bool>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = Map<Object?, Object?>.from(call.arguments as Map);
            final key = arguments['key'] as String;
            if (call.method == 'readPreferenceBoolean') {
              return preferences[key];
            }
            if (call.method == 'writePreferenceBoolean') {
              preferences[key] = arguments['value'] as bool;
              return null;
            }
            throw MissingPluginException('Méthode inattendue.');
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final premierControleur = FondController();
      await premierControleur.charger();
      expect(premierControleur.value, isFalse);

      await premierControleur.basculer();
      premierControleur.dispose();

      final controleurRestaure = FondController();
      await controleurRestaure.charger();
      expect(controleurRestaure.value, isTrue);
      controleurRestaure.dispose();
    },
  );
}
