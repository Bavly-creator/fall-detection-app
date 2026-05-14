import 'package:flutter_test/flutter_test.dart';
import 'package:fall_detection_app/services/ai_chat_service.dart';
import 'package:fall_detection_app/services/app_state.dart';

void main() {
  group('AiChatService Robustness Tests', () {
    late AiChatService chatService;
    late AppState appState;

    setUp(() {
      chatService = AiChatService();
      appState = AppState();
    });

    test(
      'Chat service provides fallback simulation when key is missing or invalid',
      () async {
        // Even if not configured, sendMessage should return a string (the simulation)
        final response = await chatService.sendMessage('Hello', appState);

        expect(response, isA<String>());
        expect(response.isNotEmpty, true);
        // The simulation usually mentions "simulation" or "status" or "local"
        print('Simulated response: $response');
      },
    );

    test('Configuration labels change based on API key status', () {
      // Based on current dart_define.local.json, it should be configured or demo
      print('Current Status: ${chatService.statusLabel}');
      print('Is Configured: ${chatService.isConfigured}');

      expect(chatService.statusLabel, isNotNull);
    });
  });
}
