import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_profile.dart';

class PlantProfileService {
  static const _key = 'plant_profile_v1';

  static Future<PlantProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return PlantProfile.defaults();

    try {
      return PlantProfile.fromJsonString(raw);
    } catch (_) {
      return PlantProfile.defaults();
    }
  }

  static Future<void> save(PlantProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, profile.toJsonString());
  }
}
