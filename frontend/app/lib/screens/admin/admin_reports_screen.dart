import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/elaboration_extensions.dart';
import '../services/report_elaboration_service.dart';

/// Example screen showing how to use report elaboration in an admin panel
class AdminReportsScreen extends StatefulWidget {
  final String? apiKey;

  const AdminReportsScreen({Key? key, this.apiKey}) : super(key: key);

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late ElaborationHelper _elaborationHelper;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<ElaboratedReport> _elaboratedReports = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _elaborationHelper = ElaborationHelper(apiKey: widget.apiKey);
  }

  /// Process raw reports from Firebase and elaborate them
  Future<void> _processRawReports() async {
    setState(() => _isProcessing = true);

    try {
      // Query raw reports that haven't been processed
      final snapshot = await _firestore
          .collection('raw_reports')
          .where('status', isEqualTo: 'pending')
          .limit(10)
          .get();

      final rawReports = snapshot.docs
          .map((doc) => {
                'type': doc['emergency_type'] as String,
                'description': doc['description'] as String,
                'location': doc['location'] as String,
              })
          .toList();

      // Elaborate all reports
      final elaboratedReports = await _elaborationHelper.createBatch(rawReports);

      // Save elaborated reports to Firestore
      for (var i = 0; i < elaboratedReports.length; i++) {
        final report = elaboratedReports[i];
        
        // Save elaborated version
        await _firestore
            .collection('emergency_reports')
            .add(report.toFirestore());

        // Mark raw report as processed
        await _firestore
            .collection('raw_reports')
            .doc(snapshot.docs[i].id)
            .update({'status': 'processed'});
      }

      setState(() => _elaboratedReports = elaboratedReports);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Processed ${elaboratedReports.length} reports'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  /// Re-elaborate a specific report
  Future<void> _reElaborateReport(ElaboratedReport report) async {
    try {
      final newReport = await _elaborationHelper.createElaboratedReport(
        emergencyType: report.emergencyType,
        description: report.originalDescription,
        location: report.location,
      );

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Updated Report'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Original:', report.elaboratedDescription),
                const SizedBox(height: 12),
                _buildDetailRow('Updated:', newReport.elaboratedDescription),
                const SizedBox(height: 12),
                _buildDetailRow(
                  'Urgency Changed:',
                  '${report.analysis['urgency']} → ${newReport.analysis['urgency']}',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  // Update in Firestore
                  Navigator.pop(context);
                },
                child: const Text('Use Updated'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error re-elaborating: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin - Emergency Reports'),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: Text(
                'Reports: ${_elaboratedReports.length}',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: _isProcessing ? null : _processRawReports,
              icon: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              label: Text(_isProcessing ? 'Processing...' : 'Process Raw Reports'),
            ),
          ),
          Expanded(
            child: _elaboratedReports.isEmpty
                ? const Center(
                    child: Text('No reports yet. Click "Process Raw Reports"'),
                  )
                : ListView.builder(
                    itemCount: _elaboratedReports.length,
                    itemBuilder: (context, index) {
                      final report = _elaboratedReports[index];
                      return _buildReportCard(report);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(ElaboratedReport report) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.emergencyType,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.location,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: report.isHighPriority ? Colors.red[100] : Colors.green[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    report.analysis['urgency'].toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color:
                          report.isHighPriority ? Colors.red[700] : Colors.green[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Elaborated Report:',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(report.elaboratedDescription),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildAnalysisTag(
                    'Sentiment',
                    report.analysis['sentiment'],
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildAnalysisTag(
                    'Confidence',
                    '${(report.analysis['confidence'] * 100).toStringAsFixed(0)}%',
                    Colors.purple,
                  ),
                ),
                if (report.isSuspicious)
                  Expanded(
                    child: _buildAnalysisTag(
                      'Status',
                      'SUSPICIOUS',
                      Colors.red,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => _reElaborateReport(report),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Re-elaborate'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    // View full details
                  },
                  icon: const Icon(Icons.info),
                  label: const Text('Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisTag(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color, width: 0.5),
          ),
          child: Text(
            value.toString().substring(0, (value.length > 12 ? 12 : value.length)),
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }
}
