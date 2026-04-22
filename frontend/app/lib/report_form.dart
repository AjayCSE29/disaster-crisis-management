import 'dart:async' as async;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:latlong2/latlong.dart';

import 'api_service.dart';
import 'models/emergency_types.dart';
import 'services/firestore_service.dart';
import 'services/location_service.dart';
import 'admin_dashboard.dart';
import 'config.dart';

const double _screenMaxWidth = 460;
const double _sheetRadius = 30;

class ReportForm extends StatefulWidget {
  const ReportForm({super.key});

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _typeSearchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();

  bool _isSubmitting = false;
  bool _isLoadingLocation = true;
  String _selectedType = 'Building Fire';
  String? _descriptionError;
  LatLng? _currentLocation;
  String? _currentAddress;
  List<EmergencyType> _filteredTypes = [];
  bool _showTypeDropdown = false;

  @override
  void initState() {
    super.initState();
    _filteredTypes = allEmergencyTypes;
    _loadUserLocation();
    _typeSearchController.addListener(_filterEmergencyTypes);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    _typeSearchController.dispose();
    super.dispose();
  }

  /// Load user's GPS location on app start
  Future<void> _loadUserLocation() async {
    try {
      final location = await _locationService.getCurrentLocation();
      if (mounted) {
        setState(() {
          _currentLocation = location;
          _isLoadingLocation = false;
        });
        
        if (location != null) {
          final address = await _locationService.getAddressFromLatLng(location);
          if (mounted) {
            setState(() {
              _currentAddress = address;
              _locationController.text = address;
            });
          }
        } else {
          setState(() {
            _locationController.text = 'Location unavailable';
          });
        }
      }
    } catch (e) {
      print('Error loading location: $e');
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _locationController.text = 'Error getting location';
        });
      }
    }
  }

  /// Filter emergency types based on search query
  void _filterEmergencyTypes() {
    final query = _typeSearchController.text.trim();
    setState(() {
      _filteredTypes = filterEmergencyTypes(query);
      _showTypeDropdown = query.isNotEmpty || _filteredTypes.length <= 10;
    });
  }

  /// Handle emergency type selection
  void _selectEmergencyType(EmergencyType type) {
    setState(() {
      _selectedType = type.label;
      _typeSearchController.clear();
      _filteredTypes = allEmergencyTypes;
      _showTypeDropdown = false;
    });
  }

  /// Handle location changed from map
  Future<void> _onLocationChanged(LatLng newLocation) async {
    setState(() {
      _currentLocation = newLocation;
    });
    
    final address = await _locationService.getAddressFromLatLng(newLocation);
    if (mounted) {
      setState(() {
        _currentAddress = address;
        _locationController.text = address;
      });
    }
  }

  bool _validateForm() {
    setState(() {
      _descriptionError = null;
    });

    if (_descriptionController.text.trim().isEmpty) {
      setState(() {
        _descriptionError = 'Description is required';
      });
      return false;
    }
    return true;
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch phone dialer')),
        );
      }
    }
  }

  Future<void> _submitReport() async {
    if (_isSubmitting || !_validateForm()) {
      return;
    }

    final title = _selectedType;
    final description = _descriptionController.text.trim();
    final location = _locationController.text.trim();

    setState(() => _isSubmitting = true);

    try {
      final analysisResult = await ApiService.analyzeReport(
        title: title,
        description: description,
        location: location.isEmpty ? null : location,
      );

      await _firestoreService.saveReport(
        title: title,
        description: description,
        location: location,
        latitude: _currentLocation?.latitude,
        longitude: _currentLocation?.longitude,
        severity: analysisResult.severity,
        explanation: analysisResult.explanation,
        elaboratedDescription: analysisResult.elaboratedDescription,
      );

      if (!mounted) return;

      _descriptionController.clear();
      _typeSearchController.clear();
      setState(() {
        _selectedType = 'Building Fire';
      });

      ScaffoldMessenger.of(context).showSnackBar(_buildSuccessSnackBar());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Severity: ${analysisResult.severity.toUpperCase()} - ${analysisResult.explanation}'),
            backgroundColor: _severityColor(analysisResult.severity),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar(_getFirebaseErrorMessage(e)),
        );
      }
    } on BadRequestException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar('Please review the report details: ${e.message}'),
        );
      }
    } on NetworkException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar('The analysis service could not be reached: ${e.message}'),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar('AI analysis failed: ${e.message}'),
        );
      }
    } on async.TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar('The analysis service took too long to respond. Please try again.'),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildErrorSnackBar('We could not submit the report. Please try again.'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showAdminLogin() {
    final userController = TextEditingController();
    final passController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Login'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: userController,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (userController.text == 'admin' && passController.text == AppConfig.adminPassword) {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminDashboard(isAdmin: true)),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid credentials')),
                );
              }
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  String _getFirebaseErrorMessage(FirebaseException e) {
    if (e.code == 'permission-denied') {
      return 'Failed to save report: permission denied.';
    }
    if (e.code == 'unavailable') {
      return 'Failed to save report: Firestore is unavailable.';
    }
    if (e.code == 'failed-precondition') {
      return 'Failed to save report: Firestore is not configured yet.';
    }
    return 'Failed to save report. Please try again.';
  }

  SnackBar _buildErrorSnackBar(String message) {
    return SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade600,
      duration: const Duration(seconds: 4),
    );
  }

  SnackBar _buildSuccessSnackBar() {
    return SnackBar(
      content: const Text('Report submitted and analyzing...'),
      backgroundColor: Colors.green.shade600,
      duration: const Duration(seconds: 3),
    );
  }

  Color _severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'high':
        return Colors.red.shade700;
      case 'medium':
        return Colors.orange.shade700;
      case 'low':
        return Colors.green.shade700;
      default:
        return Colors.blueGrey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 420;

    return Scaffold(
      backgroundColor: const Color(0xFFE9ECEF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _screenMaxWidth),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_sheetRadius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(25),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TopBar(
                        onBack: () => Navigator.of(context).maybePop(),
                        onAdminPressed: _showAdminLogin,
                        compact: isCompact,
                      ),
                      const Divider(height: 1),
                      // Public Dashboard button
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AdminDashboard(isAdmin: false),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFF7D5D), Color(0xFFFF9A7B)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF7D5D).withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.dashboard_rounded, color: Colors.white, size: 20),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Public Dashboard',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'View live incidents, maps & analytics',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _StepIndicator(compact: isCompact),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Report an Emergency',
                              style: TextStyle(
                                fontSize: isCompact ? 30 : 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F6F7),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Emergency Type Section
                                  const Text(
                                    'Emergency Type (Searchable)',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _typeSearchController,
                                    onTap: () {
                                      setState(() {
                                        _showTypeDropdown = true;
                                      });
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Search emergency types... (${allEmergencyTypes.length} types)',
                                      prefixIcon: const Icon(Icons.search_rounded),
                                      filled: true,
                                      fillColor: const Color(0xFFECEEF0),
                                      contentPadding: const EdgeInsets.symmetric(
                                        vertical: 0,
                                        horizontal: 14,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide.none,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  // Show filtered types
                                  if (_showTypeDropdown)
                                    Container(
                                      constraints: const BoxConstraints(maxHeight: 200),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border.all(color: const Color(0xFFD7D9DC)),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: _filteredTypes.length,
                                        itemBuilder: (context, index) {
                                          final type = _filteredTypes[index];
                                          return ListTile(
                                            leading: Icon(type.icon),
                                            title: Text(type.label),
                                            subtitle: Text(type.category, style: const TextStyle(fontSize: 11)),
                                            onTap: () => _selectEmergencyType(type),
                                            dense: true,
                                          );
                                        },
                                      ),
                                    )
                                  else
                                    _SelectedTypeChip(
                                      label: _selectedType,
                                      onTap: () {
                                        setState(() {
                                          _showTypeDropdown = true;
                                        });
                                      },
                                    ),
                                  const SizedBox(height: 20),

                                  // Description Section
                                  const Text(
                                    'Detailed Description',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _descriptionController,
                                    minLines: 4,
                                    maxLines: 5,
                                    onChanged: (_) {
                                      if (_descriptionError != null) {
                                        setState(() {
                                          _descriptionError = null;
                                        });
                                      }
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Describe the situation, injuries, or hazards...',
                                      errorText: _descriptionError,
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFFD7D9DC)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFFD7D9DC)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFF1C1F23), width: 1.3),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),

                                  // Location Section
                                  const Text(
                                    'Precise Location (GPS Auto-Detected)',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (_isLoadingLocation)
                                    Container(
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: const Color(0xFFD7D9DC)),
                                      ),
                                      child: const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    )
                                  else if (_currentLocation != null)
                                    Column(
                                      children: [
                                        // GPS Indicator
                                        Container(
                                          height: 150,
                                          decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(color: const Color(0xFFD7D9DC)),
                                          ),
                                          child: Center(
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.location_on_rounded,
                                                    color: Colors.red.shade600, size: 40),
                                                const SizedBox(height: 8),
                                                const Text('GPS Location Auto-Detected',
                                                    style: TextStyle(fontWeight: FontWeight.w600)),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _currentAddress ?? '${_currentLocation!.latitude.toStringAsFixed(4)}, ${_currentLocation!.longitude.toStringAsFixed(4)}',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                    ),
                                  TextField(
                                    controller: _locationController,
                                    readOnly: _currentLocation != null,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      hintText: 'Address or coordinates',
                                      prefixIcon: Icon(Icons.location_on_rounded,
                                          color: Colors.red.shade600),
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFFD7D9DC)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFFD7D9DC)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: const BorderSide(color: Color(0xFF1C1F23), width: 1.3),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (_currentLocation != null)
                                    _InteractiveMap(
                                      location: _currentLocation!,
                                      onLocationChanged: _onLocationChanged,
                                    ),
                                  const SizedBox(height: 20),

                                  // Submit Button
                                  _SubmitButton(
                                    isSubmitting: _isSubmitting,
                                    onPressed: _submitReport,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final Uri callUri = Uri(scheme: 'tel', path: '911');
                                try {
                                  bool launched = await launchUrl(callUri);
                                  if (!launched) {
                                    launched = await launchUrl(
                                      callUri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                  if (!launched && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Could not open dialer. Please call 911 manually.'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Could not open dialer. Please call 911 manually.'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(Icons.call_rounded),
                              label: const Text(
                                'Call Emergency Services (911)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 60),
                                foregroundColor: const Color(0xFFB54B2A),
                                side: const BorderSide(color: Color(0xFFCF8A73)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Helper Widgets
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onAdminPressed;
  final bool compact;

  const _TopBar({
    required this.onBack,
    required this.onAdminPressed,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onAdminPressed,
              customBorder: const CircleBorder(),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey.shade100,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Icon(Icons.admin_panel_settings_rounded, size: 20),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
          Expanded(
            child: Text(
              'Emergency Report',
              style: TextStyle(
                fontSize: compact ? 16 : 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final bool compact;

  const _StepIndicator({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: compact ? 28 : 32,
            height: compact ? 28 : 32,
            decoration: const BoxDecoration(
              color: Color(0xFFFF7D5D),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text('1',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: compact ? 14 : 16)),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Report Details',
            style: TextStyle(
              fontSize: compact ? 13 : 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedTypeChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SelectedTypeChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFD7D9DC)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Icon(Icons.expand_more, color: Color(0xFF8B9AA5)),
          ],
        ),
      ),
    );
  }
}

class _InteractiveMap extends StatelessWidget {
  final LatLng location;
  final Function(LatLng) onLocationChanged;

  const _InteractiveMap({
    required this.location,
    required this.onLocationChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD7D9DC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: location,
          initialZoom: 15,
          onTap: (tapPosition, point) => onLocationChanged(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.ajaycse29.disaster_crisis',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: location,
                width: 40,
                height: 40,
                child: Icon(
                  Icons.location_on_rounded,
                  color: Colors.red.shade600,
                  size: 40,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onPressed;

  const _SubmitButton({required this.isSubmitting, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (isSubmitting) {
      return Container(
        width: double.infinity,
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xFFFF7D5D), Color(0xFFFF4C2D)],
          ),
        ),
        child: const Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.8,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      );
    }

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(double.infinity, 58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: const Color(0xFFFF7D5D),
        elevation: 0,
      ),
      child: const Text(
        'Submit Emergency Report',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
