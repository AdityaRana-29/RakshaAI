import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GuardianTrackingScreen extends StatefulWidget {
  const GuardianTrackingScreen({super.key});

  @override
  State<GuardianTrackingScreen> createState() =>
      _GuardianTrackingScreenState();
}

class _GuardianTrackingScreenState
    extends State<GuardianTrackingScreen> {

  GoogleMapController? mapController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live Guardian Tracking"),
        backgroundColor: Colors.pink,
      ),

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection("live_tracking")
            .doc("test_user")
            .snapshots(),

        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final data =
              snapshot.data!.data() as Map<String, dynamic>;

          LatLng userLocation = LatLng(
            data["latitude"],
            data["longitude"],
          );

          mapController?.animateCamera(
            CameraUpdate.newLatLng(userLocation),
          );

          return GoogleMap(
            initialCameraPosition: CameraPosition(
              target: userLocation,
              zoom: 17,
            ),

            onMapCreated: (controller) {
              mapController = controller;
            },

            markers: {
              Marker(
                markerId: const MarkerId("user"),
                position: userLocation,
                infoWindow: const InfoWindow(
                  title: "RakshaAI User",
                ),
              ),
            },
          );
        },
      ),
    );
  }
}