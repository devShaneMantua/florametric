import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_profiles.dart';

class MonitorProfileService {
  static const _key = 'monitor_profile_selection_v1';

  static Future<PlantProfileSelection> load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_key);
    if (id == null) return PlantProfiles.defaultOption();

    // Stored as a simple string; match against known options.
    return PlantProfiles.options.firstWhere(
      (o) => o.id == id,
      orElse: PlantProfiles.defaultOption,
    );
  }

  static Future<void> save(PlantProfileSelection sel) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, sel.id);
  }
}
