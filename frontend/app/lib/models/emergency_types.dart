import 'package:flutter/material.dart';

class EmergencyType {
  final String label;
  final IconData icon;
  final String category;

  const EmergencyType({
    required this.label,
    required this.icon,
    required this.category,
  });
}

/// Comprehensive list of emergency types organized by category
final List<EmergencyType> allEmergencyTypes = [
  // Fire & Explosion
  EmergencyType(label: 'Building Fire', icon: Icons.local_fire_department, category: 'Fire'),
  EmergencyType(label: 'Vehicle Fire', icon: Icons.local_fire_department, category: 'Fire'),
  EmergencyType(label: 'Wildfire/Forest Fire', icon: Icons.forest, category: 'Fire'),
  EmergencyType(label: 'Gas Explosion', icon: Icons.cloud, category: 'Fire'),
  EmergencyType(label: 'Chemical Fire', icon: Icons.warning, category: 'Fire'),

  // Flood & Water
  EmergencyType(label: 'Flood', icon: Icons.flood, category: 'Water'),
  EmergencyType(label: 'Flash Flood', icon: Icons.water_drop, category: 'Water'),
  EmergencyType(label: 'Tsunami', icon: Icons.waves, category: 'Water'),
  EmergencyType(label: 'Dam Failure', icon: Icons.water, category: 'Water'),

  // Medical & Health
  EmergencyType(label: 'Heart Attack', icon: Icons.favorite, category: 'Medical'),
  EmergencyType(label: 'Stroke', icon: Icons.health_and_safety, category: 'Medical'),
  EmergencyType(label: 'Allergic Reaction', icon: Icons.local_pharmacy, category: 'Medical'),
  EmergencyType(label: 'Poisoning', icon: Icons.warning, category: 'Medical'),
  EmergencyType(label: 'Electrocution', icon: Icons.flash_on, category: 'Medical'),
  EmergencyType(label: 'Severe Injury', icon: Icons.local_hospital, category: 'Medical'),
  EmergencyType(label: 'Choking', icon: Icons.pan_tool, category: 'Medical'),
  EmergencyType(label: 'Mental Health Crisis', icon: Icons.psychology, category: 'Medical'),

  // Weather & Natural Disasters
  EmergencyType(label: 'Tornado', icon: Icons.air_rounded, category: 'Weather'),
  EmergencyType(label: 'Severe Storm', icon: Icons.cloud_download_rounded, category: 'Weather'),
  EmergencyType(label: 'Earthquake', icon: Icons.terrain, category: 'Weather'),
  EmergencyType(label: 'Landslide', icon: Icons.landscape, category: 'Weather'),
  EmergencyType(label: 'Hailstorm', icon: Icons.grain, category: 'Weather'),
  EmergencyType(label: 'Extreme Heat', icon: Icons.wb_sunny, category: 'Weather'),
  EmergencyType(label: 'Extreme Cold', icon: Icons.ac_unit, category: 'Weather'),

  // Crime & Safety
  EmergencyType(label: 'Robbery', icon: Icons.security, category: 'Crime'),
  EmergencyType(label: 'Assault', icon: Icons.shield, category: 'Crime'),
  EmergencyType(label: 'Kidnapping', icon: Icons.person, category: 'Crime'),
  EmergencyType(label: 'Hostage Situation', icon: Icons.people, category: 'Crime'),
  EmergencyType(label: 'Active Threat', icon: Icons.warning, category: 'Crime'),
  EmergencyType(label: 'Domestic Violence', icon: Icons.warning, category: 'Crime'),

  // Transportation Accidents
  EmergencyType(label: 'Car Accident', icon: Icons.directions_car, category: 'Accident'),
  EmergencyType(label: 'Train Derailment', icon: Icons.train, category: 'Accident'),
  EmergencyType(label: 'Plane Crash', icon: Icons.airplanemode_active, category: 'Accident'),
  EmergencyType(label: 'Ship Sinking', icon: Icons.directions_boat, category: 'Accident'),
  EmergencyType(label: 'Multi-vehicle Crash', icon: Icons.directions_car, category: 'Accident'),

  // Environmental & Industrial
  EmergencyType(label: 'Chemical Spill', icon: Icons.opacity, category: 'Environmental'),
  EmergencyType(label: 'Oil Spill', icon: Icons.opacity, category: 'Environmental'),
  EmergencyType(label: 'Radiation Leak', icon: Icons.warning, category: 'Environmental'),
  EmergencyType(label: 'Industrial Accident', icon: Icons.factory, category: 'Environmental'),
  EmergencyType(label: 'Air Quality Alert', icon: Icons.cloud, category: 'Environmental'),

  // Missing Persons
  EmergencyType(label: 'Missing Person', icon: Icons.search, category: 'Missing'),
  EmergencyType(label: 'Child Missing', icon: Icons.child_care, category: 'Missing'),
  EmergencyType(label: 'Lost Elderly Person', icon: Icons.person, category: 'Missing'),

  // Power & Utilities
  EmergencyType(label: 'Power Outage', icon: Icons.flash_off, category: 'Utilities'),
  EmergencyType(label: 'Gas Leak', icon: Icons.warning, category: 'Utilities'),
  EmergencyType(label: 'Water Main Break', icon: Icons.water, category: 'Utilities'),

  // Public Health
  EmergencyType(label: 'Disease Outbreak', icon: Icons.warning, category: 'Health'),
  EmergencyType(label: 'Pandemic Alert', icon: Icons.health_and_safety, category: 'Health'),
  EmergencyType(label: 'Food Contamination', icon: Icons.no_food, category: 'Health'),

  // Other
  EmergencyType(label: 'Animal Attack', icon: Icons.pets, category: 'Other'),
  EmergencyType(label: 'Stranded Person', icon: Icons.location_on, category: 'Other'),
  EmergencyType(label: 'Carbon Monoxide Alert', icon: Icons.warning, category: 'Other'),
  EmergencyType(label: 'Other Emergency', icon: Icons.help, category: 'Other'),
];

/// Get all unique categories from emergency types
List<String> getEmergencyCategories() {
  final categories = <String>{};
  for (final type in allEmergencyTypes) {
    categories.add(type.category);
  }
  return categories.toList()..sort();
}

/// Filter emergency types by search query
List<EmergencyType> filterEmergencyTypes(String query) {
  if (query.isEmpty) {
    return allEmergencyTypes;
  }
  final lowerQuery = query.toLowerCase();
  return allEmergencyTypes
      .where((type) =>
          type.label.toLowerCase().contains(lowerQuery) ||
          type.category.toLowerCase().contains(lowerQuery))
      .toList();
}

/// Get types by category
List<EmergencyType> getTypesByCategory(String category) {
  return allEmergencyTypes.where((type) => type.category == category).toList();
}
