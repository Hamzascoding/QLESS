import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/establishment.dart';
import '../app_colors.dart';
import '../l10n.dart';

/// Petite carte de l'établissement (OpenStreetMap, sans clé d'API) et bouton « Itinéraire ».
/// Sans coordonnées (`position`), seule la ligne d'adresse et le bouton sont affichés :
/// l'itinéraire cherche alors le nom et l'adresse.
class EstablishmentMap extends StatelessWidget {
  const EstablishmentMap({super.key, required this.establishment});

  final Establishment establishment;

  Future<void> _directions(BuildContext context) async {
    final t = AppText.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(establishment.itineraireUri, mode: LaunchMode.externalApplication)
        .catchError((_) => false);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(t.errOpenMaps)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final e = establishment;
    final lat = e.latitude, lng = e.longitude;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lat != null && lng != null)
          Semantics(
            label: t.mapOf(e.nom),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 170,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(lat, lng),
                    initialZoom: 16,
                    // Carte fixe : la page reste facile à faire défiler ; « Itinéraire » ouvre une vraie carte.
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.qless',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(lat, lng),
                          width: 40,
                          height: 40,
                          alignment: Alignment.topCenter,
                          child: const Icon(Icons.location_on, size: 40, color: AppColors.danger),
                        ),
                      ],
                    ),
                    // Mention obligatoire des tuiles OpenStreetMap.
                    Align(
                      alignment: AlignmentDirectional.bottomEnd,
                      child: GestureDetector(
                        onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                        child: Container(
                          color: Colors.white.withValues(alpha: 0.85),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: const Text('© OpenStreetMap contributors',
                              style: TextStyle(fontSize: 10, color: AppColors.ink)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            const ExcludeSemantics(child: Icon(Icons.place_outlined, size: 18, color: AppColors.muted)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(e.adresse, style: const TextStyle(color: AppColors.ink, fontSize: 13)),
            ),
            TextButton.icon(
              onPressed: () => _directions(context),
              icon: const Icon(Icons.directions, size: 18),
              label: Text(t.directions),
            ),
          ],
        ),
      ],
    );
  }
}
