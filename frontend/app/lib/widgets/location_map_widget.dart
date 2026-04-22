import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Interactive map widget using Flutter Map (OpenStreetMap)
/// Shows user location with a draggable marker
class LocationMapWidget extends StatefulWidget {
  final LatLng initialLocation;
  final ValueChanged<LatLng> onLocationChanged;
  final double height;
  final String? address;

  const LocationMapWidget({
    Key? key,
    required this.initialLocation,
    required this.onLocationChanged,
    this.height = 250,
    this.address,
  }) : super(key: key);

  @override
  State<LocationMapWidget> createState() => _LocationMapWidgetState();
}

class _LocationMapWidgetState extends State<LocationMapWidget> {
  late MapController mapController;
  late LatLng markerLocation;

  @override
  void initState() {
    super.initState();
    markerLocation = widget.initialLocation;
    mapController = MapController();
  }

  void _moveToCurrentLocation() {
    mapController.move(markerLocation, 15);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Map
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD7D9DC)),
          ),
          clipBehavior: Clip.antiAlias,
          child: FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: markerLocation,
              initialZoom: 15,
              onTap: (tapPosition, point) {
                setState(() {
                  markerLocation = point;
                });
                widget.onLocationChanged(point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'app.disastercrisis',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: markerLocation,
                    width: 50,
                    height: 50,
                    child: GestureDetector(
                      onTap: _moveToCurrentLocation,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.location_on,
                            color: Colors.red,
                            size: 40,
                            shadows: [
                              Shadow(
                                color: Colors.black.withAlpha(100),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Centered crosshair
        Center(
          child: Pointer.upward(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.blueAccent,
                  width: 2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blueAccent,
                  ),
                ),
              ),
            ),
          ),
        ),
        // Address label at top
        if (widget.address != null)
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(50),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Text(
                widget.address!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        // Current location button
        Positioned(
          bottom: 8,
          right: 8,
          child: FloatingActionButton.small(
            onPressed: _moveToCurrentLocation,
            backgroundColor: Colors.white,
            foregroundColor: Colors.blue,
            elevation: 4,
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }
}

