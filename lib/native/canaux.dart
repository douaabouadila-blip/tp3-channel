
import 'package:flutter/services.dart';

class Canaux {
  // Canal 1 : Informations du téléphone
  static const MethodChannel _infosChannel =
  MethodChannel('appareil/infos');

  // Canal 2 : Vibration
  static const MethodChannel _vibrerChannel =
  MethodChannel('appareil/vibrer');

  // Canal 3 : Capteur de lumière
  static const EventChannel _lumiereChannel =
  EventChannel('capteur/lumiere');

  // Canal 4 : Microphone
  static const EventChannel _microChannel =
  EventChannel('capteur/microphone');

  // Lire les informations du téléphone
  static Future<Map<String, dynamic>> lireInfos() async {
    final Map<dynamic, dynamic>? resultat =
    await _infosChannel.invokeMapMethod<dynamic, dynamic>('lire');

    return resultat?.map(
          (key, value) => MapEntry(key.toString(), value),
    ) ??
        {};
  }

  // Envoyer une commande de vibration
  static Future<void> vibrer(String motif) async {
    await _vibrerChannel.invokeMethod<bool>(
      'vibrer',
      {'motif': motif},
    );
  }

  // Écouter le capteur de lumière
  static Stream<double> ecouterLumiere() {
    return _lumiereChannel
        .receiveBroadcastStream()
        .map((event) => (event as num).toDouble());
  }

  // Écouter le microphone
  static Stream<double> ecouterMicrophone() {
    return _microChannel
        .receiveBroadcastStream()
        .map((event) => (event as num).toDouble());
  }
}

