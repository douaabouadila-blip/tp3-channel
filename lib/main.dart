
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'native/canaux.dart';

void main() {
  runApp(const MonApplication());
}

class MonApplication extends StatelessWidget {
  const MonApplication({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TP3 Platform Channels',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const PageInfos(),
    );
  }
}

class PageInfos extends StatefulWidget {
  const PageInfos({super.key});

  @override
  State<PageInfos> createState() => _PageInfosState();
}

class _PageInfosState extends State<PageInfos> {
  Map<String, dynamic> infos = {};
  bool chargement = true;
  String? erreur;
  String? motifEnCours;

  late Stream<double> fluxLumiere;
  late Stream<double> fluxMicrophone;

  @override
  void initState() {
    super.initState();

    fluxLumiere = Canaux.ecouterLumiere();
    fluxMicrophone = Canaux.ecouterMicrophone();

    chargerInfos();
  }

  // Charger les informations du téléphone
  Future<void> chargerInfos() async {
    setState(() {
      chargement = true;
      erreur = null;
    });

    try {
      final resultat = await Canaux.lireInfos();

      setState(() {
        infos = resultat;
        chargement = false;
      });
    } catch (e) {
      setState(() {
        erreur = e.toString();
        chargement = false;
      });
    }
  }

  // Lancer une vibration
  Future<void> lancerVibration(String motif) async {
    setState(() {
      motifEnCours = motif;
    });

    try {
      await Canaux.vibrer(motif);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Vibration "$motif" envoyée avec succès'),
        ),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? 'Erreur de vibration'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          motifEnCours = null;
        });
      }
    }
  }

  // Afficher une ligne d'information
  Widget ligneInfo(String titre, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              titre,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valeur,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // Bouton de vibration
  Widget boutonVibration(String motif) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: ElevatedButton(
        onPressed: motifEnCours == null
            ? () => lancerVibration(motif)
            : null,
        child: Text(
          motif.toUpperCase(),
        ),
      ),
    );
  }

  // Afficher le capteur de lumière
  Widget afficherLumiere() {
    return StreamBuilder<double>(
      stream: fluxLumiere,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Capteur de lumière non disponible',
            style: TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          );
        }

        if (!snapshot.hasData) {
          return const CircularProgressIndicator();
        }

        return Text(
          '${snapshot.data!.toStringAsFixed(2)} Lux',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        );
      },
    );
  }

  // Afficher le niveau sonore du microphone
  Widget afficherMicrophone() {
    return StreamBuilder<double>(
      stream: fluxMicrophone,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Microphone non disponible ou permission refusée',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.red),
          );
        }

        if (!snapshot.hasData) {
          return const Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 8),
              Text('En attente du microphone...'),
            ],
          );
        }

        return Text(
          '${snapshot.data!.toStringAsFixed(2)} dBFS',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TP3 - Platform Channels'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Informations du téléphone
            const Text(
              'Informations du téléphone',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            if (chargement)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (erreur != null)
              Text(
                erreur!,
                style: const TextStyle(color: Colors.red),
              )
            else
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    children: [
                      ligneInfo(
                        'Fabricant',
                        infos['fabricant']?.toString() ?? '-',
                      ),
                      ligneInfo(
                        'Modèle',
                        infos['modele']?.toString() ?? '-',
                      ),
                      ligneInfo(
                        'Android',
                        infos['version']?.toString() ?? '-',
                      ),
                      ligneInfo(
                        'SDK',
                        infos['sdk']?.toString() ?? '-',
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: chargerInfos,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualiser les informations'),
            ),

            const Divider(height: 35),

            // Vibration
            const Text(
              'Test de vibration',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              alignment: WrapAlignment.center,
              children: [
                boutonVibration('court'),
                boutonVibration('long'),
                boutonVibration('sos'),
              ],
            ),

            const Divider(height: 35),

            // Capteur de lumière
            const Icon(
              Icons.light_mode,
              size: 35,
              color: Colors.orange,
            ),

            const SizedBox(height: 8),

            const Text(
              'Capteur de lumière',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Center(
              child: afficherLumiere(),
            ),

            const Divider(height: 35),

            // Microphone
            const Icon(
              Icons.mic,
              size: 35,
              color: Colors.green,
            ),

            const SizedBox(height: 8),

            const Text(
              'Niveau sonore du microphone',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Center(
              child: afficherMicrophone(),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}
