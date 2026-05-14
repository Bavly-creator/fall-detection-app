import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  const apiKey = 'AIzaSyAxBar5U0rCgRzTBOXn3xO5qX5fb9ZB4C4';

  final models = [
    'gemini-1.5-flash-latest',
    'gemini-flash-latest',
    'gemini-1.5-flash',
  ];

  for (final m in models) {
    print('Testing model: $m');
    final model = GenerativeModel(model: m, apiKey: apiKey);
    try {
      final response = await model.generateContent([Content.text('hi')]);
      print('✅ SUCCESS with $m: ${response.text}');
      break;
    } catch (e) {
      print('❌ FAILED with $m: $e');
    }
  }
}
