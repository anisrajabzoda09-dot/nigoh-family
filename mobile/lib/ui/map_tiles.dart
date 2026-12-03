// Файл: қабати харитаи воқеии OpenStreetMap барои ҳамаи экранҳои NIGOH.

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Танҳо барои сабти клипҳо: папкаи tile-ҳои пешакӣ зеркашидаи OSM ({z}/{x}/{y}.png).
String? debugLocalTilesDir;

/// Харитаи воқеии OpenStreetMap.
Widget osmTileLayer() {
  final local = debugLocalTilesDir;
  if (local != null) {
    return TileLayer(
      urlTemplate: '$local/{z}/{x}/{y}.png',
      tileProvider: FileTileProvider(),
      userAgentPackageName: 'tj.nigoh.nigoh_family_parent',
    );
  }
  return TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'tj.nigoh.nigoh_family_parent',
  );
}
