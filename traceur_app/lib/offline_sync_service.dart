import 'animaux_api.dart';
import 'sante_api.dart';
import 'temps_travail_service.dart';

class OfflineSyncService {
  static Future<int> synchroniser() async {
    final modificationsAnimaux = await AnimauxApi.synchroniserEnAttente();
    final evenementsSante = await SanteApi.synchroniserEnAttente();
    final evenementsTravail = await TempsTravailService.instance
        .synchroniserEnAttente();
    return modificationsAnimaux + evenementsSante + evenementsTravail;
  }
}
