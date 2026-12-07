import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class EcranChoisirPoint extends StatefulWidget {
  final String titre;
  final LatLng? initial;
  const EcranChoisirPoint({super.key, required this.titre, this.initial});

  @override
  State<EcranChoisirPoint> createState() => _EcranChoisirPointState();
}

class _EcranChoisirPointState extends State<EcranChoisirPoint> {
  static const _dakar = LatLng(14.7167, -17.4677);
  LatLng? _point;

  @override
  void initState() {
    super.initState();
    _point = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    const bleuNuit = Color(0xFF1E3A5F);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bleuNuit,
        foregroundColor: Colors.white,
        title: Text(widget.titre),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _point ?? _dakar,
              initialZoom: 12,
              onTap: (_, p) => setState(() => _point = p),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.campus_car',
              ),
              if (_point != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _point!,
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: const Icon(Icons.location_on,
                          color: Color(0xFFB42318), size: 40),
                    ),
                  ],
                ),
            ],
          ),
          const Positioned(
            left: 8,
            bottom: 80,
            child: Text('© OpenStreetMap',
                style: TextStyle(fontSize: 11, color: Colors.black54)),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: ElevatedButton(
              onPressed: _point == null
                  ? null
                  : () => Navigator.pop(context, _point),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(_point == null
                  ? 'Touche la carte pour choisir'
                  : 'Valider ce point'),
            ),
          ),
        ],
      ),
    );
  }
}