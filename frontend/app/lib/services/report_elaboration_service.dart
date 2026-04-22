import 'dart:convert';
import 'package:http/http.dart' as http;

class ReportElaborationService {
  static final ReportElaborationService _instance = ReportElaborationService._internal();
  static const String _apiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';

  final String? apiKey;

  factory ReportElaborationService({String? apiKey}) {
    _instance.apiKey = apiKey;
    return _instance;
  }

  ReportElaborationService._internal() : apiKey = null;

  /// Elaborate a short user description into a detailed report summary using Gemini
  /// Example: "Fire in building 5" -> "A user reported fire in building 5 in Perambur."
  Future<String> elaborateReport({
    required String emergencyType,
    required String description,
    required String location,
  }) async {
    if (apiKey == null || apiKey!.isEmpty) {
      print('API Key not set. Using default elaboration.');
      return _defaultElaboration(emergencyType, description, location);
    }

    try {
      final url = Uri.parse('$_apiUrl?key=$apiKey');

      final prompt = '''You are an emergency report elaboration assistant. 
Your task is to take a brief emergency report and create a clear, professional summary.

Emergency Type: $emergencyType
User Description: $description
Location: $location

Create a single, concise sentence (20-40 words) that elaborates on this report for admin viewing. 
The sentence should:
- Start with "A user reported"
- Include the emergency type
- Mention the specific problem
- Include the location
- Be professional and clear

Example format: "A user reported fire in building 5 in Perambur."
Only provide the elaborated sentence, nothing else.''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Gemini request timed out'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final text = json['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        
        if (text != null && text.isNotEmpty) {
          return text.trim();
        }
      } else {
        print('Gemini API error: ${response.statusCode}');
        print('Response: ${response.body}');
      }

      return _defaultElaboration(emergencyType, description, location);
    } catch (e) {
      print('Error elaborating report: $e');
      return _defaultElaboration(emergencyType, description, location);
    }
  }

  /// Fallback elaboration method
  String _defaultElaboration(String type, String description, String location) {
    return 'A user reported $type in $location: $description';
  }

  /// Analyze sentiment and urgency of a report
  Future<Map<String, dynamic>> analyzeReportSentiment({
    required String emergencyType,
    required String description,
  }) async {
    if (apiKey == null || apiKey!.isEmpty) {
      return {
        'sentiment': 'neutral',
        'urgency': 'high',
        'keywords': [emergencyType]
      };
    }

    try {
      final url = Uri.parse('$_apiUrl?key=$apiKey');

      final prompt = '''Analyze this emergency report and provide JSON response:
Emergency Type: $emergencyType
Description: $description

Respond with ONLY valid JSON (no markdown, no extra text):
{
  "sentiment": "positive|neutral|negative|critical",
  "urgency": "low|medium|high|critical",
  "keywords": ["keyword1", "keyword2"],
  "is_legitimate": true|false,
  "confidence": 0.0-1.0
}''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Gemini request timed out'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final text = json['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        
        if (text != null && text.isNotEmpty) {
          try {
            // Extract JSON from response
            final jsonStr = text.replaceAll('```json', '').replaceAll('```', '').trim();
            return jsonDecode(jsonStr);
          } catch (e) {
            print('Error parsing sentiment JSON: $e');
          }
        }
      }

      return {
        'sentiment': 'neutral',
        'urgency': 'high',
        'is_legitimate': true,
        'confidence': 0.5
      };
    } catch (e) {
      print('Error analyzing sentiment: $e');
      return {
        'sentiment': 'neutral',
        'urgency': 'high',
        'is_legitimate': true,
        'confidence': 0.5
      };
    }
  }

  /// Generate a detailed incident report from user data
  Future<String> generateIncidentReport({
    required String emergencyType,
    required String description,
    required String location,
    String? severity,
  }) async {
    if (apiKey == null || apiKey!.isEmpty) {
      return _defaultIncidentReport(emergencyType, description, location, severity);
    }

    try {
      final url = Uri.parse('$_apiUrl?key=$apiKey');

      final prompt = '''Generate a professional incident report summary.

Emergency Type: $emergencyType
Description: $description
Location: $location
Severity Level: ${severity ?? 'unknown'}

Create a 2-3 sentence professional incident summary that:
- Describes what happened
- Notes the location and impact
- Suggests immediate actions needed
- Maintains professional tone

Format: Start with "INCIDENT REPORT:" then the summary.''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw TimeoutException('Gemini request timed out'),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final text = json['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        
        if (text != null && text.isNotEmpty) {
          return text.trim();
        }
      }

      return _defaultIncidentReport(emergencyType, description, location, severity);
    } catch (e) {
      print('Error generating incident report: $e');
      return _defaultIncidentReport(emergencyType, description, location, severity);
    }
  }

  String _defaultIncidentReport(String type, String description, String location, String? severity) {
    return '''INCIDENT REPORT: 
$type reported at $location. Details: $description. Severity: ${severity ?? 'unknown'}. Immediate action recommended.''';
  }
}
