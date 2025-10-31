// lib/main.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:async'; // Nécessaire pour l'utilisation de .timeout()

void main() {
  runApp(const MonApplication());
}

// -------------------------
// CLASSE 1 : MonApplication (Application principale)
// -------------------------
class MonApplication extends StatelessWidget {
  const MonApplication({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Application Météo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const PrevisionInterface(), // home: PrevisionInterface()
      debugShowCheckedModeBanner: false, // Cache la bannière de debug
    );
  }
}

// -------------------------
// CLASSE 2 : PrevisionInterface (Interface utilisateur et logique)
// -------------------------
class PrevisionInterface extends StatefulWidget {
  const PrevisionInterface({super.key});

  @override
  State<PrevisionInterface> createState() => _PrevisionInterfaceState();
}

class _PrevisionInterfaceState extends State<PrevisionInterface> {
  // Champ de texte pour la ville
  final TextEditingController _villeController = TextEditingController();
  // État de chargement
  bool _isLoading = false;
  // Données météo stockées
  Map<String, dynamic>? _DonneesMeteo;

  // ✅ Votre clé API OpenWeather
  final String _apiKey = 'dff03ecc30dde58e4e756063cf15465b';
  final String _authority = 'api.openweathermap.org';
  final String _unencodedPath = '/data/2.5/weather';

  // -------------------------
  // MÉTHODE DE RÉCUPÉRATION DES DONNÉES
  // -------------------------
  Future<void> _RecupererDonnees() async {
    final String ville = _villeController.text.trim();

    if (ville.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez saisir le nom d\'une ville.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _DonneesMeteo = null;
    });

    try {
      // Construction de l’URL sécurisée (Uri.https)
      final Uri url = Uri.https(_authority, _unencodedPath, {
        'q': ville,
        'appid': _apiKey,
        'units': 'metric', // Pour obtenir la température en Celsius
        'lang': 'fr', // Pour une description en français
      });

      // Effectuer la requête avec un délai d'attente
      final http.Response reponse = await http
          .get(url)
          .timeout(const Duration(seconds: 15));

      if (reponse.statusCode == 200) {
        // Conversion JSON en Map Dart
        final Map<String, dynamic> jsonData = json.decode(reponse.body);
        setState(() {
          _DonneesMeteo = jsonData;
        });
      } else {
        // Gestion détaillée des erreurs HTTP (très bonne pratique !)
        String errorMessage;
        if (reponse.statusCode == 401) {
          errorMessage = 'Clé API invalide. Vérifiez votre clé.';
        } else if (reponse.statusCode == 404) {
          errorMessage = 'Ville non trouvée. Vérifiez le nom saisi.';
        } else {
          errorMessage =
              'Erreur serveur (${reponse.statusCode}). Réessayez plus tard.';
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
        setState(() {
          _DonneesMeteo =
              {}; // S'assurer que le widget d'affichage ne s'affiche pas
        });
      }
    } on TimeoutException {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La requête a expiré (délai dépassé).')),
      );
    } catch (e) {
      // Gestion des erreurs réseau
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erreur réseau ou inconnue : $e')));
    } finally {
      setState(() {
        _isLoading = false; // Arrête l'indicateur de chargement
      });
    }
  }

  // Libère le contrôleur lorsque le widget est retiré de l'arbre
  @override
  void dispose() {
    _villeController.dispose();
    super.dispose();
  }

  // -------------------------
  // CONSTRUCTION DE L'INTERFACE
  // -------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Prévisions Météo')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            const Text(
              'Entrez le nom d\'une ville pour obtenir la météo actuelle',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _villeController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Ville',
                hintText: 'Exemple : Paris',
              ),
              onSubmitted: (_) => _RecupererDonnees(),
            ),
            const SizedBox(height: 12),
            // Bouton désactivé pendant le chargement
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _RecupererDonnees,
              icon: const Icon(Icons.cloud_download),
              label: const Text('Obtenir la météo'),
            ),
            const SizedBox(height: 20),

            // Affichage conditionnel
            if (_isLoading) const CircularProgressIndicator(),

            if (!_isLoading &&
                _DonneesMeteo != null &&
                _DonneesMeteo!.isNotEmpty)
              Expanded(child: DonneesMeteoWidget(donneesMeteo: _DonneesMeteo!)),

            if (!_isLoading &&
                (_DonneesMeteo == null || _DonneesMeteo!.isEmpty))
              const Expanded(
                child: Center(
                  child: Text(
                    'Aucune donnée disponible.\nSaisissez une ville et appuyez sur "Obtenir la météo".',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------
// CLASSE 3 : DonneesMeteoWidget (Affichage des résultats)
// -------------------------
class DonneesMeteoWidget extends StatelessWidget {
  final Map<String, dynamic> donneesMeteo;

  // Utilisation de 'key?' car c'est un StatelessWidget, conforme aux bonnes pratiques
  const DonneesMeteoWidget({super.key, required this.donneesMeteo});

  @override
  Widget build(BuildContext context) {
    try {
      // Extraction sécurisée des données avec vérification des types
      final double temp = (donneesMeteo['main']?['temp'] as num? ?? 0)
          .toDouble();
      final String description =
          (donneesMeteo['weather'] as List?)?.isNotEmpty == true
          ? donneesMeteo['weather'][0]['description'] ?? ''
          : 'Non spécifié';
      final int humidity = donneesMeteo['main']?['humidity'] ?? 0;
      final double windSpeed = (donneesMeteo['wind']?['speed'] as num? ?? 0)
          .toDouble();
      final String cityName = donneesMeteo['name'] ?? 'Ville Inconnue';

      return Card(
        elevation: 6,
        margin: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min, // Occupe l'espace nécessaire
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cityName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const Divider(height: 20),

              _buildInfoRow(
                Icons.thermostat_outlined,
                'Température',
                '${temp.toStringAsFixed(1)} °C',
                Colors.orangeAccent,
              ),
              _buildInfoRow(
                Icons.cloud_outlined,
                'Description',
                description.isNotEmpty
                    ? description[0].toUpperCase() + description.substring(1)
                    : 'N/A',
                Colors.blueAccent,
              ),
              _buildInfoRow(
                Icons.opacity,
                'Humidité',
                '$humidity %',
                Colors.lightBlue,
              ),
              _buildInfoRow(
                Icons.air,
                'Vent',
                '${windSpeed.toStringAsFixed(1)} m/s',
                Colors.green,
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      // En cas d'erreur de parsing des données reçues
      return Center(
        child: Text(
          'Erreur lors de l\'affichage des données météo : $e',
          textAlign: TextAlign.center,
        ),
      );
    }
  }

  // Fonction utilitaire pour construire une ligne d'information
  Widget _buildInfoRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(
            '$label : ',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}
