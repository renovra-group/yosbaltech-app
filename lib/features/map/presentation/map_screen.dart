import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.location});

  final MapLocationArgs? location;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class MapLocationArgs {
  const MapLocationArgs({
    required this.latitude,
    required this.longitude,
    this.title,
    this.subtitle,
  });

  final double latitude;
  final double longitude;
  final String? title;
  final String? subtitle;
}

class _MapScreenState extends ConsumerState<MapScreen> {
  // Posición inicial por defecto (Bogotá); ajustar según el caso de uso.
  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(4.7110, -74.0721),
    zoom: 12,
  );

  GoogleMapController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final target = location == null
        ? _initialCamera.target
        : LatLng(location.latitude, location.longitude);
    final markers = location == null
        ? const <Marker>{}
        : {
            Marker(
              markerId: const MarkerId('contract-location'),
              position: target,
              infoWindow: InfoWindow(
                title: location.title,
                snippet: location.subtitle,
              ),
            ),
          };

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa')),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: target, zoom: 15),
        onMapCreated: (controller) => _controller = controller,
        myLocationButtonEnabled: false,
        markers: markers,
      ),
    );
  }
}
