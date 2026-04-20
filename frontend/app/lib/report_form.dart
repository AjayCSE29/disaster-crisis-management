import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'api_service.dart';

// Spacing constants
const double _defaultPadding = 32.0;
const double _fieldSpacing = 24.0;
const double _headerSpacing = 12.0;
const double _borderRadius = 12.0;
const double _cardElevation = 4.0;
const double _maxCardWidth = 500.0;
const double _mobileBreakpoint = 600.0;

class ReportForm extends StatefulWidget {
  const ReportForm({Key? key}) : super(key: key);

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  bool _isSubmitting = false;
  String? _titleError;
  String? _descriptionError;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _clearFormErrors() {
    setState(() {
      _titleError = null;
      _descriptionError = null;
    });
  }

  bool _validateForm() {
    _clearFormErrors();
    bool isValid = true;

    if (_titleController.text.trim().isEmpty) {
      setState(() => _titleError = 'Title is required');
      isValid = false;
    }

    if (_descriptionController.text.trim().isEmpty) {
      setState(() => _descriptionError = 'Description is required');
      isValid = false;
    }

    return isValid;
  }

  Future<void> _submitReport() async {
    if (!_validateForm()) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Step 1: Call AI Analysis API
      final analysisResult = await ApiService.analyzeReport(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
      );

      if (!mounted) return;

      // Step 2: Save to Firestore with AI results
      await FirebaseFirestore.instance.collection('reports').add({
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'location': _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
        'severity': analysisResult.severity,
        'explanation': analysisResult.explanation,
      });

      if (!mounted) return;

      _titleController.clear();
      _descriptionController.clear();
      _locationController.clear();
      _clearFormErrors();

      ScaffoldMessenger.of(context).showSnackBar(
        _buildSuccessSnackBar(),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildErrorSnackBar('AI Analysis Error: ${e.toString()}'),
      );
    } on NetworkException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildErrorSnackBar('Connection Error: ${e.toString()}'),
      );
    } on BadRequestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildErrorSnackBar('Invalid Data: ${e.toString()}'),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildErrorSnackBar(_getFirebaseErrorMessage(e)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildErrorSnackBar('Error: ${e.toString()}'),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  String _getFirebaseErrorMessage(FirebaseException e) {
    if (e.code == 'permission-denied') {
      return 'Permission denied. Please check Firebase rules.';
    } else if (e.code == 'unavailable') {
      return 'Network error. Please try again.';
    }
    return 'Failed to submit report';
  }

  SnackBar _buildSuccessSnackBar() {
    return SnackBar(
      content: const Text('Emergency report submitted successfully!'),
      backgroundColor: Colors.green.shade600,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Dismiss',
        textColor: Colors.white,
        onPressed: () {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        },
      ),
    );
  }

  SnackBar _buildErrorSnackBar(String message) {
    return SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade600,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < _mobileBreakpoint;
    final cardWidth = isMobile
        ? MediaQuery.of(context).size.width * 0.9
        : _maxCardWidth;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: cardWidth,
              child: _FormCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FormHeader(),
                    SizedBox(height: _fieldSpacing + 8),
                    _FormInputField(
                      controller: _titleController,
                      label: 'Emergency Title',
                      hint: 'e.g., Fire in Building A',
                      maxLines: 1,
                      errorText: _titleError,
                      onChanged: (_) => _clearFormErrors(),
                    ),
                    SizedBox(height: _fieldSpacing),
                    _FormInputField(
                      controller: _descriptionController,
                      label: 'Description',
                      hint: 'Describe the emergency situation in detail',
                      maxLines: 5,
                      errorText: _descriptionError,
                      onChanged: (_) => _clearFormErrors(),
                    ),
                    SizedBox(height: _fieldSpacing),
                    _FormInputField(
                      controller: _locationController,
                      label: 'Location (Optional)',
                      hint: 'Address or coordinates',
                      maxLines: 1,
                    ),
                    SizedBox(height: _fieldSpacing + 8),
                    _SubmitButton(
                      isSubmitting: _isSubmitting,
                      onPressed: _submitReport,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Form card wrapper with consistent styling
class _FormCard extends StatelessWidget {
  final Widget child;

  const _FormCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: _cardElevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_borderRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_defaultPadding),
        child: child,
      ),
    );
  }
}

/// Form header with title and subtitle
class _FormHeader extends StatelessWidget {
  const _FormHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Report an Emergency',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: _headerSpacing),
        Text(
          'Provide details about the emergency situation',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Reusable form input field with label and validation
class _FormInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLines;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _FormInputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLines,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        SizedBox(height: _headerSpacing / 2),
        TextField(
          controller: controller,
          maxLines: maxLines,
          minLines: maxLines == 1 ? 1 : 3,
          onChanged: onChanged,
          decoration: _buildInputDecoration(),
          style: TextStyle(
            color: Colors.grey[800],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration() {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[400]),
      errorText: errorText,
      errorBorder: _buildBorder(Colors.red.shade400, 1.5),
      focusedErrorBorder: _buildBorder(Colors.red.shade600, 2),
      border: _buildBorder(Colors.grey[300]!, 1),
      enabledBorder: _buildBorder(Colors.grey[300]!, 1),
      focusedBorder: _buildBorder(Colors.blue, 2),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }

  OutlineInputBorder _buildBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(_borderRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Submit button with loading state
class _SubmitButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onPressed;

  const _SubmitButton({
    required this.isSubmitting,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: isSubmitting
          ? _LoadingButton()
          : ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_borderRadius),
          ),
          elevation: 2,
        ),
        child: const Text(
          'Submit Report',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

/// Loading button with spinner
class _LoadingButton extends StatelessWidget {
  const _LoadingButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: Colors.blue[300],
        borderRadius: BorderRadius.circular(_borderRadius),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      ),
    );
  }
}
