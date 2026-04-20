import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

const String baseUrl = 'http://127.0.0.1:8000';

class ApiService {
  static const String _analyzeEndpoint = '/analyze';

  /// Analyze an emergency report using FastAPI backend
  static Future<AnalysisResult> analyzeReport({
    required String title,
    required String description,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$_analyzeEndpoint');

      final requestBody = {
        'title': title,
        'description': description,
      };

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('API request timeout');
        },
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        return AnalysisResult.fromJson(jsonData);
      } else if (response.statusCode == 400) {
        final errorData = jsonDecode(response.body);
        throw BadRequestException(
          errorData['detail'] ?? 'Invalid request',
        );
      } else {
        throw ApiException(
          'API Error: ${response.statusCode}',
        );
      }
    } on SocketException {
      throw NetworkException(
        'Unable to connect to API. Make sure the backend is running at $baseUrl',
      );
    } on TimeoutException catch (e) {
      throw NetworkException(e.message);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Unexpected error: ${e.toString()}');
    }
  }
}

/// Model for API response
class AnalysisResult {
  final String severity;
  final String explanation;

  AnalysisResult({
    required this.severity,
    required this.explanation,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      severity: json['severity'] as String? ?? 'low',
      explanation: json['explanation'] as String? ?? 'No explanation available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'severity': severity,
      'explanation': explanation,
    };
  }
}

/// Custom Exceptions
class ApiException implements Exception {
  final String message;

  ApiException(this.message);

  @override
  String toString() => message;
}

class NetworkException implements Exception {
  final String message;

  NetworkException(this.message);

  @override
  String toString() => message;
}

class BadRequestException implements Exception {
  final String message;

  BadRequestException(this.message);

  @override
  String toString() => message;
}

class TimeoutException implements Exception {
  final String message;

  TimeoutException(this.message);

  @override
  String toString() => message;
}
