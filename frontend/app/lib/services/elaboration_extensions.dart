import 'package:app/services/report_elaboration_service.dart';

/// Extension for easy access to report elaboration
extension ReportElaborationExtension on String {
  /// Elaborate an emergency report
  static Future<String> elaborate({
    required String emergencyType,
    required String description,
    required String location,
    String? apiKey,
  }) async {
    final service = ReportElaborationService(apiKey: apiKey);
    return service.elaborateReport(
      emergencyType: emergencyType,
      description: description,
      location: location,
    );
  }
}

/// Wrapper for report data with analysis
class ElaboratedReport {
  final String emergencyType;
  final String originalDescription;
  final String elaboratedDescription;
  final String location;
  final Map<String, dynamic> analysis;
  final DateTime createdAt;

  ElaboratedReport({
    required this.emergencyType,
    required this.originalDescription,
    required this.elaboratedDescription,
    required this.location,
    required this.analysis,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Convert to Firestore-compatible map
  Map<String, dynamic> toFirestore() {
    return {
      'type': emergencyType,
      'original_description': originalDescription,
      'elaborated_description': elaboratedDescription,
      'location': location,
      'sentiment': analysis['sentiment'],
      'urgency': analysis['urgency'],
      'confidence': analysis['confidence'],
      'is_legitimate': analysis['is_legitimate'],
      'keywords': analysis['keywords'],
      'created_at': createdAt,
      'status': 'submitted',
    };
  }

  /// Get urgency as integer (0-3)
  int get urgencyScore {
    switch (analysis['urgency']?.toString().toLowerCase()) {
      case 'critical':
        return 3;
      case 'high':
        return 2;
      case 'medium':
        return 1;
      default:
        return 0;
    }
  }

  /// Check if report is high priority
  bool get isHighPriority => urgencyScore >= 2;

  /// Check if report is flagged as suspicious
  bool get isSuspicious {
    final confidence = (analysis['confidence'] ?? 1.0) as double;
    final isLegitimate = analysis['is_legitimate'] ?? true;
    return !isLegitimate || confidence < 0.6;
  }

  @override
  String toString() {
    return '''ElaboratedReport(
      type: $emergencyType,
      urgency: ${analysis['urgency']},
      location: $location,
      legitimate: ${analysis['is_legitimate']},
      confidence: ${analysis['confidence']}
    )''';
  }
}

/// Helper to build elaborated reports from service
class ElaborationHelper {
  final ReportElaborationService service;

  ElaborationHelper({String? apiKey})
      : service = ReportElaborationService(apiKey: apiKey);

  Future<ElaboratedReport> createElaboratedReport({
    required String emergencyType,
    required String description,
    required String location,
  }) async {
    final elaborated = await service.elaborateReport(
      emergencyType: emergencyType,
      description: description,
      location: location,
    );

    final analysis = await service.analyzeReportSentiment(
      emergencyType: emergencyType,
      description: description,
    );

    return ElaboratedReport(
      emergencyType: emergencyType,
      originalDescription: description,
      elaboratedDescription: elaborated,
      location: location,
      analysis: analysis,
    );
  }

  /// Get multiple reports with their analysis
  Future<List<ElaboratedReport>> createBatch(
    List<Map<String, String>> reports,
  ) async {
    final elaboratedReports = <ElaboratedReport>[];

    for (final report in reports) {
      try {
        final elaborated = await createElaboratedReport(
          emergencyType: report['type'] ?? 'Unknown',
          description: report['description'] ?? '',
          location: report['location'] ?? 'Unknown',
        );
        elaboratedReports.add(elaborated);
      } catch (e) {
        print('Error elaborating report ${report['type']}: $e');
      }
    }

    return elaboratedReports;
  }
}
