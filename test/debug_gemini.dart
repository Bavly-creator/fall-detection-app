import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';

void main() async {
  final file = File('dart_define.local.json');
  if (!await file.exists()) {
    print('Error: dart_define.local.json not found');
    return;
  }

  final config = json.decode(await file.readAsString());
  final apiKey = config['GEMINI_API_KEY'];
  final modelName = config['AI_MODEL'];

  print('Testing Configuration:');
  print('• Model: $modelName');
  print(
    '• API Key: ${apiKey.substring(0, 4)}...${apiKey.substring(apiKey.length - 4)}',
  );

  final model = GenerativeModel(model: modelName, apiKey: apiKey);

  try {
    final response = await model.generateContent([Content.text('Hi')]);
    print('\n✅ SUCCESS! Response: ${response.text}');
  } catch (e) {
    print('\n❌ FAILED: $e');
    if (e.toString().contains('not found')) {
      print(
        '\nHINT: The model name "$modelName" is not recognized. Try "gemini-flash-latest" instead.',
      );
    }
  }
}
