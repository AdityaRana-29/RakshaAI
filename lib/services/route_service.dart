import 'dart:convert';
import 'package:http/http.dart' as http;

class RouteService {
  static const String apiKey = "AIzaSyBvYdS97OSGxob1tqQzdr7hrLcvbxXnGz4";

  static Future<Map<String, dynamic>> getRoutes(
    double originLat,
    double originLng,
    String destination,
  ) async {
    final url =
        "https://maps.googleapis.com/maps/api/directions/json"
        "?origin=$originLat,$originLng"
        "&destination=${Uri.encodeComponent(destination)}"
        "&alternatives=true"
        "&key=$apiKey";

    final response = await http.get(Uri.parse(url));
    print(response.body);
    return jsonDecode(response.body);
  }
}
