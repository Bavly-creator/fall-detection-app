import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  const apiKey = String.fromEnvironment('OPENAI_API_KEY');

  if (apiKey.isEmpty) {
    print('Missing OPENAI_API_KEY. Use --dart-define=OPENAI_API_KEY=...');
    return;
  }

  print('Testing OpenAI Connectivity...');

  try {
    final response = await http
        .post(
          Uri.parse('https://api.openai.com/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: json.encode({
            'model': 'gpt-4o-mini',
            'messages': [
              {
                'role': 'user',
                'content':
                    'Please say "OpenAI is connected and ready for SmartBrace!"',
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print('✅ SUCCESS! Response: ${data['choices'][0]['message']['content']}');
    } else {
      print('❌ FAILED: ${response.statusCode} - ${response.body}');
    }
  } catch (e) {
    print('❌ ERROR: $e');
  }
}
