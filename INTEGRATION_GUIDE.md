# Report Elaboration Integration Checklist

## Files Created

1. **[lib/services/report_elaboration_service.dart](lib/services/report_elaboration_service.dart)**
   - Main service for elaborating reports using Gemini AI
   - Methods: `elaborateReport()`, `analyzeReportSentiment()`, `generateIncidentReport()`

2. **[lib/widgets/report_elaboration_dialog.dart](lib/widgets/report_elaboration_dialog.dart)**
   - UI dialog for displaying and confirming elaborated reports
   - Shows sentiment analysis and urgency levels
   - Allows re-elaboration before submission

3. **[lib/services/elaboration_extensions.dart](lib/services/elaboration_extensions.dart)**
   - `ElaboratedReport` class for structured report data
   - `ElaborationHelper` for batch processing
   - Extensions for easy usage

4. **[lib/screens/admin/admin_reports_screen.dart](lib/screens/admin/admin_reports_screen.dart)**
   - Example admin screen showing report processing
   - Demonstrates integration with Firestore
   - Shows how to display and manage elaborated reports

5. **[lib/services/REPORT_ELABORATION_README.md](lib/services/REPORT_ELABORATION_README.md)**
   - Complete documentation and usage examples
   - Setup instructions for Gemini API
   - Integration patterns and best practices

## Setup Steps

### 1. Get Gemini API Key
```bash
# Visit: https://aistudio.google.com/app/apikey
# Create new API key
# Copy and store securely
```

### 2. Add to Firebase Remote Config (Recommended)
```
1. Go to Firebase Console → Remote Config
2. Add parameter: gemini_api_key
3. Set value to your API key
4. Publish changes
```

### 3. Initialize in Your App
```dart
// In main.dart or your initialization code
import 'package:firebase_remote_config/firebase_remote_config.dart';

void initializeServices() {
  final remoteConfig = FirebaseRemoteConfig.instance;
  final geminiKey = remoteConfig.getString('gemini_api_key');
}
```

### 4. Update pubspec.yaml
```yaml
dependencies:
  # Already included
  http: ^1.1.0
  firebase_core: ^3.0.0
  cloud_firestore: ^5.0.0

  # Add if not present
  firebase_remote_config: ^4.0.0  # For storing API key
```

### 5. Use in Report Creation
```dart
// In your report screen
showDialog(
  context: context,
  builder: (context) => ReportElaborationDialog(
    emergencyType: type,
    description: description,
    location: location,
    apiKey: geminiApiKey,
    onConfirm: (elaboratedReport) {
      saveReportToFirebase(elaboratedReport);
    },
  ),
);
```

## Usage Patterns

### Pattern 1: Quick Elaboration
```dart
final service = ReportElaborationService(apiKey: key);
final elaborated = await service.elaborateReport(
  emergencyType: 'Fire',
  description: 'Small fire in kitchen',
  location: 'Building A',
);
```

### Pattern 2: Full Report with Analysis
```dart
final helper = ElaborationHelper(apiKey: key);
final report = await helper.createElaboratedReport(
  emergencyType: 'Earthquake',
  description: 'Building shaking',
  location: 'Downtown',
);

// Access properties
print(report.isHighPriority);  // true/false
print(report.isSuspicious);    // true/false
print(report.urgencyScore);    // 0-3
```

### Pattern 3: Dialog Review
```dart
showDialog(
  context: context,
  builder: (context) => ReportElaborationDialog(
    emergencyType: emergencyType,
    description: description,
    location: location,
    apiKey: apiKey,
    onConfirm: (elaborated) {
      // Handle confirmed report
    },
  ),
);
```

### Pattern 4: Batch Processing
```dart
final helper = ElaborationHelper(apiKey: key);
final reports = await helper.createBatch([
  {'type': 'Fire', 'description': 'Kitchen fire', 'location': 'A5'},
  {'type': 'Flood', 'description': 'Water leaking', 'location': 'B2'},
]);

for (final report in reports) {
  await firestore.collection('reports').add(report.toFirestore());
}
```

## Firestore Collection Structure

```json
{
  "emergency_reports": {
    "doc": {
      "type": "Fire",
      "original_description": "Small fire in kitchen",
      "elaborated_description": "A user reported fire in Building A...",
      "location": "Building A",
      "sentiment": "critical",
      "urgency": "high",
      "confidence": 0.95,
      "is_legitimate": true,
      "keywords": ["fire", "kitchen", "danger"],
      "created_at": "2024-01-15T10:30:00Z",
      "status": "submitted"
    }
  }
}
```

## Admin Features

### Processing Raw Reports
```dart
// Fetch raw reports
final raw = await firestore
    .collection('raw_reports')
    .where('status', isEqualTo: 'pending')
    .get();

// Elaborate them
final elaborated = await helper.createBatch(rawData);

// Save to processed collection
for (final report in elaborated) {
  await firestore
      .collection('emergency_reports')
      .add(report.toFirestore());
}
```

### Re-elaborate Existing Reports
```dart
final updatedReport = await helper.createElaboratedReport(
  emergencyType: report.emergencyType,
  description: report.originalDescription,
  location: report.location,
);

// Compare and update if needed
if (updatedReport.analysis['urgency'] != report.analysis['urgency']) {
  // Alert admin about urgency change
}
```

### Flagging Suspicious Reports
```dart
if (report.isSuspicious) {
  // Add to review queue
  await firestore
      .collection('suspicious_reports')
      .add(report.toFirestore());
}
```

## Environment Variables

Create `.env` file or use secure storage:
```
GEMINI_API_KEY=your_key_here
```

Or use Flutter dotenv:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

final apiKey = dotenv.env['GEMINI_API_KEY'];
```

## Error Handling

Service automatically handles:
- Missing API key → Uses default elaboration
- Network timeout → Fallback to simple format
- API errors → Retries with fallback
- Invalid responses → Uses safe defaults

## Performance Considerations

- **API Calls**: Each elaboration is 1 API call to Gemini
- **Timeout**: 15 seconds per request
- **Rate Limiting**: Implement debouncing for rapid submissions
- **Batch Processing**: Process multiple reports in sequence

## Cost Estimation

Gemini API pricing (as of 2024):
- Input: $0.075 per 1M tokens
- Output: $0.30 per 1M tokens

Typical report elaboration:
- ~200 input tokens
- ~100 output tokens
- Cost: ~$0.00003 per report

## Testing

```dart
// Test without API key
final service = ReportElaborationService();
final result = await service.elaborateReport(
  emergencyType: 'Fire',
  description: 'Test fire',
  location: 'Test location',
);
// Returns: "A user reported fire in Test location: Test fire"

// Test with mock API
mixin MockReportElaboration {
  String mockElaborate() {
    return 'A user reported fire in Building A...';
  }
}
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| API key not working | Verify in Google AI Studio, check Remote Config |
| Timeout on requests | Check internet, increase timeout in code |
| Generic elaborations | Ensure API key is set, check rate limiting |
| Firestore save fails | Verify Firestore permissions and structure |
| Dialog not showing | Check context, ensure widget tree correct |

## Next Steps

1. ✅ Set up Gemini API key
2. ✅ Add remote config parameter
3. ✅ Integrate dialog into report creation
4. ✅ Test elaboration functionality
5. ✅ Set up admin processing screen
6. ✅ Monitor API usage and costs
7. ✅ Add unit tests for service
8. ✅ Implement analytics tracking

## Security Notes

- **Never** commit API keys to repository
- Use Firebase Remote Config or environment variables
- Implement rate limiting on client
- Validate reports on backend before saving
- Monitor API usage for abuse
- Consider implementing API key rotation

## Support & Documentation

- [Gemini API Documentation](https://ai.google.dev/tutorials/python_quickstart)
- [Flutter Firebase Documentation](https://firebase.flutter.dev/)
- [Report Elaboration Service README](REPORT_ELABORATION_README.md)
