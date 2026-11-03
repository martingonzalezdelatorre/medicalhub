import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Punto señalado en el mapa.
class MarcaMapa {
  const MarcaMapa({required this.posicion, required this.etiqueta, required this.color, this.icono = Icons.location_on});
  final LatLng posicion;
  final String etiqueta;
  final Color color;
  final IconData icono;
}

/// Mapa (OpenStreetMap) con marcas y, opcionalmente, el círculo de la geovalla de un centro.
/// Con [alPulsar] el mapa es interactivo para elegir un punto (alta de centro).
class MapaUbicaciones extends StatelessWidget {
  const MapaUbicaciones({
    super.key,
    this.marcas = const [],
    this.centroGeovalla,
    this.radioMetros,
    this.alPulsar,
    this.alto = 280,
  });

  final List<MarcaMapa> marcas;
  final LatLng? centroGeovalla;
  final int? radioMetros;
  final void Function(LatLng punto)? alPulsar;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final puntos = [?centroGeovalla, for (final m in marcas) m.posicion];
    final camara = puntos.length > 1
        ? CameraFit.coordinates(coordinates: puntos, padding: const EdgeInsets.all(48), maxZoom: 17)
        : null;
    return SizedBox(
      height: alto,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: puntos.isEmpty ? const LatLng(40.4168, -3.7038) : puntos.first,
            initialZoom: puntos.isEmpty ? 5 : 16,
            initialCameraFit: camara,
            onTap: alPulsar == null ? null : (_, p) => alPulsar!(p),
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.medicalhub.app'),
            if (centroGeovalla != null && radioMetros != null)
              CircleLayer(circles: [
                CircleMarker(
                  point: centroGeovalla!,
                  radius: radioMetros!.toDouble(),
                  useRadiusInMeter: true,
                  color: Colors.blue.withAlpha(40),
                  borderColor: Colors.blue,
                  borderStrokeWidth: 2,
                ),
              ]),
            MarkerLayer(markers: [
              if (centroGeovalla != null)
                Marker(point: centroGeovalla!, width: 36, height: 36, child: const Icon(Icons.local_hospital, color: Colors.blue, size: 28)),
              for (final m in marcas)
                Marker(
                  point: m.posicion,
                  width: 40,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: Tooltip(message: m.etiqueta, child: Icon(m.icono, color: m.color, size: 36)),
                ),
            ]),
            const RichAttributionWidget(attributions: [TextSourceAttribution('© colaboradores de OpenStreetMap')]),
          ],
        ),
      ),
    );
  }
}
