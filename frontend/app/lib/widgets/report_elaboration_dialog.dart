import 'package:flutter/material.dart';
import '../services/report_elaboration_service.dart';

class ReportElaborationDialog extends StatefulWidget {
  final String emergencyType;
  final String description;
  final String location;
  final Function(String elaboratedReport) onConfirm;
  final String? apiKey;

  const ReportElaborationDialog({
    Key? key,
    required this.emergencyType,
    required this.description,
    required this.location,
    required this.onConfirm,
    this.apiKey,
  }) : super(key: key);

  @override
  State<ReportElaborationDialog> createState() => _ReportElaborationDialogState();
}

class _ReportElaborationDialogState extends State<ReportElaborationDialog> {
  late ReportElaborationService _service;
  String? _elaboratedReport;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _sentiment;

  @override
  void initState() {
    super.initState();
    _service = ReportElaborationService(apiKey: widget.apiKey);
    _elaborateReport();
  }

  Future<void> _elaborateReport() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final elaborated = await _service.elaborateReport(
        emergencyType: widget.emergencyType,
        description: widget.description,
        location: widget.location,
      );

      final sentiment = await _service.analyzeReportSentiment(
        emergencyType: widget.emergencyType,
        description: widget.description,
      );

      setState(() {
        _elaboratedReport = elaborated;
        _sentiment = sentiment;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error elaborating report: $e';
        _isLoading = false;
      });
    }
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Review Report',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              if (_isLoading)
                const Center(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 40,
                        width: 40,
                        child: CircularProgressIndicator(),
                      ),
                      SizedBox(height: 16),
                      Text('Elaborating report...'),
                    ],
                  ),
                )
              else if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                )
              else ...[
                // Original details
                _buildDetailRow('Emergency Type:', widget.emergencyType),
                _buildDetailRow('Location:', widget.location),
                _buildDetailRow('Your Description:', widget.description),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // Elaborated report
                const Text(
                  'Elaborated Report Summary:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Text(
                    _elaboratedReport ?? 'No elaboration available',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 16),
                // Sentiment analysis
                if (_sentiment != null) ...[
                  const Text(
                    'Report Analysis:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildAnalysisChip(
                          'Urgency',
                          _sentiment!['urgency'] ?? 'unknown',
                          _getUrgencyColor(_sentiment!['urgency'] ?? 'unknown'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildAnalysisChip(
                          'Sentiment',
                          _sentiment!['sentiment'] ?? 'neutral',
                          Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_sentiment!['confidence'] != null)
                    Text(
                      'Confidence: ${(_sentiment!['confidence'] * 100).toStringAsFixed(0)}%',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                ],
                const SizedBox(height: 24),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _elaborateReport(),
                        child: const Text('Re-elaborate'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          widget.onConfirm(_elaboratedReport ?? widget.description);
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text('Submit Report'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisChip(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color),
          ),
          child: Text(
            value.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
