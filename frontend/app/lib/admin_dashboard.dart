import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'services/firestore_service.dart';
import 'services/image_service.dart';

const Color _brandColor = Color(0xFFFF7D5D);
const Color _bgGrey = Color(0xFFF8F9FA);

class AdminDashboard extends StatefulWidget {
  final bool isAdmin;

  const AdminDashboard({super.key, this.isAdmin = false});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirestoreService _firestoreService = FirestoreService();
  final ImageService _imageService = ImageService();
  int _selectedIndex = 0;
  String _timeRange = '24h';
  final Map<String, bool> _uploadingReports = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _firestoreService.getReportsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(_brandColor)));
            }

            if (snapshot.hasError) {
              return Center(child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text('Data error: ${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ));
            }

            final reports = snapshot.data?.docs ?? [];
            
            return Column(
              children: [
                _buildHeader(reports.length),
                Expanded(
                  child: reports.isEmpty 
                      ? _buildEmptyState() 
                      : IndexedStack(
                          index: _selectedIndex,
                          children: [
                            _buildDashboardTab(reports),
                            _buildReportsTab(reports),
                            _buildMapTab(reports),
                            _buildSettingsTab(),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHeader(int count) {
    final prefix = widget.isAdmin ? 'Admin' : 'Public';
    String title = '$prefix Crisis Dashboard';
    if (_selectedIndex == 1) title = 'Detailed Reports';
    if (_selectedIndex == 2) title = 'Incident Map';
    if (_selectedIndex == 3) title = widget.isAdmin ? 'Admin Settings' : 'Settings';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: Color(0xFF1C1F23),
                  ),
                ),
                Text('$count total reports synced', style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics_outlined, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('No incident data recorded yet', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // --- Dashboard Tab ---

  Widget _buildDashboardTab(List<QueryDocumentSnapshot> reports) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Incident Trends', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 16),
          _buildActivityGraphCard(reports),
          const SizedBox(height: 24),
          const Text('Active Incidents', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 16),
          _buildRecentList(reports),
        ],
      ),
    );
  }

  Widget _buildActivityGraphCard(List<QueryDocumentSnapshot> reports) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Activity Graph', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              _buildRangeSelector(),
            ],
          ),
          const SizedBox(height: 16),
          _buildLegend(),
          const SizedBox(height: 24),
          AspectRatio(aspectRatio: 1.6, child: LineChart(_getChartData(reports))),
        ],
      ),
    );
  }

  Widget _buildRangeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _timeRange,
          icon: const Icon(Icons.expand_more, size: 18),
          style: const TextStyle(fontSize: 12, color: Colors.black, fontWeight: FontWeight.w600),
          items: const [
            DropdownMenuItem(value: '24h', child: Text('Last 24 Hours')),
            DropdownMenuItem(value: '2d', child: Text('Last 2 Days')),
            DropdownMenuItem(value: '1w', child: Text('Last Week')),
            DropdownMenuItem(value: '1m', child: Text('Last Month')),
          ],
          onChanged: (val) { if (val != null) setState(() => _timeRange = val); },
        ),
      ),
    );
  }

  LineChartData _getChartData(List<QueryDocumentSnapshot> reports) {
    int segments = 6;
    Duration segmentDuration;
    DateFormat labelFormat;

    switch (_timeRange) {
      case '2d': segments = 8; segmentDuration = const Duration(hours: 6); labelFormat = DateFormat('ha'); break;
      case '1w': segments = 7; segmentDuration = const Duration(days: 1); labelFormat = DateFormat('E'); break;
      case '1m': segments = 6; segmentDuration = const Duration(days: 5); labelFormat = DateFormat('MMM d'); break;
      default: segments = 6; segmentDuration = const Duration(hours: 4); labelFormat = DateFormat('ha'); break;
    }

    final now = DateTime.now();
    List<FlSpot> highSpots = [];
    List<FlSpot> mediumSpots = [];
    List<FlSpot> lowSpots = [];

    for (int i = 0; i < segments; i++) {
      final startTime = now.subtract(segmentDuration * (segments - i));
      final endTime = now.subtract(segmentDuration * (segments - i - 1));

      final periodReports = reports.where((r) {
        final data = r.data() as Map<String, dynamic>;
        final ts = data['timestamp'] as Timestamp?;
        if (ts == null) return false;
        final date = ts.toDate();
        return date.isAfter(startTime) && date.isBefore(endTime);
      }).toList();

      highSpots.add(FlSpot(i.toDouble(), periodReports.where((r) => (r['severity'] ?? '').toString().toLowerCase() == 'high').length.toDouble()));
      mediumSpots.add(FlSpot(i.toDouble(), periodReports.where((r) => (r['severity'] ?? '').toString().toLowerCase() == 'medium').length.toDouble()));
      lowSpots.add(FlSpot(i.toDouble(), periodReports.where((r) => (r['severity'] ?? '').toString().toLowerCase() == 'low').length.toDouble()));
    }

    return LineChartData(
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final idx = value.toInt();
              if (idx < 0 || idx >= segments) return const Text('');
              final time = now.subtract(segmentDuration * (segments - idx));
              return Padding(padding: const EdgeInsets.only(top: 8), child: Text(labelFormat.format(time), style: const TextStyle(fontSize: 10, color: Colors.grey)));
            },
          ),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        _createLine(highSpots, Colors.red.shade600),
        _createLine(mediumSpots, Colors.orange.shade600),
        _createLine(lowSpots, Colors.yellow.shade600),
      ],
    );
  }

  LineChartBarData _createLine(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      color: color,
      barWidth: 3,
      dotData: const FlDotData(show: true),
      belowBarData: BarAreaData(show: true, color: color.withOpacity(0.05)),
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        _legendItem('High Severity', Colors.red.shade600),
        const SizedBox(width: 14),
        _legendItem('Medium Severity', Colors.orange.shade600),
        const SizedBox(width: 14),
        _legendItem('Low Severity', Colors.yellow.shade600),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(width: 10, height: 3, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600)),
      ],
    );
  }

  // --- Reports Tab ---

  Widget _buildReportsTab(List<QueryDocumentSnapshot> reports) {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: reports.length,
      itemBuilder: (context, index) => _buildDetailedCard(reports[index]),
    );
  }

  /// Extract a short locality/area name from the full location string.
  String _extractLocality(String? fullLocation) {
    if (fullLocation == null || fullLocation.isEmpty) return 'Unknown Area';
    
    // Check if it's just raw coordinates (e.g. "13.1119, 80.2391")
    final coordRegex = RegExp(r'^-?\d+\.\d+,\s*-?\d+\.\d+$');
    if (coordRegex.hasMatch(fullLocation.trim())) {
      return 'Area near ${fullLocation.trim()}';
    }

    final parts = fullLocation.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    
    // Check if parts are numeric (often happens if reverse geocoding is partial)
    final isNumeric = (String s) => double.tryParse(s) != null;
    
    if (parts.length >= 3) {
      // Pick locality and city
      String p2 = parts[2];
      String p3 = parts.length > 3 ? parts[3] : '';
      
      if (isNumeric(p2)) return parts.length > 1 ? parts[1] : 'Unknown Area';
      return '$p2${p3.isNotEmpty && !isNumeric(p3) ? ', $p3' : ''}';
    }
    
    if (parts.length == 2) {
      if (isNumeric(parts[1])) return parts[0];
      return parts[1];
    }
    
    return parts.first;
  }

  Widget _buildDetailedCard(QueryDocumentSnapshot r) {
    final data = r.data() as Map<String, dynamic>;
    final severity = (data['severity'] ?? 'low').toString().toLowerCase();
    final ts = data['timestamp'] as Timestamp?;
    final timeStr = ts != null ? DateFormat('MMM d, h:mm a').format(ts.toDate()) : '...';
    final description = data['elaborated_description'] ?? data['description'] ?? 'No description available';
    final fullLocation = data['location'] as String?;
    final locality = _extractLocality(fullLocation);
    final lat = data['latitude'] as num?;
    final lon = data['longitude'] as num?;
    final hasCoords = lat != null && lon != null;

    Color c = Colors.green.shade600;
    if (severity == 'high') c = Colors.red.shade600;
    if (severity == 'medium') c = Colors.orange.shade600;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Severity badge + timestamp + delete
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(severity.toUpperCase(), style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w900)),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(timeStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  if (widget.isAdmin) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _confirmDelete(r),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red.shade600),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Title
          Text(data['title'] ?? 'Emergency', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          // Locality (not raw coordinates)
          Row(children: [
            Icon(Icons.location_on, size: 14, color: _brandColor),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                locality,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
          // Incident Summary
          const Text('Incident Summary:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 4),
          Text(description, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),

          const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1)),
          
          // Pictures Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Pictures', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              if (widget.isAdmin) 
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Enable', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
                    Transform.scale(
                      scale: 0.7,
                      child: Switch(
                        value: data['pictures_enabled'] ?? false,
                        onChanged: (v) => _handleTogglePictures(r.id, v),
                        activeColor: _brandColor,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          
          if (data['pictures_enabled'] == true) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  // Upload Button
                  InkWell(
                    onTap: _uploadingReports[r.id] == true ? null : () => _pickAndUploadImage(r.id),
                    child: Container(
                      width: 100,
                      decoration: BoxDecoration(
                        color: _bgGrey,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                      ),
                      child: _uploadingReports[r.id] == true
                        ? const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(_brandColor))))
                        : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_rounded, color: Colors.grey, size: 28),
                            SizedBox(height: 4),
                            Text('Upload', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w700)),
                          ],
                        ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Render Pictures
                  ...((data['pictures'] as List? ?? []).asMap().entries.map((entry) {
                    final index = entry.key;
                    final p = entry.value as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => _showImageViewer(data['pictures'] as List, index),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                p['url'] ?? '',
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(
                                  width: 100,
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.error_outline),
                                ),
                              ),
                            ),
                            if (widget.isAdmin)
                              Positioned(
                                top: 4,
                                right: 4,
                                child: InkWell(
                                  onTap: () => _handleDeletePicture(r.id, p),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(color: Colors.white70, shape: BoxShape.circle),
                                    child: const Icon(Icons.close_rounded, size: 14, color: Colors.red),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  })),
                ],
              ),
            ),
          ] else if (widget.isAdmin) ...[
            const SizedBox(height: 4),
            Text('Pictures are disabled for this report.', style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontStyle: FontStyle.italic)),
          ],

          // Coordinates section + Open Map button
          if (hasCoords) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.my_location_rounded, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 8),
                  Text(
                    '${lat!.toStringAsFixed(5)}, ${lon!.toStringAsFixed(5)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () async {
                      final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}');
                      try {
                        bool launched = await launchUrl(url, mode: LaunchMode.externalApplication);
                        if (!launched) {
                          // Fallback: open in in-app browser
                          launched = await launchUrl(url, mode: LaunchMode.inAppBrowserView);
                        }
                        if (!launched) {
                          // Last resort: platform default
                          launched = await launchUrl(url);
                        }
                        if (!launched && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Could not open Google Maps')),
                          );
                        }
                      } catch (_) {
                        // If external app threw, try in-app browser
                        try {
                          final launched = await launchUrl(url, mode: LaunchMode.inAppBrowserView);
                          if (!launched && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Could not open Google Maps')),
                            );
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Could not open Google Maps')),
                            );
                          }
                        }
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _brandColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.open_in_new_rounded, size: 13, color: _brandColor),
                          const SizedBox(width: 4),
                          Text('Open Map', style: TextStyle(fontSize: 11, color: _brandColor, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Show a confirmation dialog and delete the report if confirmed
  void _confirmDelete(QueryDocumentSnapshot r) {
    final data = r.data() as Map<String, dynamic>;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Report', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to delete "${data['title'] ?? 'this report'}"? This action cannot be undone.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await _firestoreService.deleteReport(r.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Report deleted successfully'),
                      backgroundColor: Colors.green.shade600,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete: $e'),
                      backgroundColor: Colors.red.shade600,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // --- Map Tab ---

  Widget _buildMapTab(List<QueryDocumentSnapshot> reports) {
    final markers = reports.where((r) {
      final data = r.data() as Map<String, dynamic>;
      return data['latitude'] != null && data['longitude'] != null;
    }).map((r) {
      final data = r.data() as Map<String, dynamic>;
      final severity = (data['severity'] ?? 'low').toString().toLowerCase();
      
      // Add deterministic jitter based on document ID to separate overlapping markers
      final idHash = r.id.hashCode;
      final jitterLat = ((idHash % 100) - 50) * 0.00002;
      final jitterLon = (((idHash ~/ 100) % 100) - 50) * 0.00002;
      
      final lat = (data['latitude'] as num).toDouble() + jitterLat;
      final lon = (data['longitude'] as num).toDouble() + jitterLon;
      
      Color markerColor = Colors.green.shade600;
      if (severity == 'high' || severity == 'critical' || severity == 'urgent') {
        markerColor = Colors.red.shade600;
      } else if (severity == 'medium' || severity == 'moderate') {
        markerColor = Colors.orange.shade600;
      } else if (severity == 'low' || severity == 'minor') {
        markerColor = Colors.green.shade600;
      }

      return Marker(
        point: LatLng(lat, lon),
        width: 40,
        height: 40,
        // Align tip of the pin at the coordinate
        alignment: Alignment.topCenter,
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${data['title'] ?? 'Incident'} (${severity.toUpperCase()})'),
                backgroundColor: markerColor,
                duration: const Duration(seconds: 2),
                action: SnackBarAction(label: 'VIEW', textColor: Colors.white, onPressed: () {
                  setState(() => _selectedIndex = 1); // Switch to list tab
                }),
              ),
            );
          },
          child: Column(
            children: [
              Icon(Icons.location_on_rounded, color: markerColor, size: 30),
            ],
          ),
        ),
      );
    }).toList();

    return FlutterMap(
      options: MapOptions(
        initialCenter: markers.isNotEmpty ? markers.first.point : const LatLng(13.1119, 80.2391),
        initialZoom: 13,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', 
          userAgentPackageName: 'com.ajaycse29.disaster_crisis',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }

  // --- Settings Tab ---

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('App Info', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        _settingsTile(Icons.info_outline_rounded, 'About Protocol 4', () => _showAbout()),
        if (widget.isAdmin) ...[
          const SizedBox(height: 24),
          const Text('Account', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),
          _settingsTile(Icons.logout_rounded, 'Log out', () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false), color: Colors.red),
        ],
      ],
    );
  }

  Widget _settingsTile(IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color ?? Colors.black87),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        trailing: const Icon(Icons.chevron_right_rounded),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: Colors.white,
      ),
    );
  }

  void _showAbout() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('About Protocol 4', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            const Text('Protocol 4 is our proprietary disaster response framework, leveraging AI to prioritize relief efforts. Red markers signify immediate attention required.', style: TextStyle(fontSize: 15, height: 1.5)),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: _brandColor, minimumSize: const Size(double.infinity, 50)), child: const Text('Close', style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  // --- Common Helpers ---

  Widget _buildRecentList(List<QueryDocumentSnapshot> reports) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reports.length > 5 ? 5 : reports.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final r = reports[index];
        final data = r.data() as Map<String, dynamic>;
        final severity = (data['severity'] ?? 'low').toString().toLowerCase();
        final locality = _extractLocality(data['location'] as String?);
        Color c = Colors.green.shade600;
        if (severity == 'high') c = Colors.red.shade600;
        if (severity == 'medium') c = Colors.orange.shade600;

        IconData icon = Icons.add_circle_rounded;
        if (severity == 'high') icon = Icons.local_fire_department_rounded;
        if (severity == 'medium') icon = Icons.waves_rounded;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              CircleAvatar(backgroundColor: c.withOpacity(0.1), child: Icon(icon, color: c, size: 24)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(data['title'] ?? 'Emergency', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(locality, style: const TextStyle(fontSize: 13, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        );
      },
    );
  }

  // --- Picture Actions ---

  Future<void> _pickAndUploadImage(String reportId) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Add Picture', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: _brandColor),
              title: const Text('Take Photo', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(context);
                final file = await _imageService.pickFromCamera();
                if (file != null) _uploadProcedurally(reportId, file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: _brandColor),
              title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                Navigator.pop(context);
                final file = await _imageService.pickFromGallery();
                if (file != null) _uploadProcedurally(reportId, file);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadProcedurally(String reportId, XFile file) async {
    setState(() => _uploadingReports[reportId] = true);
    try {
      final res = await _imageService.uploadImage(reportId, file);
      await _firestoreService.addPicture(reportId, res['url']!, res['path']!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Picture uploaded successfully'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingReports[reportId] = false);
    }
  }

  Future<void> _handleTogglePictures(String reportId, bool enabled) async {
    try {
      await _firestoreService.togglePicturesEnabled(reportId, enabled);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    }
  }

  Future<void> _handleDeletePicture(String reportId, Map<String, dynamic> pic) async {
    try {
      await _firestoreService.removePicture(reportId, pic);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Picture removed'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  void _showImageViewer(List<dynamic> pictures, int initialIndex) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withOpacity(0.85),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            PageController controller = PageController(initialPage: initialIndex);
            int currentIndex = initialIndex;

            return Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(
                children: [
                  // Blur background
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(color: Colors.transparent),
                  ),
                  
                  // Main Image View
                  PageView.builder(
                    controller: controller,
                    onPageChanged: (idx) => setLocalState(() => currentIndex = idx),
                    itemCount: pictures.length,
                    itemBuilder: (context, index) {
                      final p = pictures[index] as Map<String, dynamic>;
                      return GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Center(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 800, maxHeight: 800),
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 30),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.network(
                                p['url'] ?? '',
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Center(child: CircularProgressIndicator(
                                    value: progress.expectedTotalBytes != null 
                                      ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes! 
                                      : null,
                                    color: Colors.white,
                                  ));
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Close Button
                  Positioned(
                    top: 40,
                    right: 20,
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),

                  // Left Arrow
                  if (currentIndex > 0)
                    Positioned(
                      left: 10,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                            child: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 32),
                          ),
                          onPressed: () {
                            controller.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                          },
                        ),
                      ),
                    ),

                  // Right Arrow
                  if (currentIndex < pictures.length - 1)
                    Positioned(
                      right: 10,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                            child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 32),
                          ),
                          onPressed: () {
                            controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                          },
                        ),
                      ),
                    ),
                  
                  // Indicators / Counter
                  Positioned(
                    bottom: 40,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${currentIndex + 1} / ${pictures.length}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))]),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        selectedItemColor: _brandColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        backgroundColor: Colors.white,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.description_rounded), label: 'Reports'),
          BottomNavigationBarItem(icon: Icon(Icons.map_rounded), label: 'Map'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }
}
