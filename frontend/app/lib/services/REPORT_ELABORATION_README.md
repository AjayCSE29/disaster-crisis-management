# Report Elaboration Service Integration Guide

## Overview
The Report Elaboration Service uses Google's Gemini AI API to:
1. **Elaborate** brief emergency reports into professional summaries
2. **Analyze** sentiment and urgency of reports
3. **Generate** detailed incident reports
4. **Validate** report legitimacy and confidence

## Setup

### 1. Get Gemini API Key
1. Go to [Google AI Studio](https://aistudio.google.com/app/apikey)
2. Create a new API key
3. Store it securely in your environment or Firebase Remote Config

### 2. Add to Your App

#### Option A: Direct Initialization
```dart
import 'package:app/services/report_elaboration_service.dart';

final service = ReportElaborationService(apiKey: 'YOUR_API_KEY');
```

#### Option B: Using Firebase Remote Config (Recommended)
```dart
// In your initialization code
import 'package:firebase_remote_config/firebase_remote_config.dart';

void initializeServices() {
  final remoteConfig = FirebaseRemoteConfig.instance;
  final geminiKey = remoteConfig.getString('gemini_api_key');
  
  final service = ReportElaborationService(apiKey: geminiKey);
}
```

## Usage Examples

### 1. Elaborate a Report
```dart
final service = ReportElaborationService(apiKey: apiKey);

final elaborated = await service.elaborateReport(
  emergencyType: 'Fire',
  description: 'Small fire in kitchen',
  location: 'Building 5, Floor 3',
);

print(elaborated);
// Output: "A user reported fire in Building 5, Floor 3 with a small fire in the kitchen."
```

### 2. Analyze Sentiment and Urgency
```dart
final analysis = await service.analyzeReportSentiment(
  emergencyType: 'Fire',
  description: 'Building on fire!!',
);

print({
  'sentiment': analysis['sentiment'],      // 'critical', 'negative', 'neutral', 'positive'
  'urgency': analysis['urgency'],          // 'critical', 'high', 'medium', 'low'
  'is_legitimate': analysis['is_legitimate'],  // true/false
  'confidence': analysis['confidence'],    // 0.0-1.0
});
```

### 3. Generate Detailed Incident Report
```dart
final report = await service.generateIncidentReport(
  emergencyType: 'Earthquake',
  description: 'Strong tremors felt, building shaking',
  location: 'Downtown District',
  severity: 'high',
);

print(report);
// Output: "INCIDENT REPORT: Earthquake reported at Downtown District..."
```

### 4. Using the Dialog Widget
```dart
import 'package:app/widgets/report_elaboration_dialog.dart';

void showReportDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => ReportElaborationDialog(
      emergencyType: emergencyType,
      description: userDescription,
      location: userLocation,
      apiKey: geminiApiKey,
      onConfirm: (elaboratedReport) {
        // Save the elaborated report
        saveReportToFirebase(elaboratedReport);
      },
    ),
  );
}
```

## Integration with Report Creation

### In Your Report Form/Screen:

```dart
class CreateReportScreen extends StatefulWidget {
  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  String? emergencyType;
  String? description;
  String? location;

  void _submitReport() {
    if (emergencyType != null && description != null && location != null) {
      // Show elaboration dialog before submitting
      showDialog(
        context: context,
        builder: (context) => ReportElaborationDialog(
          emergencyType: emergencyType!,
          description: description!,
          location: location!,
          apiKey: 'YOUR_API_KEY',
          onConfirm: (elaboratedReport) async {
            // Save elaborated report
            await _saveReport(
              type: emergencyType!,
              description: elaboratedReport,
              location: location!,
            );
            
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted successfully')),
              );
              Navigator.pop(context);
            }
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Report')),
      body: Column(
        children: [
          // Form fields...
          ElevatedButton(
            onPressed: _submitReport,
            child: const Text('Submit Report'),
          ),
        ],
      ),
    );
  }
}
```

## Error Handling

The service includes fallback behavior:
- If API key is not set, uses simple elaboration
- If API call fails, falls back to default format
- Includes timeout handling (15 seconds)

```dart
try {
  final elaborated = await service.elaborateReport(
    emergencyType: 'Fire',
    description: 'Small fire',
    location: 'Building A',
  );
} on TimeoutException {
  print('Request timed out');
} catch (e) {
  print('Error: $e');
}
```

## Features

### Elaboration
- Converts brief descriptions into detailed summaries
- Maintains professional tone
- Contextualizes emergency type and location

### Sentiment Analysis
- Classifies sentiment: positive, neutral, negative, critical
- Determines urgency level: low, medium, high, critical
- Extracts relevant keywords
- Provides confidence score
- Assesses legitimacy of report

### Incident Reports
- Generates professional incident summaries (2-3 sentences)
- Describes what happened
- Notes location and impact
- Suggests immediate actions
- Maintains professional documentation tone

## API Reference

### ReportElaborationService

```dart
// Constructor
ReportElaborationService({String? apiKey})

// Methods
Future<String> elaborateReport({
  required String emergencyType,
  required String description,
  required String location,
})

Future<Map<String, dynamic>> analyzeReportSentiment({
  required String emergencyType,
  required String description,
})

Future<String> generateIncidentReport({
  required String emergencyType,
  required String description,
  required String location,
  String? severity,
})
```

## Firestore Integration Example

```dart
Future<void> saveElaboratedReport({
  required String emergencyType,
  required String elaboratedDescription,
  required String location,
  required Map<String, dynamic> sentiment,
}) async {
  await FirebaseFirestore.instance
    .collection('emergency_reports')
    .add({
      'type': emergencyType,
      'description': elaboratedDescription,
      'location': location,
      'sentiment': sentiment['sentiment'],
      'urgency': sentiment['urgency'],
      'confidence': sentiment['confidence'],
      'is_legitimate': sentiment['is_legitimate'],
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'submitted',
    });
}
```

## Best Practices

1. **Always show the dialog for review** - Let users confirm elaborated reports before submission
2. **Cache API key securely** - Use Firebase Remote Config or secure storage
3. **Handle offline mode** - Fallback elaboration works without internet
4. **Limit API calls** - Implement debouncing for rapid report submissions
5. **Monitor costs** - Gemini API has usage-based pricing
6. **Log sentiment analysis** - Use for reporting on emergency types and legitimacy

## Troubleshooting

### Error: "API Key not set"
- Ensure you pass `apiKey` to the constructor
- Check that the key is valid in Google Cloud Console

### Error: "Request timed out"
- Check internet connection
- API might be slow; increase timeout if needed

### Elaboration is too generic
- API might be rate limited; wait before retrying
- Consider providing more context in descriptions

## Future Enhancements

- Multi-language support
- Custom elaboration templates per emergency type
- Machine learning models for better legitimacy assessment
- Integration with emergency services APIs
- Offline response templates
