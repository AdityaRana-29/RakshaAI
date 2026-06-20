import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  static const String apiKey =
      "";

  static final model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: apiKey,
  );

  static Future<String> sendMessage(String message) async {
    try {
      final response = await model.generateContent([Content.text(message)]);

      return response.text ?? "No response";
    } catch (e, stackTrace) {
      print("GEMINI ERROR: $e");
      print(stackTrace);

      return "ERROR: $e";
    }
  }
}
