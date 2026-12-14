import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/carte_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/native/offline_tile_provider.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/ws_service.dart';

class _MemoryOfflineStorage implements OfflineStorageDriver {
  @override
  Future<Object?> read(String scope, String key) async => null;

  @override
  Future<void> write(String scope, String key, Object? value) async {}

  @override
  Future<void> delete(String scope, String key) async {}

  @override
  Future<Map<String, Object?>> readAll(String scope, String prefix) async => {};
}

WsService _creerService() => WsService(
  stockage: OfflineStorage(
    driver: _MemoryOfflineStorage(),
    scopeForTesting: () => 'client:utilisateur',
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'loadMapTile') return null;
          throw MissingPluginException('Méthode inattendue.');
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets(
    'la carte reste en plan, sans statut de connexion, avec une zone verte',
    (tester) async {
      final service = _creerService();
      addTearDown(() {
        service.arreter();
        service.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: CartePage(service: service),
        ),
      );
      await tester.pump();

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': null,
        'pature': {
          'coordinates': [
            {'latitude': 36.80, 'longitude': 10.18},
            {'latitude': 36.81, 'longitude': 10.18},
            {'latitude': 36.81, 'longitude': 10.19},
          ],
        },
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      final tileLayer = map.children.whereType<TileLayer>().single;
      final pasturePolygon = map.children
          .whereType<PolygonLayer>()
          .single
          .polygons
          .single;

      expect(tileLayer.tileProvider, isA<NativeOfflineTileProvider>());
      expect(
        tileLayer.urlTemplate,
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      );
      expect(pasturePolygon.borderColor, const Color(0xFF1E6A4B));
      expect(
        pasturePolygon.color,
        const Color(0xFF1E6A4B).withValues(alpha: 0.16),
      );
      expect(find.text('Satellite'), findsNothing);
      expect(find.text('En ligne'), findsNothing);
      expect(find.text('Hors ligne'), findsNothing);
      expect(find.text('Connexion au suivi interrompue'), findsNothing);
    },
  );

  testWidgets(
    'la reconnexion ne réaffiche pas les alertes reçues en synchronisation',
    (tester) async {
      final service = _creerService();
      addTearDown(() {
        service.arreter();
        service.dispose();
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: CartePage(service: service),
        ),
      );
      await tester.pump();

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': null,
        'pature': null,
      });
      await tester.pump();

      service.suspendre();
      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [
          {
            'animal_id': 'animal-1',
            'type': 'hors_pature',
            'resolue': false,
            'timestamp': '2026-11-21T07:00:00Z',
          },
        ],
        'troupeau': null,
        'pature': null,
      });
      await tester.pump();

      expect(find.textContaining('animal-1'), findsNothing);

      service.traiterMessagePourTests({
        'type': 'alerte',
        'data': {
          'animal_id': 'animal-2',
          'type': 'hors_pature',
          'resolue': false,
          'timestamp': '2026-11-21T07:01:00Z',
        },
      });
      await tester.pump();

      expect(find.textContaining('animal-2'), findsOneWidget);
      service.arreter();
    },
  );

  testWidgets('le panneau des groupes s’ouvre et se ferme par glissement', (
    tester,
  ) async {
    final service = _creerService();
    addTearDown(() {
      service.arreter();
      service.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: CartePage(service: service),
      ),
    );
    service.traiterMessagePourTests({
      'type': 'etat',
      'positions': [
        {'animal_id': 'animal-1', 'lat': 36.8, 'lon': 10.1},
      ],
      'alertes_actives': [],
      'troupeau': null,
      'pature': null,
    });
    await tester.pump();

    expect(find.text('GROUPES DÉTECTÉS'), findsOneWidget);
    expect(find.text('Animaux suivis en direct'), findsNothing);

    await tester.drag(find.text('GROUPES DÉTECTÉS'), const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(find.text('Animaux suivis en direct'), findsOneWidget);

    await tester.drag(find.text('GROUPES DÉTECTÉS'), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(find.text('Animaux suivis en direct'), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets(
    'la liste de la carte précise quels animaux ont chaque anomalie active',
    (tester) async {
      final service = _creerService();
      addTearDown(() {
        service.arreter();
        service.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: CartePage(service: service),
        ),
      );
      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [
          {'animal_id': 'animal-1', 'type': 'hors_pature', 'resolue': false},
          {
            'animal_id': 'animal-1',
            'type': 'collier_silencieux',
            'resolue': false,
          },
        ],
        'troupeau': null,
        'pature': null,
      });
      await tester.pump();

      await tester.tap(find.text('GROUPES DÉTECTÉS'));
      await tester.pumpAndSettle();

      expect(find.text('ANIMAUX AVEC ANOMALIE'), findsOneWidget);
      expect(find.text('animal-1'), findsOneWidget);
      expect(find.textContaining('Animal sorti du pâturage'), findsOneWidget);
      expect(
        find.textContaining('Collier sans signal'),
        findsAtLeastNWidgets(1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'la carte affiche la distance du troupeau principal aux groupes et isolés',
    (tester) async {
      final service = _creerService();
      addTearDown(() {
        service.arreter();
        service.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: CartePage(service: service),
        ),
      );

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': {
          'statut': 'ok',
          'grand_troupeau': {
            'centre_lat': 36.8015,
            'centre_lon': 10.182,
            'rayon_m': 10.0,
            'animaux': ['a1', 'a2', 'a3', 'a4', 'a5'],
          },
          'autres_groupes': [
            {
              'type': 'troupeau',
              'zone': {
                'centre_lat': 36.8015,
                'centre_lon': 10.183,
                'rayon_m': 10.0,
                'animaux': ['b1', 'b2'],
              },
            },
            {
              'type': 'individuel',
              'zone': {
                'centre_lat': 36.8015,
                'centre_lon': 10.184,
                'rayon_m': 0.0,
                'animaux': ['c1'],
              },
            },
          ],
        },
        'pature': null,
      });
      await tester.pump();
      await tester.pump();

      expect(find.text('89 m'), findsOneWidget);
      expect(find.text('178 m'), findsOneWidget);

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [
          {'animal_id': 'a1', 'lat': 36.8015, 'lon': 10.182},
          {'animal_id': 'a6', 'lat': 36.802, 'lon': 10.182},
        ],
        'alertes_actives': [],
        'troupeau': null,
        'pature': null,
      });
      await tester.pump();

      expect(find.text('89 m'), findsOneWidget);
      expect(find.text('178 m'), findsOneWidget);

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [
          {'animal_id': 'a1', 'lat': 36.8025, 'lon': 10.182},
          {'animal_id': 'a6', 'lat': 36.802, 'lon': 10.182},
        ],
        'alertes_actives': [],
        'troupeau': {
          'statut': 'ok',
          'grand_troupeau': {},
          'autres_groupes': [],
        },
        'pature': null,
      });
      await tester.pump();

      final mapAfterMovement = tester.widget<FlutterMap>(
        find.byType(FlutterMap),
      );
      final distanceLines = mapAfterMovement.children
          .whereType<PolylineLayer>()
          .single
          .polylines;
      expect(distanceLines, hasLength(2));
      expect(
        distanceLines.every(
          (line) => (line.points.first.latitude - 36.8025).abs() < 0.000001,
        ),
        isTrue,
      );
      expect(
        mapAfterMovement.children.whereType<CircleLayer>().single.circles,
        hasLength(3),
      );
      service.arreter();
    },
  );
}
