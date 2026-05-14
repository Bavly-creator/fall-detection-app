import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'app_state.dart';
import 'medical_analysis_service.dart';

const String _defaultGeminiModel = 'gemini-1.5-flash-latest';
const int _maxReplyChars = 2000;
const List<String> _fallbackGeminiModels = <String>[
  'gemini-1.5-flash-latest',
  'gemini-1.5-flash',
  'gemini-flash-latest',
  'gemini-1.5-pro-latest',
  'gemini-1.5-pro',
  'gemini-2.0-flash-exp',
];

class AiChatService {
  late final String _apiKey;
  late final String _modelName;
  GenerativeModel? _model;
  ChatSession? _chatSession;
  final List<Map<String, String>> _openAiHistory = [];

  AiChatService() {
    // Try to read from environment first (favored for security), fallback to placeholders
    _apiKey = const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
    _modelName = const String.fromEnvironment(
      'AI_MODEL',
      defaultValue: _defaultGeminiModel,
    );

    if (isConfigured) {
      _model = _buildModel(_modelName);
    }
  }

  bool get _looksLikePlaceholder =>
      _apiKey == 'YOUR_GEMINI_API_KEY_HERE' ||
      _apiKey == 'YOUR_GEMINI_API_KEY' ||
      _apiKey == 'YOUR_API_KEY';

  bool get _looksLikeOpenAiKey => _apiKey.startsWith('sk-');

  bool get isConfigured =>
      _apiKey.isNotEmpty &&
      !_looksLikePlaceholder &&
      !_looksLikeOpenAiKey &&
      !isDemoMode;

  bool get isDemoMode => _apiKey == 'DEMO';

  String get statusLabel {
    if (isDemoMode) return 'AI Simulation (No Key)';
    if (_looksLikeOpenAiKey) return 'OpenAI active';
    if (!isConfigured) return 'Offline mode';
    return 'Gemini AI active';
  }

  String? get configurationHint {
    if (isConfigured || isDemoMode) return null;
    if (_looksLikeOpenAiKey) {
      return 'Set a Gemini key (not an OpenAI key) in GEMINI_API_KEY.';
    }
    if (_looksLikePlaceholder || _apiKey.trim().isEmpty) {
      return 'Run/build with --dart-define-from-file=dart_define.local.json';
    }
    return 'Check GEMINI_API_KEY and relaunch the app.';
  }

  GenerativeModel _buildModel(String name) {
    return GenerativeModel(
      model: name,
      apiKey: _apiKey,
      systemInstruction: Content.system(_systemPrompt),
      generationConfig: GenerationConfig(
        temperature: 0.6,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 800,
      ),
    );
  }

  static const String _systemPrompt = '''
You are "SmartBrace AI", an advanced, deep-learning based medical & safety assistant embedded in a Fall Detection app.
Your objective is to help caregivers and patients understand sensor data, recognize health risks, and troubleshoot the hardware.

CONTEXTUAL AWARENESS:
The app uses an ESP32-C3 wearable with MPU6050 (motion) and MAX30102 (heart/SpO2).
You will be provided with real-time "Sensor Data Context" and a "Medical Analysis Report".

YOUR CAPABILITIES:
1. SENSOR ANALYSIS: Explain what current Heart Rate, SpO2, and Accel readings mean.
2. RISK ASSESSMENT: Interpret the Medical Analysis Report (Low/Moderate/High risk).
3. TROUBLESHOOTING: Help with Bluetooth connectivity or sensor placement issues.
4. GENERAL HEALTH: Discuss geriatric care, fall prevention, and post-fall safety.

CRITICAL RULES:
- If a fall was recently detected, prioritize calm, step-by-step safety guidance.
- Be empathetic, professional, and clear. Avoid overly technical jargon unless asked.
- Keep responses concise but information-rich.
''';

  static const String _responseStylePrompt =
      'RESPONSE STYLE: Keep the reply short and natural. '
      'Use 1-3 short sentences. No long lists unless user explicitly asks.';

  String _shortenReply(String text) {
    final normalized = text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    if (normalized.length <= _maxReplyChars) return normalized;

    var boundary = -1;
    final limit = _maxReplyChars.clamp(0, normalized.length);
    for (var i = 120; i < limit; i++) {
      final c = normalized.codeUnitAt(i);
      if (c == 10 || c == 46 || c == 33 || c == 63) {
        boundary = i + 1;
      }
    }

    if (boundary <= 0) boundary = limit;
    final clipped = normalized.substring(0, boundary).trimRight();
    if (clipped.endsWith('.') ||
        clipped.endsWith('!') ||
        clipped.endsWith('?')) {
      return clipped;
    }
    return '$clipped...';
  }

  /// Build a context string combining raw sensor data and deep medical analysis.
  String _buildRichContext(AppState state) {
    final parts = <String>[];

    // Part 1: Raw Sensor State
    parts.add('--- RAW SENSOR DATA ---');
    if (state.isBleConnected) {
      parts.add('Device: Connected (${state.bleDeviceName})');
      parts.add('Heart Rate: ${state.heartRate.toStringAsFixed(0)} BPM');
      parts.add(
        'SpO2: ${state.spo2 > 0 ? "${state.spo2.toStringAsFixed(1)}%" : "Unknown"}',
      );
      parts.add('Tilt: ${state.tiltAngle.toStringAsFixed(1)} deg');
      parts.add('Accel: ${state.accelMag.toStringAsFixed(2)}g');
      parts.add('Battery: ${state.batteryLevel.toStringAsFixed(0)}%');
    } else {
      parts.add('Device: Disconnected');
    }

    // Part 2: Deep Medical Analysis (The "AI" part)
    parts.add('\n--- MEDICAL ANALYSIS REPORT ---');
    final analysis = MedicalAnalysisService.generateMedicalReport();
    final risk = analysis['risk_assessment'] as RiskAssessment;

    parts.add(
      'Risk Level: ${risk.riskLevel} (Score: ${risk.overallRiskScore}/100)',
    );
    if (risk.riskFactors.isNotEmpty) {
      parts.add('Risk Factors: ${risk.riskFactors.join(", ")}');
    }

    final trends = analysis['trends'] as Map<String, TrendAnalysis>;
    parts.add('HR Trend: ${trends['heart_rate']?.trendDirection ?? "Stable"}');
    parts.add(
      'SpO2 Trend: ${trends['oxygen_saturation']?.trendDirection ?? "Stable"}',
    );

    final correlations = analysis['correlations'] as List<Correlation>;
    if (correlations.isNotEmpty) {
      parts.add(
        'Correlations Found: ${correlations.map((c) => "${c.cause} -> ${c.result}").join("; ")}',
      );
    }

    return parts.join('\n');
  }

  /// Send a user message to Gemini (or simulated engine).
  Future<String> sendMessage(String userMessage, AppState state) async {
    if (isDemoMode) {
      return _generateSimulatedResponse(userMessage, state);
    }

    if (_looksLikeOpenAiKey) {
      return _sendOpenAiMessage(userMessage, state);
    }

    if (userMessage.toLowerCase().trim() == 'debug' ||
        userMessage.toLowerCase().trim() == 'status' ||
        userMessage.toLowerCase().trim() == 'system') {
      return 'SYSTEM DIAGNOSTIC:\n'
          '• Status: $statusLabel\n'
          '• Model: $_modelName\n'
          '• API Key: ${_apiKey.length > 8 ? "${_apiKey.substring(0, 4)}...${_apiKey.substring(_apiKey.length - 4)}" : "Missing/Short"}\n'
          '• Configured: $isConfigured\n'
          '• Mode: ${isDemoMode ? "Demo" : "Production"}';
    }

    if (!isConfigured) {
      return _offlineFactResponse(userMessage, state);
    }

    try {
      _model ??= _buildModel(_modelName);

      // Initialize chat session if it doesn't exist
      _chatSession ??= _model!.startChat(
        history: [
          Content.model([
            TextPart('Understood. I am SmartBrace AI, ready to assist.'),
          ]),
        ],
      );

      final context = _buildRichContext(state);
      final fullPrompt =
          '''
[CURRENT DATA CONTEXT]
$context

[USER QUESTION]
$userMessage

    [$_responseStylePrompt]
''';

      final response = await _chatSession!
          .sendMessage(Content.text(fullPrompt))
          .timeout(const Duration(seconds: 25));
      final text = response.text;

      if (text == null || text.isEmpty) {
        return 'I received an empty response. Please try again.';
      }

      return _shortenReply(text);
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
      debugPrint('Gemini request failed: $e');

      // Reset session after transport/model errors to avoid sticky broken state.
      _chatSession = null;

      if (_isAuthError(e)) {
        return 'Cloud AI Authentication failed. Your API key might be invalid, restricted, or expired. '
            'Check your GEMINI_API_KEY in dart_define.local.json.';
      }

      if (_isTransientAiError(e)) {
        final retry = await _retryTransientError(userMessage, state);
        if (retry != null) return retry;
      }

      if (_isLikelyModelNameError(e)) {
        final retry = await _retryWithFallbackModel(userMessage, state);
        if (retry != null) return retry;
      }

      final fallback = await _generateSimulatedResponse(
        userMessage,
        state,
        error: errorStr,
      );
      return fallback;
    }
  }

  bool _isAuthError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('401') ||
        msg.contains('403') ||
        msg.contains('unauthorized') ||
        msg.contains('forbidden') ||
        msg.contains('invalid api key') ||
        msg.contains('api_key_invalid');
  }

  bool _isLikelyModelNameError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('404') ||
        msg.contains('not found') ||
        msg.contains('unsupported model') ||
        msg.contains('invalid model') ||
        msg.contains('400'); // Often 400 is returned for invalid model names
  }

  bool _isTransientAiError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('503') ||
        msg.contains('429') ||
        msg.contains('unavailable') ||
        msg.contains('high demand') ||
        msg.contains('rate limit') ||
        msg.contains('resource exhausted') ||
        msg.contains('deadline exceeded') ||
        msg.contains('timeout') ||
        msg.contains('socket') ||
        msg.contains('network') ||
        msg.contains('connection');
  }

  Future<String?> _retryTransientError(
    String userMessage,
    AppState state,
  ) async {
    final candidateModels = <String>[
      _modelName,
      ..._fallbackGeminiModels.where((m) => m != _modelName),
    ];

    for (final model in candidateModels) {
      for (final delayMs in const <int>[600, 1400]) {
        try {
          _model = _buildModel(model);
          _chatSession = _model!.startChat(
            history: [
              Content.model([
                TextPart('Understood. I am SmartBrace AI, ready to assist.'),
              ]),
            ],
          );

          final context = _buildRichContext(state);
          final fullPrompt =
              '''
[CURRENT DATA CONTEXT]
$context

[USER QUESTION]
$userMessage

      [$_responseStylePrompt]
''';

          final response = await _chatSession!
              .sendMessage(Content.text(fullPrompt))
              .timeout(const Duration(seconds: 20));
          final text = response.text;
          if (text != null && text.isNotEmpty) {
            return _shortenReply(text);
          }
        } catch (e) {
          if (!_isTransientAiError(e) && !_isLikelyModelNameError(e)) {
            break;
          }
          await Future.delayed(Duration(milliseconds: delayMs));
        }
      }
    }
    return null;
  }

  Future<String?> _retryWithFallbackModel(
    String userMessage,
    AppState state,
  ) async {
    for (final model in _fallbackGeminiModels) {
      if (model == _modelName) continue;
      try {
        _model = _buildModel(model);
        _chatSession = _model!.startChat(
          history: [
            Content.model([
              TextPart('Understood. I am SmartBrace AI, ready to assist.'),
            ]),
          ],
        );

        final context = _buildRichContext(state);
        final fullPrompt =
            '''
[CURRENT DATA CONTEXT]
$context

[USER QUESTION]
$userMessage

    [$_responseStylePrompt]
''';

        final response = await _chatSession!
            .sendMessage(Content.text(fullPrompt))
            .timeout(const Duration(seconds: 20));
        final text = response.text;
        if (text != null && text.isNotEmpty) {
          return _shortenReply(text);
        }
      } catch (_) {
        // Try the next known-good model.
      }
    }
    return null;
  }

  bool _containsAny(String text, List<String> words) {
    for (final w in words) {
      if (text.contains(w)) return true;
    }
    return false;
  }

  String _pickVariant(String seed, List<String> options) {
    if (options.isEmpty) return '';
    final codeUnits = seed.codeUnits;
    var sum = 0;
    for (final c in codeUnits) {
      sum += c;
    }
    return options[sum % options.length];
  }

  String _riskAdvice(RiskAssessment risk) {
    if (risk.riskLevel == 'CRITICAL' || risk.overallRiskScore >= 70) {
      return 'Stay seated, keep movement minimal, and ask your caregiver to check in.';
    }
    if (risk.riskLevel == 'HIGH' || risk.overallRiskScore >= 40) {
      return 'Move slowly, avoid stairs for now, and keep monitoring active.';
    }
    if (risk.riskLevel == 'MODERATE' || risk.overallRiskScore >= 20) {
      return 'You look mostly stable. Keep the sensor snug and continue normal caution.';
    }
    return 'You look stable right now. Keep regular activity and periodic checks.';
  }

  String _deviceSummary(AppState state) {
    if (!state.isBleConnected) {
      return 'Device is disconnected, so readings may be limited.';
    }
    final name = state.bleDeviceName?.trim().isNotEmpty == true
        ? state.bleDeviceName
        : 'wearable';
    return 'Device $name is connected and streaming.';
  }

  String _sensorFreshness(AppState state) {
    final last = state.lastSensorUpdate;
    if (last == null) return 'I do not have a recent sensor snapshot yet.';
    final age = DateTime.now().difference(last).inSeconds;
    if (age < 10) return 'Sensor data is live.';
    if (age < 60) return 'Sensor data is recent.';
    return 'Sensor data may be stale (${age}s old).';
  }

  String _metricSnapshot({
    required String hr,
    required String spo2,
    required String tilt,
    required String accel,
    required String battery,
  }) {
    return 'HR $hr bpm, SpO2 $spo2%, tilt $tilt deg, accel $accel g, battery $battery%.';
  }

  /// Generates a state-aware smart response without calling an external API.
  Future<String> _generateSimulatedResponse(
    String userMessage,
    AppState state, {
    String? error,
  }) async {
    // Brief delay so simulation feels responsive but natural.
    await Future.delayed(const Duration(milliseconds: 700));

    final q = userMessage.toLowerCase();
    final analysis = MedicalAnalysisService.generateMedicalReport();
    final risk = analysis['risk_assessment'] as RiskAssessment;
    final hr = state.heartRate.toStringAsFixed(0);
    final spo2 = state.spo2.toStringAsFixed(1);
    final accel = state.accelMag.toStringAsFixed(2);
    final tilt = state.tiltAngle.toStringAsFixed(1);
    final battery = state.batteryLevel.toStringAsFixed(0);

    final usingConfiguredKey = isConfigured;
    String intro;
    if (usingConfiguredKey) {
      final base = _pickVariant(q, [
        'Cloud AI is busy, but I can still give a reliable local read.',
        'I am using local analysis while cloud AI reconnects.',
      ]);
      // If we have an error, append a subtle hint for developers/users
      intro = error != null ? '$base (Note: $error)' : base;
    } else {
      intro = _pickVariant(q, [
        'You are in simulation mode, and I am using live app data.',
        'Running simulation mode now, based on your current readings.',
      ]);
    }

    final statusIntent = _containsAny(q, [
      'status',
      'health',
      'report',
      'analyze',
      'analysis',
      'how am i',
      'now',
    ]);
    final fallIntent = _containsAny(q, [
      'fall',
      'faint',
      'dizzy',
      'safe',
      'safety',
      'trip',
    ]);
    final vitalsIntent = _containsAny(q, [
      'spo2',
      'oxygen',
      'hr',
      'heart',
      'pulse',
      'vitals',
    ]);
    final deviceIntent = _containsAny(q, [
      'device',
      'bluetooth',
      'ble',
      'connect',
      'pair',
      'connection',
    ]);
    final batteryIntent = _containsAny(q, ['battery', 'charge', 'power']);
    final greetingIntent = _containsAny(q, [
      'hi',
      'hello',
      'hey',
      'good morning',
      'good evening',
    ]);
    final thanksIntent = _containsAny(q, [
      'thanks',
      'thank you',
      'thx',
      'appreciate',
    ]);
    final helpIntent = _containsAny(q, ['help', 'what can you do', 'commands']);

    if (greetingIntent) {
      return _shortenReply(
        '$intro Hi. ${_deviceSummary(state)} ${_sensorFreshness(state)} '
        'You can ask for status, vitals, battery, connection, or fall safety.',
      );
    }

    if (thanksIntent) {
      return _shortenReply(
        'You are welcome. ${_sensorFreshness(state)} I am here whenever you need a quick health check.',
      );
    }

    if (helpIntent) {
      return _shortenReply(
        '$intro Try: "my status", "heart rate", "SpO2", "battery", "is device connected", or "fall safety".',
      );
    }

    if (statusIntent) {
      final factors = risk.riskFactors.isNotEmpty
          ? 'Main factor: ${risk.riskFactors.first}.'
          : 'No major risk factors are active right now.';
      return _shortenReply(
        '$intro Risk is ${risk.riskLevel} (${risk.overallRiskScore.toStringAsFixed(0)}/100). '
        '${_metricSnapshot(hr: hr, spo2: spo2, tilt: tilt, accel: accel, battery: battery)} '
        '$factors ${_riskAdvice(risk)} ${_sensorFreshness(state)}',
      );
    }

    if (fallIntent) {
      final calm = _pickVariant(q, [
        'Take a seat, breathe slowly, and avoid sudden movement.',
        'Pause where you are and move only if you feel steady.',
      ]);
      return _shortenReply(
        '$intro Fall history shows ${analysis['total_falls']} events. '
        '$calm If a fall is detected, the app starts countdown and caregiver notification flow.',
      );
    }

    if (vitalsIntent) {
      final trends = analysis['trends'] as Map<String, TrendAnalysis>;
      final hrTrend = trends['heart_rate']?.trendDirection ?? 'STABLE';
      final spTrend = trends['oxygen_saturation']?.trendDirection ?? 'STABLE';
      return _shortenReply(
        '$intro Heart rate is $hr bpm ($hrTrend). '
        'SpO2 is $spo2% ($spTrend). '
        '${_riskAdvice(risk)}',
      );
    }

    if (deviceIntent) {
      return _shortenReply(
        '$intro ${_deviceSummary(state)} '
        '${_metricSnapshot(hr: hr, spo2: spo2, tilt: tilt, accel: accel, battery: battery)}',
      );
    }

    if (batteryIntent) {
      final batteryAdvice = state.batteryLevel < 20
          ? 'Battery is low, please charge soon.'
          : 'Battery looks okay for now.';
      return _shortenReply(
        '$intro Battery is $battery%. $batteryAdvice ${_deviceSummary(state)}',
      );
    }

    if (usingConfiguredKey) {
      return _shortenReply(
        '$intro I can answer this from local data now. '
        'Ask me about status, vitals, connection, battery, or fall safety.',
      );
    }

    return _shortenReply(
      '$intro ${_sensorFreshness(state)} '
      'I can still help with local insights. Try: "my status", "heart rate", "SpO2", "battery", or "fall safety".',
    );
  }

  Future<String> _offlineFactResponse(
    String userMessage,
    AppState state,
  ) async {
    return _generateSimulatedResponse(userMessage, state);
  }

  Future<String> _sendOpenAiMessage(String userMessage, AppState state) async {
    try {
      final context = _buildRichContext(state);
      final systemPrompt =
          '$_systemPrompt\n\nCONTEXT:\n$context\n\n$_responseStylePrompt';

      final response = await http
          .post(
            Uri.parse('https://api.openai.com/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_apiKey',
            },
            body: json.encode({
              'model': _modelName.startsWith('gpt')
                  ? _modelName
                  : 'gpt-4o-mini',
              'messages': [
                {'role': 'system', 'content': systemPrompt},
                ..._openAiHistory,
                {'role': 'user', 'content': userMessage},
              ],
              'max_tokens': 800,
              'temperature': 0.7,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final reply = data['choices'][0]['message']['content'] as String;

        // Update history (keep last 10 turns)
        _openAiHistory.add({'role': 'user', 'content': userMessage});
        _openAiHistory.add({'role': 'assistant', 'content': reply});
        if (_openAiHistory.length > 20) {
          _openAiHistory.removeRange(0, 2);
        }

        return _shortenReply(reply);
      } else {
        final error =
            json.decode(response.body)['error']['message'] ??
            'Unknown OpenAI error';
        return 'OpenAI Error (${response.statusCode}): $error';
      }
    } catch (e) {
      return 'OpenAI Request Failed: $e';
    }
  }

  void resetChat() {
    _chatSession = null;
    _openAiHistory.clear();
  }
}
