import 'dart:async' as async;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

const String baseUrl = 'https://crisis-backend-892561567773.asia-south1.run.app';

class ApiService {
  static const String _analyzeEndpoint = '/analyze';

  /// Analyze an emergency report using FastAPI backend
  static Future<AnalysisResult> analyzeReport({
    required String title,
    required String description,
    String? location,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$_analyzeEndpoint');

      final requestBody = {
        'title': title,
        'description': description,
        if (location != null && location.isNotEmpty) 'location': location,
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
          throw async.TimeoutException('API request timeout');
        },
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        return AnalysisResult.fromJson(jsonData);
      } else if (response.statusCode == 400 || response.statusCode == 422) {
        final errorData = jsonDecode(response.body);
        throw BadRequestException(
          errorData['detail'] ?? 'Invalid request',
        );
      } else if (response.statusCode == 500) {
        throw ApiException('Server error: ${response.statusCode}');
      } else {
        throw ApiException(
          'API Error: ${response.statusCode} - ${response.body}',
        );
      }
    } on SocketException {
      throw NetworkException(
        'Unable to connect to API. Make sure the backend is running.',
      );
    } on async.TimeoutException catch (e) {
      final message = e.message?.toString() ?? 'API request timeout';
      throw NetworkException('$message. Please try again.');
    } on BadRequestException {
      rethrow;
    } on ApiException {
      rethrow;
    } on NetworkException {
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
  final String elaboratedDescription;

  AnalysisResult({
    required this.severity,
    required this.explanation,
    required this.elaboratedDescription,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      severity: json['severity'] as String? ?? 'low',
      explanation: json['explanation'] as String? ?? 'No explanation available',
      elaboratedDescription: json['elaborated_description'] as String? ?? 'No description available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'severity': severity,
      'explanation': explanation,
      'elaborated_description': elaboratedDescription,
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
