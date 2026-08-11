import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'mock_data.dart';

/// `true` si `erreur` correspond à un problème de connectivité (pas de
/// réseau, DNS injoignable, délai dépassé…) plutôt qu'à une réponse HTTP
/// d'erreur du serveur ([ApiException], qui elle doit être traitée normalement
/// et jamais masquée par un repli sur le cache local).
bool estErreurReseau(Object erreur) {
  if (erreur is ApiException) return false;
  return erreur is SocketException ||
      erreur is TimeoutException ||
      erreur is http.ClientException ||
      erreur is HandshakeException ||
      erreur is HttpException;
}

/// Vérifie que l'API Spring Boot répond réellement (§10.3 étape 2) — une
/// connectivité réseau (Wi-Fi/4G) rapportée par le système ne garantit pas
/// que le serveur soit joignable (ex. VPN sans accès au LAN de l'entreprise,
/// serveur arrêté). N'importe quelle réponse HTTP, même une erreur 4xx/5xx,
/// prouve que le serveur a été atteint ; seule une exception réseau signifie
/// qu'il ne l'est pas.
Future<bool> serveurJoignable() async {
  try {
    await http
        .get(Uri.parse(ApiConfig.baseUrl))
        .timeout(const Duration(seconds: 6));
    return true;
  } catch (e) {
    return !estErreurReseau(e) ? true : false;
  }
}
