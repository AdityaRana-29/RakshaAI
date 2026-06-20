import 'package:geolocator/geolocator.dart';
import '../services/route_service.dart';
import 'package:flutter/material.dart';

class SafeRouteScreen extends StatefulWidget {
  const SafeRouteScreen({super.key});

  @override
  State<SafeRouteScreen> createState() => _SafeRouteScreenState();
}

class _SafeRouteScreenState extends State<SafeRouteScreen> {
  final TextEditingController destinationController = TextEditingController();

  String result = "";
  String safetyLevel = "";
  Color safetyColor = Colors.grey;
  double safetyScore = 0;

  Future<void> checkRoute() async {
    String destination = destinationController.text.trim();

    if (destination.isEmpty) return;

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    final data = await RouteService.getRoutes(
      position.latitude,
      position.longitude,
      destination,
    );

    if (data["routes"] == null || data["routes"].isEmpty) {
      setState(() {
        result = "No routes found";
      });

      return;
    }

    int routeCount = data["routes"].length;

    int score = 100;

    if (routeCount >= 3) {
      score += 10;
    }

    if (routeCount == 1) {
      score -= 20;
    }

    int hour = DateTime.now().hour;

    if (hour > 20 || hour < 6) {
      score -= 25;
    }

    if (score > 100) score = 100;
    if (score < 0) score = 0;

    safetyScore = score.toDouble();

    if (score >= 80) {
      safetyLevel = "SAFE ROUTE";
      safetyColor = Colors.green;
    } else if (score >= 50) {
      safetyLevel = "MODERATE RISK";
      safetyColor = Colors.orange;
    } else {
      safetyLevel = "HIGH RISK";
      safetyColor = Colors.red;
    }

    setState(() {
      result =
          "Routes Found: $routeCount\n\n"
          "Safety Score: ${safetyScore.toInt()}/100\n\n"
          "Safer routes available nearby.";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Safe Route"),
        backgroundColor: Colors.pink,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: destinationController,
              decoration: const InputDecoration(labelText: "Destination"),
            ),
            const SizedBox(height: 20),

            if (safetyLevel.isNotEmpty)
              Card(
                color: safetyColor.withOpacity(0.15),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.shield, color: safetyColor),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            safetyLevel,
                            style: TextStyle(
                              color: safetyColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            "Score: ${safetyScore.toInt()}/100",
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: checkRoute,
              child: const Text("Check Route"),
            ),

            const SizedBox(height: 20),

            Text(result, style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }
}
