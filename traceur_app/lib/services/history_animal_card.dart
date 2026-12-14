import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:traceur_app/animaux_api.dart';

import '../app_theme.dart';

class HistoryAnimalCard extends StatelessWidget {
  const HistoryAnimalCard({
    super.key,
    required this.animalId,
    required this.subtitle,
    required this.onTap,
    this.photoDisponible = false,
    this.photoVersion,
  });

  static const _forest = Color(0xFF145A3A);
  static const _green = Color(0xFF16845A);
  static const _secondary = Color(0xFF718096);
  static const _mint = Color(0xFFD9F3EB);
  static const _border = Color(0xFFE2ECE6);

  final String animalId;
  final String subtitle;
  final VoidCallback onTap;
  final bool photoDisponible;
  final String? photoVersion;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(22);

    return Semantics(
      button: true,
      label: '$animalId. $subtitle',
      child: Material(
        color: sombre ? palette.surface : Colors.white,
        elevation: 1,
        shadowColor: const Color(0x14145A3A),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: sombre ? palette.border : _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: photoDisponible
                        ? _PhotoCarteHistorique(
                            animalId: animalId,
                            version: photoVersion,
                          )
                        : _placeholder(context),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        animalId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: sombre ? palette.textPrimary : _forest,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: sombre ? palette.textSecondary : _secondary,
                          fontSize: 12,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: sombre ? palette.surfaceSecondary : _mint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: sombre ? palette.primary : _green,
                    size: 19,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: sombre ? palette.surfaceSecondary : _mint,
      alignment: Alignment.center,
      child: Icon(
        Icons.pets_rounded,
        color: sombre ? palette.primary : _green,
        size: 23,
      ),
    );
  }
}

class _PhotoCarteHistorique extends StatefulWidget {
  const _PhotoCarteHistorique({required this.animalId, required this.version});

  final String animalId;
  final String? version;

  @override
  State<_PhotoCarteHistorique> createState() => _PhotoCarteHistoriqueState();
}

class _PhotoCarteHistoriqueState extends State<_PhotoCarteHistorique> {
  late Future<Uint8List?> _photo;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void didUpdateWidget(covariant _PhotoCarteHistorique oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animalId != widget.animalId ||
        oldWidget.version != widget.version) {
      _charger();
    }
  }

  void _charger() {
    _photo = AnimauxApi.chargerPhoto(widget.animalId, version: widget.version);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) {
      final contenu = snapshot.data;
      if (contenu == null) {
        return Container(
          color: HistoryAnimalCard._mint,
          alignment: Alignment.center,
          child: const Icon(
            Icons.pets_rounded,
            color: HistoryAnimalCard._green,
            size: 23,
          ),
        );
      }
      return Image.memory(
        contenu,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: HistoryAnimalCard._mint,
          alignment: Alignment.center,
          child: const Icon(
            Icons.pets_rounded,
            color: HistoryAnimalCard._green,
            size: 23,
          ),
        ),
      );
    },
  );
}
