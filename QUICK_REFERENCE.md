# Quick Reference - Report Elaboration

## Quick Setup (5 minutes)

### Step 1: Get API Key
```bash
# Visit: https://aistudio.google.com/app/apikey
# Create new key and copy it
```

### Step 2: Initialize Service
```dart
final service = ReportElaborationService(apiKey: 'YOUR_API_KEY');
```

### Step 3: Use Dialog
```dart
showDialog(
  context: context,
  builder: (context) => ReportElaborationDialog(
    emergencyType: 'Fire',
    description: 'Small fire',
    location: 'Building A',
    apiKey: 'YOUR_API_KEY',
    onConfirm: (elaborated) {
      print('User confirmed: $elaborated');
    },
  ),
);
```

---

## Common Operations

### Elaborate a Report
```dart
final service = ReportElaborationService(apiKey: apiKey);

final result = await service.elaborateReport(
  emergencyType: 'Fire',
  description: 'Small fire in kitchen',
  location: 'Building 5, Floor 3',
);

print(result);
// "A user reported fire in Building 5, Floor 3..."
```

### Get Sentiment Analysis
```dart
final analysis = await service.analyzeReportSentiment(
  emergencyType: 'Fire',
  description: 'Building on fire!!!',
);

print({
  'sentiment': analysis['sentiment'],      // 'critical'
  'urgency': analysis['urgency'],          // 'high'
  'confidence': analysis['confidence'],    // 0.95
  'is_legitimate': analysis['is_legitimate'], // true
});
```

### Generate Incident Report
```dart
final report = await service.generateIncidentReport(
  emergencyType: 'Earthquake',
  description: 'Strong tremors',
  location: 'Downtown',
  severity: 'high',
);

print(report);
// "INCIDENT REPORT: Earthquake reported at Downtown..."
```

### Create Elaborated Report Object
```dart
final helper = ElaborationHelper(apiKey: apiKey);

final elaboratedReport = await helper.createElaboratedReport(
  emergencyType: 'Flood',
  description: 'Water leaking from ceiling',
  location: 'Building B, Room 205',
);

// Access properties
print(elaboratedReport.isHighPriority);     // true/false
print(elaboratedReport.isSuspicious);       // true/false
print(elaboratedReport.urgencyScore);       // 0-3
print(elaboratedReport.createdAt);          // DateTime
```

### Save to Firestore
```dart
final firestore = FirebaseFirestore.instance;

await firestore
    .collection('emergency_reports')
    .add(elaboratedReport.toFirestore());

// Or manually
await firestore
    .collection('emergency_reports')
    .add({
      'type': elaboratedReport.emergencyType,
      'description': elaboratedReport.elaboratedDescription,
      'urgency': elaboratedReport.analysis['urgency'],
      'created_at': FieldValue.serverTimestamp(),
    });
```

### Batch Process Multiple Reports
```dart
final helper = ElaborationHelper(apiKey: apiKey);

final rawReports = [
  {'type': 'Fire', 'description': '...', 'location': '...'},
  {'type': 'Flood', 'description': '...', 'location': '...'},
  {'type': 'Earthquake', 'description': '...', 'location': '...'},
];

final elaborated = await helper.createBatch(rawReports);

for (final report in elaborated) {
  await saveToFirebase(report);
}
```

---

## UI Integration

### In Report Form
```dart
class ReportForm extends StatefulWidget {
  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  String? emergencyType;
  String? description;
  String? location;

  void _submitReport() {
    showDialog(
      context: context,
      builder: (context) => ReportElaborationDialog(
        emergencyType: emergencyType!,
        description: description!,
        location: location!,
        apiKey: 'YOUR_API_KEY',
        onConfirm: (elaborated) async {
          await _saveReport(elaborated);
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DropdownButton(
          value: emergencyType,
          items: ['Fire', 'Flood', 'Earthquake', 'Medical']
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) => setState(() => emergencyType = v),
        ),
        TextField(
          onChanged: (v) => description = v,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        TextField(
          onChanged: (v) => location = v,
          decoration: const InputDecoration(labelText: 'Location'),
        ),
        ElevatedButton(
          onPressed: _submitReport,
          child: const Text('Submit Report'),
        ),
      ],
    );
  }
}
```

### With Loading State
```dart
bool _isSubmitting = false;

void _submitReport() async {
  setState(() => _isSubmitting = true);
  
  try {
    final service = ReportElaborationService(apiKey: apiKey);
    final elaborated = await service.elaborateReport(
      emergencyType: emergencyType!,
      description: description!,
      location: location!,
    );
    
    // Save to Firestore
    await saveToFirebase(elaborated);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report submitted successfully')),
      );
      Navigator.pop(context);
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  } finally {
    setState(() => _isSubmitting = false);
  }
}
```

---

## Error Handling

### Try-Catch Pattern
```dart
try {
  final result = await service.elaborateReport(
    emergencyType: type,
    description: description,
    location: location,
  );
} on TimeoutException {
  print('Request timed out - check connection');
} catch (e) {
  print('Error: $e');
}
```

### Fallback Elaboration
```dart
final service = ReportElaborationService(); // No API key

// Still works with default elaboration
final result = await service.elaborateReport(
  emergencyType: 'Fire',
  description: 'Kitchen fire',
  location: 'Building A',
);
// Output: "A user reported fire in Building A: Kitchen fire"
```

---

## Admin Screen

### Process Pending Reports
```dart
Future<void> _processReports() async {
  final query = FirebaseFirestore.instance
      .collection('raw_reports')
      .where('status', isEqualTo: 'pending');
  
  final snap = await query.get();
  final helper = ElaborationHelper(apiKey: apiKey);
  
  for (final doc in snap.docs) {
    final report = await helper.createElaboratedReport(
      emergencyType: doc['type'],
      description: doc['description'],
      location: doc['location'],
    );
    
    await FirebaseFirestore.instance
        .collection('emergency_reports')
        .add(report.toFirestore());
    
    await doc.reference.update({'status': 'processed'});
  }
}
```

### Filter High Priority Reports
```dart
final helper = ElaborationHelper(apiKey: apiKey);
final report = await helper.createElaboratedReport(...);

if (report.isHighPriority) {
  await notifyEmergencyServices(report);
}

if (report.isSuspicious) {
  await addToReviewQueue(report);
}
```

---

## Testing

### Test Without API
```dart
void testOfflineElaboration() async {
  final service = ReportElaborationService(); // No API key
  
  final result = await service.elaborateReport(
    emergencyType: 'Fire',
    description: 'Test fire',
    location: 'Test location',
  );
  
  assert(result.contains('fire'));
  assert(result.contains('Test location'));
}
```

### Mock Service
```dart
class MockReportElaborationService extends ReportElaborationService {
  @override
  Future<String> elaborateReport({
    required String emergencyType,
    required String description,
    required String location,
  }) async {
    return 'Mock elaboration for $emergencyType at $location';
  }
}
```

---

## Configuration

### Via Environment Variables
```bash
# .env
GEMINI_API_KEY=your_key_here
```

```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

final apiKey = dotenv.env['GEMINI_API_KEY']!;
```

### Via Firebase Remote Config
```dart
final remoteConfig = FirebaseRemoteConfig.instance;
await remoteConfig.fetchAndActivate();

final apiKey = remoteConfig.getString('gemini_api_key');
final service = ReportElaborationService(apiKey: apiKey);
```

---

## Performance Tips

1. **Cache Results**
   ```dart
   Map<String, String> _elaborationCache = {};
   
   final cacheKey = '$type:$description:$location';
   if (_elaborationCache.containsKey(cacheKey)) {
     return _elaborationCache[cacheKey]!;
   }
   ```

2. **Debounce Requests**
   ```dart
   import 'package:debounce_throttle/debounce_throttle.dart';
   
   final debouncer = Debouncer(
     Duration(milliseconds: 500),
     onDebounce: () => _submitReport(),
   );
   ```

3. **Batch Process**
   ```dart
   // Process 10 at a time instead of one-by-one
   final batch = reports.sublist(0, 10);
   final elaborated = await helper.createBatch(batch);
   ```

---

## Common Prompts

### For Fire Emergencies
- Input: "Fire in building 5"
- Output: "A user reported fire in building 5 with visible flames and smoke."

### For Medical Emergencies
- Input: "Person injured"
- Output: "A user reported a medical emergency with an injured person requiring immediate assistance."

### For Flood Emergencies
- Input: "Water flooding"
- Output: "A user reported significant flooding with water damage in the affected area."

---

## Debugging

### Enable Logging
```dart
// In service
if (kDebugMode) {
  print('Elaborating: $emergencyType - $description');
  print('API Response: $response.statusCode');
}
```

### Check API Status
```dart
// Verify API key works
final response = await http.post(
  Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({'contents': []}),
);
print('Status: ${response.statusCode}');
```

---

## Links

- [Gemini API Docs](https://ai.google.dev/)
- [Setup Guide](INTEGRATION_GUIDE.md)
- [Full README](lib/services/REPORT_ELABORATION_README.md)
- [Implementation Summary](REPORT_ELABORATION_SYSTEM.md)
