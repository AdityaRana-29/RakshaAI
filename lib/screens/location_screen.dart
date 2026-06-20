import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  StreamSubscription<Position>? positionStream;

  String latitude = "Waiting...";
  String longitude = "Waiting...";
  String accuracy = "Waiting...";
  String speed = "Waiting...";
  String mapLink = "Waiting...";

  bool isTracking = false;
  GoogleMapController? mapController;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  LatLng currentPosition = const LatLng(22.3072, 73.1812);

  @override
  void initState() {
    super.initState();

    startTracking();
  }

  Future<void> startTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    // CHECK GPS
    serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enable GPS")));
      return;
    }

    // CHECK PERMISSION
    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location permission denied forever")),
      );
      return;
    }

    setState(() {
      isTracking = true;
    });

    // LIVE TRACKING
    positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 1,
          ),
        ).listen((Position position) {
          print("LIVE LOCATION UPDATED");

          setState(() {
            currentPosition = LatLng(position.latitude, position.longitude);
            firestore.collection("live_tracking").doc("test_user").set({
              "latitude": position.latitude,
              "longitude": position.longitude,
              "timestamp": DateTime.now().toString(),
            });

            mapController?.animateCamera(
              CameraUpdate.newLatLng(currentPosition),
            );

            latitude = position.latitude.toString();
            longitude = position.longitude.toString();
            accuracy = position.accuracy.toStringAsFixed(2);
            speed = position.speed.toStringAsFixed(2);

            mapLink =
                "https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}";
          });

          print(latitude);
          print(longitude);
        });
  }

  Future<void> openMap() async {
    Uri uri = Uri.parse(mapLink);

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget buildCard(String title, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),

      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.pink.shade100,
            child: Icon(icon, color: Colors.pink),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 5),

                SelectableText(value, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live Tracking"),
        backgroundColor: Colors.pink,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: isTracking
                      ? Colors.green.shade100
                      : Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),

                child: Column(
                  children: [
                    Icon(
                      isTracking ? Icons.gps_fixed : Icons.location_disabled,
                      size: 70,
                      color: isTracking ? Colors.green : Colors.orange,
                    ),

                    const SizedBox(height: 10),

                    Text(
                      isTracking
                          ? "Real-Time Tracking Active"
                          : "Waiting For GPS",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                height: 250,
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: currentPosition,
                    zoom: 16,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  onMapCreated: (controller) {
                    mapController = controller;
                  },
                  markers: {
                    Marker(
                      markerId: const MarkerId("me"),
                      position: currentPosition,
                    ),
                  },
                ),
              ),

              const SizedBox(height: 20),

              buildCard("Latitude", latitude, Icons.my_location),

              buildCard("Longitude", longitude, Icons.location_on),

              buildCard("Accuracy", "$accuracy meters", Icons.gps_fixed),

              buildCard("Speed", "$speed m/s", Icons.speed),

              buildCard("Google Maps Link", mapLink, Icons.map),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 55,

                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),

                  onPressed: () async {
                    await openMap();
                  },

                  icon: const Icon(Icons.map),

                  label: const Text(
                    "Open In Google Maps",
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
